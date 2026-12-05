# 부록 A Command Logs (책에 나온 명령)

책 「CPU 사용률은 낮은데, PHP 사이트는 왜 느릴까?」에 실린 명령을 **글자 그대로** 옮겼습니다. 경로·도메인·서버 이름은 책과 같이 익명화되어 있습니다(`example.kr`, `/api-n/`, `WAS1`~`WAS3`). 책의 실제 출력과 집계 결과는 싣지 않습니다(절 제목은 책 그대로).

- **책의 표시**: 책에서 명령 바로 위에 붙인 라벨(실제 실행 명령, 재현용 예시 등)과 절 첫머리의 [사후 재검증]·[재현용 예시] 표시를 그대로 옮겼습니다. 표시가 없으면 "없음"입니다.
- **샘플로 해 보기**: 저장소 최상위 폴더에서 가짜 샘플 로그(`samples/`)로 실행합니다. 날짜·파일만 바꾼 것이 기본이고, 그 밖에 바꾼 것은 "샘플용 변형"이라고 적었습니다.
- 운영 서버에서는 먼저 [운영 서버에서 실행하기 전에](../README.ko.md#운영-서버에서-실행하기-전에)를 읽으세요. 같은 확인을 날짜·서버만 바꿔 반복할 때는 [`scripts/`](../README.ko.md#스크립트-실행-방법)가 편합니다.

[English](./A-command-logs.md) · [목록](../README.ko.md#책-명령어-모음)

## A.1.1 커널 로그 확인

### 커널 로그

- 책의 표시: 실제 실행 명령
- 언제: 장애 구간에 커널 이벤트(OOM, 디스크·네트워크 오류 등)가 있었는지 볼 때
- 바꿀 곳: `--since`/`--until` 시각

```bash
journalctl -k --since "2026-09-08 08:30:00" --until "2026-09-08 08:55:59"
```

- 결과 읽는 법: `-k`는 현재 부팅의 커널 메시지만 보므로, 구간 이후 재부팅했다면 `-b -1` 같은 부팅 지정이 필요하다. `-- No entries --`는 조회한 부팅·구간에 커널 메시지가 없다는 뜻이다. 재부팅 전 기록은 journald 영구 저장 설정이 있어야 남는다.
- 샘플로 해 보기: journal은 바이너리라 샘플에는 출력 텍스트만 있습니다: `less samples/synthetic/WAS1/journal/journalctl_20300305.txt`

## A.1.2 systemd warning 확인

### systemd warning

- 책의 표시: 실제 실행 명령
- 언제: 장애 구간에 warning 이상 시스템 메시지가 있었는지 볼 때
- 바꿀 곳: `--since`/`--until` 시각

```bash
journalctl --since "2026-09-08 08:30:00" --until "2026-09-08 08:55:59" -p warning
```

- 결과 읽는 법: 나온 서비스가 웹 요청 경로와 관련 있는지 따로 판단한다. 같은 시각에 있었다고 원인은 아니다.
- 샘플로 해 보기: journal은 바이너리라 샘플에는 출력 텍스트만 있습니다: `less samples/synthetic/WAS1/journal/journalctl_20300305.txt`

## A.2.1 CPU 사용률

### CPU 사용률

- 책의 표시: 실제 실행 명령
- 언제: 장애 전후를 넓게 잡아 CPU 사용률 흐름을 볼 때
- 바꿀 곳: `sa08`의 08(그날의 일), `-s`/`-e` 시각. 배포판에 따라 `/var/log/sysstat/`

```bash
sar -u -f /var/log/sa/sa08 -s 08:25:00 -e 09:00:00
```

- 결과 읽는 법: `%idle`이 구간 내내 높고 `%iowait`가 낮으면 서버 전체 CPU가 포화되지는 않았다는 근거가 된다. 다만 평균이라 코어 하나의 포화는 가려질 수 있고(`sar -P ALL`), `%iowait`는 디스크 지연 자체가 아니므로 `-d`와 함께 본다.
- 샘플로 해 보기: `sa` 파일은 바이너리라 샘플에는 출력 텍스트만 있습니다: `less samples/synthetic/WAS1/sar/sar_20300305.txt`

## A.2.2 Load Average와 Run Queue

### Load Average와 Run Queue

- 책의 표시: 실제 실행 명령
- 언제: load average와 실행 대기열을 볼 때
- 바꿀 곳: `sa08`의 08(그날의 일), `-s`/`-e` 시각. 배포판에 따라 `/var/log/sysstat/`

```bash
sar -q -f /var/log/sa/sa08 -s 08:25:00 -e 09:00:00
```

- 결과 읽는 법: `runq-sz`·`ldavg-1`을 CPU 수와 비교하고 `blocked`(I/O 대기)를 따로 본다. Linux load average는 I/O 대기 프로세스도 세므로 높다고 CPU 병목은 아니다.
- 샘플로 해 보기: `sa` 파일은 바이너리라 샘플에는 출력 텍스트만 있습니다: `less samples/synthetic/WAS1/sar/sar_20300305.txt`

## A.2.3 Memory

### Memory

- 책의 표시: 실제 실행 명령
- 언제: 장애 구간의 메모리 사용률을 볼 때
- 바꿀 곳: `sa08`의 08(그날의 일), `-s`/`-e` 시각. 배포판에 따라 `/var/log/sysstat/`

```bash
sar -r -f /var/log/sa/sa08 -s 08:30:00 -e 08:55:59
```

- 결과 읽는 법: `%memused`만 보지 말고 가용 메모리 열(`kbavail`, sysstat 버전에 따라 다름)을 본다. 캐시를 사용량에 넣는지는 sysstat 버전마다 다르다.
- 샘플로 해 보기: `sa` 파일은 바이너리라 샘플에는 출력 텍스트만 있습니다: `less samples/synthetic/WAS1/sar/sar_20300305.txt`

## A.2.4 Swap 사용량

### Swap 사용량

- 책의 표시: 실제 실행 명령
- 언제: Swap이 얼마나 차 있었는지 볼 때
- 바꿀 곳: `sa08`의 08(그날의 일), `-s`/`-e` 시각. 배포판에 따라 `/var/log/sysstat/`

```bash
sar -S -f /var/log/sa/sa08 -s 08:30:00 -e 08:55:59
```

- 결과 읽는 법: `%swpused`는 과거에 밀려난 양일 수 있다. 지금 오가고 있는지는 다음 `-W`로 본다.
- 샘플로 해 보기: `sa` 파일은 바이너리라 샘플에는 출력 텍스트만 있습니다: `less samples/synthetic/WAS1/sar/sar_20300305.txt`

## A.2.5 Swap 실제 입출력

### Swap 실제 입출력

- 책의 표시: 실제 실행 명령
- 언제: Swap 입출력이 실제로 있었는지 볼 때
- 바꿀 곳: `sa08`의 08(그날의 일), `-s`/`-e` 시각. 배포판에 따라 `/var/log/sysstat/`

```bash
sar -W -f /var/log/sa/sa08 -s 08:30:00 -e 08:55:59
```

- 결과 읽는 법: `pswpin/s`·`pswpout/s`가 거의 0이면 Swap이 차 있어도 그 시간에 Swap 입출력은 거의 없었다는 뜻이다. Swap이 지연에 전혀 관여하지 않았다는 증명은 아니다.
- 샘플로 해 보기: `sa` 파일은 바이너리라 샘플에는 출력 텍스트만 있습니다: `less samples/synthetic/WAS1/sar/sar_20300305.txt`

## A.2.6 Disk I/O

### Disk I/O

- 책의 표시: 없음
- 언제: 장치별 디스크 사용률과 대기를 볼 때
- 바꿀 곳: `sa08`의 08(그날의 일), `-s`/`-e` 시각. 배포판에 따라 `/var/log/sysstat/`

```bash
sar -d -p -f /var/log/sa/sa08 -s 08:30:00 -e 08:55:59
```

- 결과 읽는 법: `%util`과 `await`가 구간 내내 높은 장치가 있는지 본다. `-p`는 장치 이름을 읽기 쉽게 보여 준다.
- 샘플로 해 보기: `sa` 파일은 바이너리라 샘플에는 출력 텍스트만 있습니다: `less samples/synthetic/WAS1/sar/sar_20300305.txt`

## A.2.7 WAS2·WAS3 교차 확인

### WAS2·WAS3 평균 비교

- 책의 표시: 실제 실행 명령
- 언제: 다른 서버들의 같은 구간을 평균 한 줄씩으로 빠르게 비교할 때
- 바꿀 곳: `sa08`의 08(그날의 일), `-s`/`-e` 시각. 배포판에 따라 `/var/log/sysstat/`

```bash
sar -u -f /var/log/sa/sa08 -s 08:30:00 -e 08:56:00 | grep Average
sar -r -f /var/log/sa/sa08 -s 08:30:00 -e 08:56:00 | grep Average
sar -S -f /var/log/sa/sa08 -s 08:30:00 -e 08:56:00 | grep Average
sar -W -f /var/log/sa/sa08 -s 08:30:00 -e 08:56:00 | grep Average
sar -d -p -f /var/log/sa/sa08 -s 08:30:00 -e 08:56:00 | grep Average
```

- 결과 읽는 법: 서버마다 실행해 `Average:` 줄만 비교한다. 평균은 짧은 포화를 가리므로 이상한 서버는 전체 출력을 다시 본다.
- 샘플로 해 보기: `sa` 파일은 바이너리라 샘플에는 출력 텍스트만 있습니다: `less samples/synthetic/WAS1/sar/sar_20300305.txt`

## A.3.1 전체 요청 수

### 전체 요청 수

- 책의 표시: 실제 실행 명령
- 언제: 장애 구간의 전체 요청 수를 셀 때
- 바꿀 곳: 날짜 `08/Sep/2026:08:`, 로그 파일, 분 범위 `$3>=30 && $3<=55`. `-F:`로 나눈 `$2`(시)·`$3`(분)와 `$4`·`$7`·`$9`는 Nginx `combined` 형식 기준

```bash
zgrep '08/Sep/2026:08:' /var/log/nginx/example.kr.access.log-20260909.gz | awk -F: '$2=="08" && $3>=30 && $3<=55' | wc -l
```

- 결과 읽는 법: 숫자 하나. 499 비율 등의 분모로 쓴다.
- 샘플로 해 보기:

  ```bash
  zgrep '05/Mar/2030:08:' samples/synthetic/WAS1/nginx/access.log-20300306.gz | awk -F: '$2=="08" && $3>=30 && $3<=55' | wc -l
  ```

## A.3.2 분당 요청량

### 분당 요청량

- 책의 표시: 실제 실행 명령
- 언제: 분당 요청 수를 볼 때 (5.2의 한 줄 버전)
- 바꿀 곳: 날짜 `08/Sep/2026:08:`, 로그 파일, 분 범위 `$3>=30 && $3<=55`. `-F:`로 나눈 `$2`(시)·`$3`(분)와 `$4`·`$7`·`$9`는 Nginx `combined` 형식 기준

```bash
zgrep '08/Sep/2026:08:' /var/log/nginx/example.kr.access.log-20260909.gz | awk -F: '$2=="08" && $3>=30 && $3<=55' | awk '{count[substr($4,14,5)]++} END {for (t in count) print t, count[t]}' | sort
```

- 결과 읽는 법: 한 줄이 `시:분 건수`.
- 샘플로 해 보기:

  ```bash
  zgrep '05/Mar/2030:08:' samples/synthetic/WAS1/nginx/access.log-20300306.gz | awk -F: '$2=="08" && $3>=30 && $3<=55' | awk '{count[substr($4,14,5)]++} END {for (t in count) print t, count[t]}' | sort
  ```

## A.3.3 HTTP 상태코드 집계

### HTTP 상태코드 집계

- 책의 표시: 실제 실행 명령
- 언제: 구간의 HTTP 상태코드 분포를 볼 때
- 바꿀 곳: 날짜 `08/Sep/2026:08:`, 로그 파일, 분 범위 `$3>=30 && $3<=55`. `-F:`로 나눈 `$2`(시)·`$3`(분)와 `$4`·`$7`·`$9`는 Nginx `combined` 형식 기준

```bash
zgrep '08/Sep/2026:08:' /var/log/nginx/example.kr.access.log-20260909.gz | awk -F: '$2=="08" && $3>=30 && $3<=55' | awk '{count[$9]++} END {for (code in count) print code, count[code]}' | sort -k2nr
```

- 결과 읽는 법: `상태코드 건수`가 많은 순. 499와 5xx를 함께 본다.
- 샘플로 해 보기:

  ```bash
  zgrep '05/Mar/2030:08:' samples/synthetic/WAS1/nginx/access.log-20300306.gz | awk -F: '$2=="08" && $3>=30 && $3<=55' | awk '{count[$9]++} END {for (code in count) print code, count[code]}' | sort -k2nr
  ```

## A.3.4 499의 분당 분포

### 499의 분당 분포

- 책의 표시: 실제 실행 명령
- 언제: 499의 분당 분포를 볼 때
- 바꿀 곳: 날짜 `08/Sep/2026:08:`, 로그 파일, 분 범위 `$3>=30 && $3<=55`. `-F:`로 나눈 `$2`(시)·`$3`(분)와 `$4`·`$7`·`$9`는 Nginx `combined` 형식 기준

```bash
zgrep '08/Sep/2026:08:' /var/log/nginx/example.kr.access.log-20260909.gz | awk -F: '$2=="08" && $3>=30 && $3<=55' | awk '$9==499 {count[substr($4,14,5)]++} END {for (t in count) print t, count[t]}' | sort
```

- 결과 읽는 법: 한 줄이 `시:분 건수`. 분당 요청 수와 나란히 본다.
- 샘플로 해 보기:

  ```bash
  zgrep '05/Mar/2030:08:' samples/synthetic/WAS1/nginx/access.log-20300306.gz | awk -F: '$2=="08" && $3>=30 && $3<=55' | awk '$9==499 {count[substr($4,14,5)]++} END {for (t in count) print t, count[t]}' | sort
  ```

## A.3.5 499가 발생한 route

### 499가 발생한 route

- 책의 표시: 실제 실행 명령
- 언제: 499가 난 route를 볼 때
- 바꿀 곳: 날짜 `08/Sep/2026:08:`, 로그 파일, 분 범위 `$3>=30 && $3<=55`. `-F:`로 나눈 `$2`(시)·`$3`(분)와 `$4`·`$7`·`$9`는 Nginx `combined` 형식 기준

```bash
zgrep '08/Sep/2026:08:' /var/log/nginx/example.kr.access.log-20260909.gz | awk -F: '$2=="08" && $3>=30 && $3<=55' | awk '$9==499' | sed -n 's/.*[?&]route=\([^& " ]*\).*/\1/p' | sort | uniq -c | sort -nr | head -30
```

- 결과 읽는 법: `건수 route`가 많은 순.
- 샘플로 해 보기: 샘플 로그의 route는 `%2F`로 인코딩되어 그대로 출력됩니다.

  ```bash
  zgrep '05/Mar/2030:08:' samples/synthetic/WAS1/nginx/access.log-20300306.gz | awk -F: '$2=="08" && $3>=30 && $3<=55' | awk '$9==499' | sed -n 's/.*[?&]route=\([^& " ]*\).*/\1/p' | sort | uniq -c | sort -nr | head -30
  ```

## A.3.6 요청이 많은 URL

### 요청이 많은 URL

- 책의 표시: 실제 실행 명령
- 언제: 요청이 가장 많은 URL을 볼 때
- 바꿀 곳: 날짜 `08/Sep/2026:08:`, 로그 파일, 분 범위 `$3>=30 && $3<=55`. `-F:`로 나눈 `$2`(시)·`$3`(분)와 `$4`·`$7`·`$9`는 Nginx `combined` 형식 기준

```bash
zgrep '08/Sep/2026:08:' /var/log/nginx/example.kr.access.log-20260909.gz | awk -F: '$2=="08" && $3>=30 && $3<=55' | awk '{print $7}' | sed 's/?[^ ]*//' | sort | uniq -c | sort -nr | head -30
```

- 결과 읽는 법: `건수 경로`. Front Controller면 `index.php`가 1위로 뭉친다.
- 샘플로 해 보기:

  ```bash
  zgrep '05/Mar/2030:08:' samples/synthetic/WAS1/nginx/access.log-20300306.gz | awk -F: '$2=="08" && $3>=30 && $3<=55' | awk '{print $7}' | sed 's/?[^ ]*//' | sort | uniq -c | sort -nr | head -30
  ```

## A.3.7 특정 IP 폭주 여부

### 특정 IP 폭주 여부

- 책의 표시: 실제 실행 명령
- 언제: 특정 IP가 요청을 쏟아냈는지 볼 때
- 바꿀 곳: 날짜 `08/Sep/2026:08:`, 로그 파일, 분 범위 `$3>=30 && $3<=55`. `-F:`로 나눈 `$2`(시)·`$3`(분)와 `$4`·`$7`·`$9`는 Nginx `combined` 형식 기준

```bash
zgrep '08/Sep/2026:08:' /var/log/nginx/example.kr.access.log-20260909.gz | awk -F: '$2=="08" && $3>=30 && $3<=55' | awk '{print $1}' | sort | uniq -c | sort -nr | head -30
```

- 결과 읽는 법: `건수 IP`. 한 IP가 압도적이면 봇·공격을 의심한다. 프록시·NAT 뒤라면 IP 하나에 많은 사용자가 있을 수 있다. 출력에 실제 IP가 나오니 공유 전에 지운다.
- 샘플로 해 보기:

  ```bash
  zgrep '05/Mar/2030:08:' samples/synthetic/WAS1/nginx/access.log-20300306.gz | awk -F: '$2=="08" && $3>=30 && $3<=55' | awk '{print $1}' | sort | uniq -c | sort -nr | head -30
  ```

## A.4 Nginx error log - Nginx 계층에 직접적인 오류가 있었는가

### error log 건수

- 책의 표시: 실제 실행 명령
- 언제: 장애 구간의 Nginx error log 건수를 셀 때
- 바꿀 곳: 날짜 `2026/09/08 08:`, 로그 파일, 시각 범위

```bash
zgrep '2026/09/08 08:' /var/log/nginx/example.kr.error.log-20260909.gz | awk '$2 >= "08:30:00" && $2 <= "08:55:59"' | wc -l
```

- 결과 읽는 법: 숫자 하나. 많고 적음보다 다음 명령으로 내용을 본다.
- 샘플로 해 보기:

  ```bash
  zgrep '2030/03/05 08:' samples/synthetic/WAS1/nginx/error.log-20300306.gz | awk '$2 >= "08:30:00" && $2 <= "08:55:59"' | wc -l
  ```

### error log 내용

- 책의 표시: 없음
- 언제: 장애 구간의 Nginx error log 내용을 볼 때
- 바꿀 곳: 날짜, 로그 파일, 시각 범위

```bash
zgrep '2026/09/08 08:' /var/log/nginx/example.kr.error.log-20260909.gz | awk '$2 >= "08:30:00" && $2 <= "08:55:59"'
```

- 결과 읽는 법: 반복되는 메시지가 요청 경로와 관련 있는지(예: 없는 정적 파일 요청인지) 가린다.
- 샘플로 해 보기:

  ```bash
  zgrep '2030/03/05 08:' samples/synthetic/WAS1/nginx/error.log-20300306.gz | awk '$2 >= "08:30:00" && $2 <= "08:55:59"'
  ```

### 장애 관련 오류만

- 책의 표시: 장애 관련 오류만 다시 확인
- 언제: upstream·timeout 같은 장애 관련 오류만 다시 거를 때
- 바꿀 곳: 날짜, 로그 파일, 시각 범위, 찾을 낱말

```bash
zgrep '2026/09/08 08:' /var/log/nginx/example.kr.error.log-20260909.gz | awk '$2 >= "08:30:00" && $2 <= "08:55:59"' | grep -Ei 'upstream|fastcgi|timed out|timeout|connect\(\) failed|connection refused|prematurely closed|no live upstreams|too many open files|worker_connections'
```

- 결과 읽는 법: 출력이 없으면 그 파일·구간에 이 낱말과 맞는 줄이 없다는 뜻이다. upstream이 느리지 않았다는 증명은 아니다.
- 샘플로 해 보기: 구간 밖(07:12)의 upstream timeout은 시각 필터로 빠지므로 출력이 없는 것이 맞습니다.

  ```bash
  zgrep '2030/03/05 08:' samples/synthetic/WAS1/nginx/error.log-20300306.gz | awk '$2 >= "08:30:00" && $2 <= "08:55:59"' | grep -Ei 'upstream|fastcgi|timed out|timeout|connect\(\) failed|connection refused|prematurely closed|no live upstreams|too many open files|worker_connections'
  ```

## A.5.1 현재 PHP-FPM 설정 재확인

### 현재 PHP-FPM 설정

- 책의 표시: 실제 실행 명령
- 언제: slowlog와 Worker 상한 관련 현재 설정을 한 번에 볼 때
- 바꿀 곳: 설정 파일 경로

```bash
grep -E '^[[:space:]]*(slowlog|request_slowlog_timeout|pm\.max_children|pm\.max_requests)' \
/etc/php-fpm.d/www.conf
```

- 결과 읽는 법: `slowlog`, `request_slowlog_timeout`, `pm.max_children`, `pm.max_requests`가 서버마다 같은지 본다.
- 샘플로 해 보기: 샘플 대신 저장소의 설정 예시 파일에 실행합니다.

  ```bash
  grep -E '^[[:space:]]*(slowlog|request_slowlog_timeout|pm\.max_children|pm\.max_requests)' configs/php-fpm/www.conf.example
  ```

## A.5.2 Worker Pool 경고 확인

### Worker Pool 경고

- 책의 표시: 실제 실행 명령
- 언제: Worker Pool 경고를 idle·total 수까지 함께 볼 때
- 바꿀 곳: 날짜 `08-Sep-2026`, 시 `08`, 분 정규식 `(3[0-9]|4[0-9]|5[0-5])`(30~55분), error.log 경로(배포판마다 다름)

```bash
zgrep -h -E '08-Sep-2026 08:(3[0-9]|4[0-9]|5[0-5])' \
/var/log/php-fpm/error.log* \
| grep -Ei 'seems busy|max_children|idle|total children'
```

- 결과 읽는 법: `seems busy` 줄의 `there are N idle, and M total children`으로 그때의 여유를 본다. 서버마다 따로 실행한다.
- 샘플로 해 보기:

  ```bash
  zgrep -h -E '05-Mar-2030 08:(3[0-9]|4[0-9]|5[0-5])' samples/synthetic/WAS2/php-fpm/error.log | grep -Ei 'seems busy|max_children|idle|total children'
  ```

## A.6 PHP-FPM slowlog - Worker는 어디에서 오래 머물렀는가

### 구간 slowlog 추출

- 책의 표시: 장애 시간대 slowlog 추출 명령
- 언제: slowlog에서 장애 구간의 trace만 따로 파일로 뽑을 때
- 바꿀 곳: 날짜 `08-Sep-2026`, 시각 범위, 입력 파일, 출력 파일. `substr($0,14,8)`은 `[08-Sep-2026 08:30:01]` 형식 기준

```bash
zcat /var/log/php-fpm/www-slow.log-20260909.gz \
| awk '/^\[08-Sep-2026 / {t=substr($0,14,8); keep=(t>="08:30:00" && t<="08:55:59")} keep' \
> /tmp/fpm_slow_0830_0855.log
```

- 결과 읽는 법: 출력 없이 파일만 만든다. 이후 명령은 이 파일을 읽는다.
- 샘플로 해 보기:

  ```bash
  zcat samples/synthetic/WAS2/php-fpm/www-slow.log-20300306.gz | awk '/^\[05-Mar-2030 / {t=substr($0,14,8); keep=(t>="08:30:00" && t<="08:55:59")} keep' > /tmp/fpm_slow_0830_0855.log
  ```

### trace 전체 건수

- 책의 표시: slow trace 전체 건수
- 언제: 뽑은 구간의 trace 수를 셀 때
- 바꿀 곳: 날짜 `08-Sep-2026`

```bash
grep -c '^\[08-Sep-2026 ' /tmp/fpm_slow_0830_0855.log
```

- 결과 읽는 법: 숫자 하나. 서버별로 비교한다.
- 샘플로 해 보기: 바로 위 명령을 먼저 실행합니다.

  ```bash
  grep -c '^\[05-Mar-2030 ' /tmp/fpm_slow_0830_0855.log
  ```

### 의심 함수 trace 건수

- 책의 표시: stream 경로 trace 건수
- 언제: 의심 함수가 들어간 trace 수를 셀 때
- 바꿀 곳: 함수 이름 `subscribeForStream()`을 자신이 의심하는 함수로

```bash
grep -c 'subscribeForStream()' /tmp/fpm_slow_0830_0855.log
```

- 결과 읽는 법: 숫자 하나. 전체 trace 수와 비교해 비율을 본다.
- 샘플로 해 보기: 먼저 이 절 첫 번째 추출 명령을 실행합니다.

  ```bash
  grep -c 'subscribeForStream()' /tmp/fpm_slow_0830_0855.log
  ```

## A.6.3 script와 함수별 반복 패턴

### script·함수별 반복

- 책의 표시: 실제 실행 명령
- 언제: trace에 반복되는 스크립트와 함수를 셀 때
- 바꿀 곳: 입력 파일

```bash
grep '^script_filename = ' /tmp/fpm_slow_0830_0855.log \
| sed 's#^script_filename = ##' | sort | uniq -c | sort -nr | head -20
grep -oE '\] [A-Za-z0-9_:>-]+\(\)' /tmp/fpm_slow_0830_0855.log \
| sed 's/^] //' | sort | uniq -c | sort -nr | head -20
```

- 결과 읽는 법: 첫 명령은 `건수 스크립트`, 둘째는 `건수 함수`. 함수 집계는 trace의 모든 줄을 세므로 호출 경로 전체가 함께 올라온다.
- 샘플로 해 보기: 첫 번째 명령만 옮겼습니다. 먼저 A.6의 추출 명령을 실행합니다.

  ```bash
  grep '^script_filename = ' /tmp/fpm_slow_0830_0855.log | sed 's#^script_filename = ##' | sort | uniq -c | sort -nr | head -20
  ```

## A.7 MySQL DB - DB 자체 오류와 Slow Query를 확인한다

### MySQL 로그 설정

- 책의 표시: 로그 설정 확인 명령
- 언제: MySQL error log·slow query log가 켜져 있는지와 파일 위치, 기준 시간을 볼 때 (MySQL 안에서 실행)
- 바꿀 곳: 없음

```bash
SHOW VARIABLES WHERE Variable_name IN ('log_error','slow_query_log','slow_query_log_file','long_query_time');
```

- 결과 읽는 법: `slow_query_log`가 `ON`인지, `long_query_time`이 몇 초인지 본다. 기준보다 짧은 쿼리는 보통 slow log에 없다(`log_queries_not_using_indexes`가 켜져 있으면 예외).
- 샘플로 해 보기: MySQL에서 실행하는 SQL이라 샘플이 없습니다.

## A.7.1 MySQL error log - Warning이 많다고 장애 원인은 아니다

### 구간의 MySQL error log 건수

- 책의 표시: 장애 시간대 확인
- 언제: 장애 구간의 MySQL error log 건수를 셀 때
- 바꿀 곳: 날짜 `2026-09-08`, 시 `8`, 분 정규식, 로그 경로. MySQL 5.7 이상은 `2026-09-08T08:30:00` 형식이고 UTC일 수 있다

```bash
grep -E '^2026-09-08 +8:(3[0-9]|4[0-9]|5[0-5]):' \
/var/log/mysql_error.log | wc -l
```

- 결과 읽는 법: 숫자 하나. 많아도 다음 명령으로 다른 구간과 비교해야 의미가 있다.
- 샘플로 해 보기:

  ```bash
  grep -E '^2030-03-05 +8:(3[0-9]|4[0-9]|5[0-5]):' samples/synthetic/WAS2/mysql/mysql_error.log | wc -l
  ```

### 전·중·후 구간 비교

- 책의 표시: 같은 길이의 전·중·후 구간 비교
- 언제: 장애 전·중·후 같은 길이 구간의 MySQL error log 건수를 비교할 때
- 바꿀 곳: 날짜, 세 구간의 시·분

```bash
grep -E '^2026-09-08 +7:(3[0-9]|4[0-9]|5[0-5]):' /var/log/mysql_error.log | wc -l
grep -E '^2026-09-08 +8:(3[0-9]|4[0-9]|5[0-5]):' /var/log/mysql_error.log | wc -l
grep -E '^2026-09-08 +9:(0[0-9]|1[0-9]|2[0-5]):' /var/log/mysql_error.log | wc -l
```

- 결과 읽는 법: 세 숫자가 비슷하면 구간 안에서 로그가 특별히 늘지 않았다는 뜻이다. 명령은 메시지 종류가 아니라 줄 수를 세므로, 종류가 같은지는 내용을 열어 확인한다.
- 샘플로 해 보기: 샘플용 변형: 세 줄을 반복문 하나로 묶었습니다.

  ```bash
  for h in '7:(3[0-9]|4[0-9]|5[0-5])' '8:(3[0-9]|4[0-9]|5[0-5])' '9:(0[0-9]|1[0-9]|2[0-5])'; do grep -E "^2030-03-05 +$h:" samples/synthetic/WAS2/mysql/mysql_error.log | wc -l; done
  ```

## A.7.2 Slow Query Log - 느린 SQL은 있었지만 이번 장애의 주원인은 아니었다

### 그날 slow query 건수

- 책의 표시: 없음
- 언제: 그날 slow query 전체 건수를 셀 때
- 바꿀 곳: 날짜 `260908`(YYMMDD). MySQL 5.7 이상은 `# Time: 2026-09-08T08:39:17` 형식

```bash
grep -c '^# Time: 260908' /var/log/mysql_slow.log
```

- 결과 읽는 법: 숫자 하나.
- 샘플로 해 보기:

  ```bash
  grep -c '^# Time: 300305' samples/synthetic/WAS2/mysql/mysql_slow.log
  ```

### 구간 slow query 위치

- 책의 표시: 없음
- 언제: 장애 구간의 slow query가 몇 번째 줄에 있는지 찾을 때
- 바꿀 곳: 날짜, 시·분 정규식, 로그 경로

```bash
grep -n -E '^# Time: 260908 +8:(3[0-9]|4[0-9]|5[0-5]):' \
/var/log/mysql_slow.log
```

- 결과 읽는 법: `줄번호:# Time: ...`. 그 줄 번호부터 열어 쿼리와 `Query_time`을 확인한다.
- 샘플로 해 보기:

  ```bash
  grep -n -E '^# Time: 300305 +8:(3[0-9]|4[0-9]|5[0-5]):' samples/synthetic/WAS2/mysql/mysql_slow.log
  ```
