#!/usr/bin/env python3
"""Generate the SYNTHETIC sample logs in samples/synthetic/.

Everything produced here is invented. No line comes from a real server.
- Domain: example.kr, servers: WAS1/WAS2/WAS3 (role-based names)
- Client IPs: documentation ranges only (RFC 5737)
- Dates: 2030-03-05 (incident day) and 2030-03-06 (day after the change)
- Incident window: 08:30-08:55

Scenario (loosely modeled on the pattern discussed in the book, with new numbers):
  * request volume rises and peaks around 08:44
  * HTTP 499 jumps earlier (08:34) and stays high; the SSE stream route has the
    most 499s of any single route but far from all of them
  * PHP-FPM: WAS1/WAS3 log "seems busy", WAS2 hits pm.max_children
  * slowlog: almost every trace waits in Redis subscribe() on the stream path
  * Nginx error log: only noise (.well-known 404s), no upstream errors in window
  * MySQL: a steady "Aborted connection" warning before/during/after, and only
    three ~5 s slow queries in the window
  * sar: CPU mostly idle, swap full but no swap activity
  * day 2: similar volume, far fewer 499s and FPM warnings

Re-run:  python3 samples/generate.py   (deterministic; same output every time)
"""
import gzip, json, os, random
from datetime import datetime, timedelta, timezone

R = random.Random(20300305)
BASE = os.path.join(os.path.dirname(os.path.abspath(__file__)), "synthetic")
KST = timezone(timedelta(hours=9))
DOC = "/home/www/example.kr/html"
IPS = [f"{p}.{i}" for p in ("192.0.2", "198.51.100", "203.0.113") for i in range(1, 255)]
UAS = ['"ExampleApp/5.2 (Android 14)"', '"ExampleApp/5.2 (iOS 18.1)"',
       '"Mozilla/5.0 (Windows NT 10.0; Win64; x64) Chrome/131.0"', '"Mozilla/5.0 (Macintosh) Safari/605.1"']
STREAM = "/api-n/notify/stream"
# (kind, value, weight)  kind "r" = front-controller route, "p" = plain path
MIX = [("r", STREAM, 8), ("r", "/api-n/badges", 18), ("r", "/api-n/auth/token", 10),
       ("r", "/api-n/messages/list", 20), ("r", "/api-n/messages/send", 5), ("r", "/api-n/settings", 6),
       ("p", "/api-o/profile.php", 6), ("p", "/api-o/legacy_sync.php", 3), ("p", "/board/list.php", 5),
       ("p", "/", 4), ("p", "/static/app.js", 10), ("p", "/.well-known/assetlinks.json", 1)]
MIXW = [m[2] for m in MIX]


def out(path, text, gz=False):
    full = os.path.join(BASE, path)
    os.makedirs(os.path.dirname(full), exist_ok=True)
    data = text.encode()
    if gz:
        with open(full, "wb") as f, gzip.GzipFile(fileobj=f, mode="wb", mtime=0, filename="") as g:
            g.write(data)
    else:
        with open(full, "wb") as f:
            f.write(data)


def minutes(day, start, end):
    t = datetime.strptime(f"{day} {start}", "%Y-%m-%d %H:%M")
    e = datetime.strptime(f"{day} {end}", "%Y-%m-%d %H:%M")
    while t <= e:
        yield t
        t += timedelta(minutes=1)


def in_window(t):
    return "08:30" <= t.strftime("%H:%M") <= "08:55"


# ---------------------------------------------------------------- nginx access
def volume(t, day2):
    hm = t.hour * 60 + t.minute
    if hm < 8 * 60 + 30:
        v = 150
    elif hm <= 8 * 60 + 44:
        v = 160 + (hm - 510) * 10          # ramp to ~300 at 08:44
    elif hm <= 8 * 60 + 55:
        v = 300 - (hm - 524) * 4
    else:
        v = 200
    v = int(v * R.uniform(0.95, 1.05) * (R.uniform(0.95, 1.03) if day2 else 1))
    return v


def n499(t, day2):
    hm = t.strftime("%H:%M")
    if not in_window(t):
        return R.choice([0, 0, 1])
    if day2:
        return R.choice([0, 1, 2, 3])
    if hm == "08:30":
        return 2
    if hm < "08:34":
        return R.randint(6, 12)
    if hm == "08:34":
        return 44
    if hm <= "08:52":
        return R.randint(15, 30)
    return R.randint(8, 12)


def access_line(t, sec, kind, val, status=None):
    ip = R.choice(IPS[:400]) if R.random() < 0.7 else R.choice(IPS)
    if kind == "r":
        enc = val.replace("/", "%2F")
        uri = f"/api-n/index.php?route={enc}&v=5"
    else:
        uri = val
    method = "POST" if val in ("/api-n/messages/send", "/api-o/legacy_sync.php") else "GET"
    if status is None:
        if val == STREAM:
            status, rt = 200, R.uniform(8, 30)
        elif val == "/api-n/badges":
            status, rt = (204 if R.random() < 0.8 else 200), R.uniform(0.01, 0.2)
        elif val == "/static/app.js":
            status, rt = (304 if R.random() < 0.6 else 200), 0.0
        elif val.startswith("/.well-known"):
            status, rt = 404, 0.0
        else:
            status, rt = 200, R.uniform(0.02, 0.6)
            if R.random() < 0.015:
                status = 401
    else:
        rt = R.uniform(3, 30)
    size = 0 if status in (204, 304, 499) else R.randint(200, 9000)
    ts = (t + timedelta(seconds=sec)).strftime("%d/%b/%Y:%H:%M:%S") + " +0900"
    return (f'{ip} - - [{ts}] "{method} {uri} HTTP/1.1" {status} {size} "-" '
            f'{R.choice(UAS)} {rt:.3f}')


def access_day(day, day2):
    lines = []
    for t in minutes(day, "08:20", "09:05"):
        n = volume(t, day2)
        k = n499(t, day2)
        rows = []
        for _ in range(n):
            kind, val, _w = R.choices(MIX, MIXW)[0]
            rows.append((R.randint(0, 59), kind, val, None))
        # turn k rows into 499: ~30% on the stream route, the rest on other API calls
        api_idx = [i for i, r in enumerate(rows) if r[1] == "r" or r[2].startswith("/api-o")]
        stream_idx = [i for i in api_idx if rows[i][2] == STREAM]
        other_idx = [i for i in api_idx if rows[i][2] != STREAM]
        ks = round(k * 0.3)
        for i in R.sample(stream_idx, min(ks, len(stream_idx))) + R.sample(other_idx, min(k - ks, len(other_idx))):
            s, kind, val, _ = rows[i]
            rows[i] = (s, kind, val, 499)
        if in_window(t) and not day2 and t.minute in (37, 46, 51):
            s, kind, val, _ = rows[0]
            rows[0] = (s, "p", "/api-o/legacy_sync.php", 500)
        rows.sort(key=lambda r: r[0])
        lines += [access_line(t, s, kind, val, st) for s, kind, val, st in rows]
    return "\n".join(lines) + "\n"


# ----------------------------------------------------------------- nginx error
def nginx_error():
    rows = []
    def e(ts, msg):
        rows.append(f"2030/03/05 {ts} [error] 4121#4121: *{R.randint(100000, 999999)} {msg}, "
                    f"client: {R.choice(IPS)}, server: example.kr, host: \"example.kr\"")
    e("07:12:40", 'upstream timed out (110: Connection timed out) while reading response header from upstream, '
                  'upstream: "fastcgi://unix:/run/php-fpm/www.sock", request: "GET /api-o/legacy_sync.php HTTP/1.1"')
    for t in sorted(R.sample(range(30 * 60, 56 * 60), 14)):
        ts = f"08:{t // 60:02d}:{t % 60:02d}"
        f = R.choice(["assetlinks.json", "apple-app-site-association", "passkey-endpoints"])
        e(ts, f'open() "{DOC}/.well-known/{f}" failed (2: No such file or directory), request: "GET /.well-known/{f} HTTP/1.1"')
    e("08:49:03", f'directory index of "{DOC}/board/" is forbidden, request: "GET /board/ HTTP/1.1"')
    e("09:20:11", f'open() "{DOC}/favicon.ico" failed (2: No such file or directory), request: "GET /favicon.ico HTTP/1.1"')
    rows.sort(key=lambda r: r[11:19])
    return "\n".join(rows) + "\n"


# ------------------------------------------------------- php-fpm error + slow
STREAM_STACK = [("subscribe()", "lib/RedisClient.php", 88), ("subscribeForStream()", "lib/RedisClient.php", 96),
                ("stream()", "api-n/controllers/NotifyController.php", 142), ("dispatch()", "api-n/core/Router.php", 57),
                ("{main}()", "api-n/index.php", 31)]
SYNC_STACK = [("curl_exec()", "lib/HttpClient.php", 40), ("post()", "lib/HttpClient.php", 22),
              ("sync()", "api-o/legacy_sync.php", 61), ("{main}()", "api-o/legacy_sync.php", 12)]
PLAN = {  # per server: busy warnings, limit hits, slow traces (stream, other), limit, idle range, total range
    "WAS1": dict(busy=11, limit=0, stream=60, other=0, cap=200, idle=(1, 4), total=(96, 124)),
    "WAS2": dict(busy=0, limit=8, stream=114, other=6, cap=200, idle=(0, 0), total=(200, 200)),
    "WAS3": dict(busy=5, limit=0, stream=57, other=3, cap=160, idle=(0, 3), total=(118, 142)),
}


def stamp(day, sec):
    t = datetime.strptime(day, "%Y-%m-%d") + timedelta(seconds=sec)
    return t.strftime("%d-%b-%Y %H:%M:%S")


def secs(lo, hi, n):
    return sorted(R.randint(lo, hi) for _ in range(n))


def fpm_logs(srv, p):
    err, slow = [], []
    w0, w1 = 8 * 3600 + 30 * 60, 8 * 3600 + 55 * 60 + 59
    # old warnings in the same file from the previous day (date-filter trap)
    for s in secs(w0, w1, 2):
        err.append((("2030-03-04", s), f"[{stamp('2030-03-04', s)}] WARNING: [pool www] seems busy (you may need to "
                    f"increase pm.start_servers, or pm.min/max_spare_servers), spawning 8 children, there are 3 idle, "
                    f"and 88 total children"))
    for s in secs(w0, w1, p["busy"]):
        idle, tot = R.randint(*p["idle"]), R.randint(*p["total"])
        err.append((("2030-03-05", s), f"[{stamp('2030-03-05', s)}] WARNING: [pool www] seems busy (you may need to "
                    f"increase pm.start_servers, or pm.min/max_spare_servers), spawning {R.choice([8, 16, 32])} children, "
                    f"there are {idle} idle, and {tot} total children"))
    for s in secs(w0, w1, p["limit"]):
        err.append((("2030-03-05", s), f"[{stamp('2030-03-05', s)}] WARNING: [pool www] server reached "
                    f"pm.max_children setting ({p['cap']}), consider raising it"))
    traces = [(s, "stream") for s in secs(w0, w1, p["stream"])] + [(s, "sync") for s in secs(w0, w1, p["other"])]
    # a few traces outside the window
    traces += [(s, "stream") for s in secs(7 * 3600, 8 * 3600 + 29 * 60, 4)]
    for s, kind in sorted(traces):
        pid = R.randint(10000, 39999)
        script = f"{DOC}/api-n/index.php" if kind == "stream" else f"{DOC}/api-o/legacy_sync.php"
        req = (f"GET /api-n/index.php?route={STREAM.replace('/', '%2F')}" if kind == "stream"
               else "POST /api-o/legacy_sync.php")
        st = stamp("2030-03-05", s)
        err.append((("2030-03-05", s), f"[{st}] WARNING: [pool www] child {pid}, script '{script}' (request: \"{req}\") "
                    f"executing too slow ({5 + R.random() * 0.02:.6f} sec), logging"))
        err.append((("2030-03-05", s), f"[{st}] NOTICE: child {pid} stopped for tracing"))
        err.append((("2030-03-05", s), f"[{st}] NOTICE: about to trace {pid}"))
        err.append((("2030-03-05", s), f"[{st}] NOTICE: finished trace of {pid}"))
        addr = R.randint(0x7f0000000000, 0x7fffffffffff)
        lines = [f"[{st}]  [pool www] pid {pid}", f"script_filename = {script}"]
        for i, (fn, f, ln) in enumerate(STREAM_STACK if kind == "stream" else SYNC_STACK):
            lines.append(f"[0x{addr - i * 0x60:016x}] {fn} {DOC}/{f}:{ln}")
        slow.append("\n".join(lines) + "\n")
    # day 2: much quieter
    if srv == "WAS2":
        s = 8 * 3600 + 41 * 60 + 17
        err.append((("2030-03-06", s), f"[{stamp('2030-03-06', s)}] WARNING: [pool www] seems busy (you may need to "
                    f"increase pm.start_servers, or pm.min/max_spare_servers), spawning 8 children, there are 1 idle, "
                    f"and 214 total children"))
    err.sort(key=lambda x: x[0])
    return "\n".join(x[1] for x in err) + "\n", "\n".join(slow)


def fpm_status(normal):
    start = int(datetime(2030, 3, 5, 4, 0, 2, tzinfo=KST).timestamp())
    now = int(datetime(2030, 3, 5, 8, 12 if normal else 41, 0, tzinfo=KST).timestamp())
    d = {"pool": "www", "process manager": "dynamic", "start time": start, "start since": now - start,
         "accepted conn": 912344 if normal else 1033871, "listen queue": 0 if normal else 37,
         "max listen queue": 0 if normal else 64, "listen queue len": 511,
         "idle processes": 18 if normal else 0, "active processes": 42 if normal else 200,
         "total processes": 60 if normal else 200, "max active processes": 88 if normal else 200,
         "max children reached": 0 if normal else 6, "slow requests": 1204 if normal else 1391}
    return json.dumps(d) + "\n"


# ---------------------------------------------------------------------- mysql
def mysql_error():
    rows = []
    for day in ("2030-03-04", "2030-03-05"):
        for t in minutes(day, "07:00", "09:59"):
            if day == "2030-03-04" and t.hour != 8:
                continue
            for s in sorted(R.sample(range(60), R.randint(5, 7))):
                h = f"{t.hour:2d}"
                rows.append(f"{day} {h}:{t.minute:02d}:{s:02d} 2231 [Warning] Aborted connection {R.randint(800000, 899999)} "
                            f"to db: 'appdb' user: 'app' host: '{R.choice(['WAS1', 'WAS2', 'WAS3'])}' "
                            f"(Got timeout reading communication packets)")
    return "\n".join(rows) + "\n"


def mysql_slow():
    times = ["01:12:09", "03:40:51", "06:02:33", "07:18:45", "07:59:02", "08:39:17", "08:46:06", "08:48:46",
             "10:05:40", "11:31:12", "12:44:58", "13:09:30", "14:22:01", "15:47:19", "17:03:44", "19:26:08",
             "21:10:55", "23:58:37"]
    q = ["select count(*) from order_history_203003 where created_at >= date_add(now(), interval -31 day) "
         "and exists (select 1 from delivery_result_203003 d where d.order_key = order_history_203003.order_key);",
         "select a.* from member_device a where exists (select 1 from push_queue q where q.member_id = a.member_id "
         "and q.queued_at between date_add(sysdate(), interval -30 minute) and date_add(sysdate(), interval -10 minute));"]
    out_ = ["/usr/sbin/mysqld, Version: 5.6.51-log (MySQL Community Server (GPL)). started with:",
            "Tcp port: 3306  Unix socket: /var/lib/mysql/mysql.sock", "Time                 Id Command    Argument"]
    for tm in times:
        h, m, s = map(int, tm.split(":"))
        dt = datetime(2030, 3, 5, h, m, s, tzinfo=KST)
        out_ += [f"# Time: 300305 {h:2d}:{m:02d}:{s:02d}",
                 f"# User@Host: app[app] @ {R.choice(['WAS1', 'WAS2', 'WAS3'])} []  Id: {R.randint(800000, 899999)}",
                 f"# Query_time: {5 + R.random() * 0.6:.6f}  Lock_time: 0.000{R.randint(50, 150)} Rows_sent: "
                 f"{R.choice([1, 1, 9])}  Rows_examined: {R.randint(600000, 1600000)}",
                 f"SET timestamp={int(dt.timestamp())};", R.choice(q)]
    out_.insert(0, "")
    return "\n".join(out_[1:]) + "\n"


# ------------------------------------------------------------- sar / journal
def sar_text():
    ts = [f"08:{m:02d}:01" for m in range(20, 60, 2)] + ["09:00:01"]
    win = [t for t in ts if "08:30" <= t[:5] <= "08:55"]
    def avg(xs):
        return sum(xs) / len(xs)
    L = ["# SYNTHETIC sample: sar output for WAS1 (16 CPUs) on 2030-03-05.",
         "# The real sa file is binary and sysstat-version specific, so the output is kept as text.", ""]
    L += ["$ sar -u -f /var/log/sa/sa05 -s 08:30:00 -e 08:55:59",
          "Linux 3.10.0-1160.el7.x86_64 (WAS1) \t03/05/2030 \t_x86_64_\t(16 CPU)", "",
          "08:28:01 AM     CPU     %user     %nice   %system   %iowait    %steal     %idle"]
    U = []
    for t in win:
        u, sy, io = R.uniform(6, 9), R.uniform(3.5, 5.5), R.uniform(0.01, 0.05)
        U.append((u, sy, io)); L.append(f"{t} AM     all {u:9.2f} {0:9.2f} {sy:9.2f} {io:9.2f} {0:9.2f} {100 - u - sy - io:9.2f}")
    a = [avg([x[i] for x in U]) for i in range(3)]
    L += [f"Average:        all {a[0]:9.2f} {0:9.2f} {a[1]:9.2f} {a[2]:9.2f} {0:9.2f} {100 - sum(a):9.2f}", ""]
    L += ["$ sar -q -f /var/log/sa/sa05 -s 08:30:00 -e 08:55:59", "",
          "08:28:01 AM   runq-sz  plist-sz   ldavg-1   ldavg-5  ldavg-15   blocked"]
    Q = []
    for i, t in enumerate(win):
        r, l1 = R.randint(18, 41), 2.4 + 3.2 * min(i, 7) / 7 + R.uniform(-0.3, 0.3)
        Q.append((r, l1)); L.append(f"{t} AM {r:9d} {R.randint(1700, 1900):9d} {l1:9.2f} {l1 * 0.85:9.2f} {l1 * 0.7:9.2f} {R.choice([0, 0, 1]):9d}")
    L += [f"Average:    {round(avg([q[0] for q in Q])):9d} {1800:9d} {avg([q[1] for q in Q]):9.2f} {avg([q[1] for q in Q]) * 0.85:9.2f} "
          f"{avg([q[1] for q in Q]) * 0.7:9.2f} {0:9d}", ""]
    L += ["$ sar -r -f /var/log/sa/sa05 -s 08:30:00 -e 08:55:59 | grep Average",
          "Average:     kbmemfree kbmemused  %memused kbbuffers  kbcached  kbcommit   %commit  kbactive   kbinact   kbdirty",
          "Average:       6912340  25795612     78.87    210044  11804532  30122840     82.01  17444012   5931200       812", ""]
    L += ["$ sar -S -f /var/log/sa/sa05 -s 08:30:00 -e 08:55:59 | grep Average",
          "Average:     kbswpfree kbswpused  %swpused  kbswpcad   %swpcad", "Average:             4   4194300    100.00     21780      0.52", ""]
    L += ["$ sar -W -f /var/log/sa/sa05 -s 08:30:00 -e 08:55:59 | grep Average",
          "Average:     pswpin/s pswpout/s", "Average:         0.00      0.00", ""]
    L += ["$ sar -d -p -f /var/log/sa/sa05 -s 08:30:00 -e 08:55:59 | grep Average",
          "Average:          DEV       tps  rd_sec/s  wr_sec/s  avgrq-sz  avgqu-sz     await     svctm     %util",
          "Average:          sda     12.40      0.31    210.55     17.00      0.01      0.62      0.31      0.38",
          "Average:          sdb     98.72     40.10   1702.33     17.65      0.06      0.61      0.49      4.83", ""]
    return "\n".join(L)


def journal_text():
    return "\n".join([
        "# SYNTHETIC sample: journal output for WAS1 on 2030-03-05 (the journal itself is binary).", "",
        '$ journalctl -k --since "2030-03-05 08:30:00" --until "2030-03-05 08:55:59"',
        "-- Logs begin at Mon 2030-01-07 09:14:22 KST, end at Thu 2030-03-07 11:02:51 KST. --",
        "-- No entries --", "",
        '$ journalctl --since "2030-03-05 08:30:00" --until "2030-03-05 08:55:59" -p warning',
        "-- Logs begin at Mon 2030-01-07 09:14:22 KST, end at Thu 2030-03-07 11:02:51 KST. --",
        "Mar 05 08:36:10 WAS1 systemd[1]: notify-worker.service failed.",
        "Mar 05 08:51:44 WAS1 systemd[1]: notify-worker.service failed.", ""])


def main():
    out("WAS1/nginx/access.log-20300306.gz", access_day("2030-03-05", False), gz=True)
    out("WAS1/nginx/access.log-20300307.gz", access_day("2030-03-06", True), gz=True)
    out("WAS1/nginx/error.log-20300306.gz", nginx_error(), gz=True)
    for srv, p in PLAN.items():
        err, slow = fpm_logs(srv, p)
        out(f"{srv}/php-fpm/error.log", err)
        out(f"{srv}/php-fpm/www-slow.log-20300306.gz", slow, gz=True)
    out("WAS2/php-fpm/status-normal.json", fpm_status(True))
    out("WAS2/php-fpm/status-saturated.json", fpm_status(False))
    out("WAS2/mysql/mysql_error.log", mysql_error())
    out("WAS2/mysql/mysql_slow.log", mysql_slow())
    out("WAS1/sar/sar_20300305.txt", sar_text())
    out("WAS1/journal/journalctl_20300305.txt", journal_text())
    print("wrote", BASE)


if __name__ == "__main__":
    main()
