# php-low-cpu-slow

**「CPU 사용률은 낮은데, PHP 사이트는 왜 느릴까?」**(NAR Series #1, Reference Archive)의
보조 자료 저장소입니다. [English README](README.md)

책은 CPU는 대부분 놀고 있는데 PHP 사이트가 느려진 실제 장애 하나를 따라갑니다.
원인은 무언가를 기다리며 점유된 PHP-FPM Worker였습니다. 이 저장소는 책의 진단
흐름을 자신의 서버에서 바로 쓸 수 있는 파일로 정리했습니다.

- 책에 나온 명령 모음 (장·절별, 책에 실린 그대로)
- 같은 확인을 날짜·서버만 바꿔 반복할 때 쓰는 스크립트 (Nginx, PHP-FPM, MySQL, sysstat)
- 설정 예시 (PHP-FPM Pool, 내부 전용 status, upstream weight, 로그 보존)
- 체크리스트, 장애 기록 양식, AI 질문 양식 (한국어·영어)
- 서버 없이 명령과 스크립트를 시험할 수 있는 가짜 샘플 로그

**`commands/`는 책에 실린 명령을 글자 그대로 옮긴 것입니다(경로·서버 이름은 책과 같이 익명화).
그 밖의 스크립트와 설정은 다시 쓰기 좋게 일반화한 것입니다.** 책의 실제 출력과 수치는
어디에도 싣지 않았고, 샘플 로그는 새로 만든 가짜 데이터입니다.

## 바로 해 보기

```bash
git clone https://github.com/reference-archive-books/php-low-cpu-slow.git
cd php-low-cpu-slow
S=samples/synthetic
scripts/05_nginx_window.sh -d 05/Mar/2030 -s 08:30 -e 08:55 -r /api-n/notify/stream $S/WAS1/nginx/access.log-20300306.gz
```

책에 나온 명령은 [책 명령어 모음](#책-명령어-모음), 스크립트별 옵션과 예시는 [스크립트 실행 방법](#스크립트-실행-방법), 샘플 설명은 [samples/README.md](samples/README.md)에 있습니다.

## 책 명령어 모음

책에 실린 명령을 장·절 순서로 모았습니다. 명령마다 책의 표시(실제 실행 명령, 재현용 예시,
사후 재검증 등), 언제 쓰는지, 바꿀 곳, 결과 읽는 법을 짧게 붙였고, 샘플 로그로 돌려 볼 수 있는
명령은 샘플용 줄도 넣었습니다. 다른 절에 같은 명령이 다시 나오면 처음 나온 곳으로 연결합니다.

| 장 | 파일 | 명령 | 다루는 절 |
|---|---|---|---|
| 1장 CPU는 놀고 있는데 사이트는 왜 느린가? | [01-cpu-is-idle](commands/01-cpu-is-idle.ko.md) | 2 | 1.4, 1.5 (4.3은 1.4와 같음) |
| 5장 실제 장애 시간대의 요청량과 FPM 상태 | [05-requests-and-fpm](commands/05-requests-and-fpm.ko.md) | 2 | 5.2, 5.5 |
| 6장 어떤 요청이 Worker를 오래 붙잡고 있었을까? | [06-slowlog](commands/06-slowlog.ko.md) | 4 | 6.2 |
| 7장 Nginx 499는 무엇을 말하고 있었나 | [07-nginx-499](commands/07-nginx-499.ko.md) | 5 | 7.4, 7.5, 7.6 |
| 8장 max_children을 올리는 것만으로 충분했을까? | [08-tuning-checks](commands/08-tuning-checks.ko.md) | 4 | 8.2, 8.4 |
| 9장 조치 후 정말 나아졌는가? | [09-verify-next-day](commands/09-verify-next-day.ko.md) | 4 | 9.2~9.5 |
| 10장·12장 10분 점검과 Production Checklist | [10-12-live-triage](commands/10-12-live-triage.ko.md) | 8 | 10.3~10.6, 12.3~12.11 |
| 부록 A Command Logs | [A-command-logs](commands/A-command-logs.ko.md) | 30 | A.1~A.7 |

명령 수는 중복을 뺀 명령 블록 수입니다. 프롤로그의 명령 두 개는 표기 견본이라 넣지 않았고,
8.5 upstream 설정과 8.7 SSE 코드는 명령이 아니라서 넣지 않았습니다(upstream 예시는 `configs/`).

## 구성

| 경로 | 내용 | 책 |
|---|---|---|
| `commands/` | 책에 나온 명령 (장별 한·영) | 1, 5~10, 12장, 부록 A |
| `scripts/01_system_now.sh` | 현재 CPU, 메모리, swap 활동, 디스크 | 10.3, 12.3 |
| `scripts/02_sar_history.sh` | sysstat 파일로 과거 구간 조회 | 4장, A.2 |
| `scripts/03_fpm_status.sh` | PHP-FPM status 조회와 경고 표시 | 3.2, 10.4, 12.4 |
| `scripts/04_fpm_warnings.sh` | 구간 내 `seems busy` / `max_children` / slow 경고 집계 | 5.3, A.5 |
| `scripts/05_nginx_window.sh` | 분당 요청, 상태코드, 분당·route별 499, 상위 경로/IP | 5장, 7장, A.3 |
| `scripts/06_slowlog_window.sh` | 구간 내 slowlog trace, 상위 스크립트/함수, 가장 안쪽 프레임 | 6.2, A.6 |
| `scripts/07_mysql_window.sh` | 구간별 MySQL error log, slow log 항목 | 12.8, A.7 |
| `scripts/08_compare_days.sh` | 두 날짜의 같은 시간대 비교 | 9장, 12.12 |
| `configs/` | `www.conf`, status, upstream weight, 로그 보존 예시 | 3장, 8장, 맺음말 |
| `checklists/` | 10분 점검, 운영 체크리스트, 변경 전·후 | 10장, 12장 |
| `templates/` | 장애 기록, 사실·가설 구분 | 11.4, 11.6, 12.2, 12.13 |
| `ai-prompts/` | "다음 확인" 프롬프트, 공유 전 제거 항목 | 11장 |
| `samples/` | 가짜 로그와 생성 스크립트 | 부록 A |

## 스크립트 실행 방법

스크립트는 책 명령을 날짜·구간·파일만 인자로 받아 반복 실행하기 쉽게 감싼 도구입니다.
책의 명령 그대로가 필요하면 [책 명령어 모음](#책-명령어-모음)을 보세요.

`01`은 옵션이 필요 없고, `03`은 기본으로 `http://127.0.0.1:8081/fpm-status?json`을 조회합니다. 나머지는 입력이
필요합니다: `02`는 sysstat 파일과 시간 구간, `04`~`08`은 **날짜, 시간 구간, 로그 파일**.
옵션 없이 실행하거나 `-h`를 붙이면 사용법이 출력됩니다. 예: `scripts/05_nginx_window.sh -h`

| 스크립트 | 필수 입력 | 자주 쓰는 선택 옵션 |
|---|---|---|
| `01_system_now.sh` | 없음 (장애 중인 서버에서 바로 실행, 약 15초) | — |
| `02_sar_history.sh` | `-f` sysstat 파일(`saDD`), `-s`/`-e` 시작·끝(`HH:MM:SS`) | `-a` 모든 샘플 출력 |
| `03_fpm_status.sh` | 없음 (기본 `http://127.0.0.1:8081/fpm-status?json`) 또는 URL, 저장한 파일은 `-f FILE.json` | `-w 5` 5초마다 반복 |
| `04_fpm_warnings.sh` | `-d` 날짜(`05-Mar-2030`), `-s`/`-e` 시작·끝(`HH:MM`), PHP-FPM error log | `-m` 분당 집계 |
| `05_nginx_window.sh` | `-d` 날짜(`05/Mar/2030`), `-s`/`-e`, Nginx access log | `-r` 분당 499를 따로 볼 route, `-n` 상위 목록 줄 수, `-i` IP 전체 표시 |
| `06_slowlog_window.sh` | `-d` 날짜(`05-Mar-2030`), `-s`/`-e`, PHP-FPM slowlog | `-p` 함수 패턴 집계, `-n`, `-o` trace 저장 |
| `07_mysql_window.sh` | `errors` 또는 `slow`, `-d` 날짜(`2030-03-05`), `-w` 구간(`08:30-08:55`, 여러 번 가능), MySQL 로그 | `-q` SQL 첫 줄 표시 |
| `08_compare_days.sh` | `-s`/`-e`, `날짜1 파일1 날짜2 파일2` (날짜는 `05/Mar/2030` 형식) | `-r` route |

날짜는 **로그에 적힌 형식 그대로** 씁니다 (Nginx `dd/Mon/yyyy`, PHP-FPM `dd-Mon-yyyy`,
MySQL `yyyy-mm-dd`). 로그 파일은 일반 파일과 `.gz` 모두 됩니다.

### 샘플 로그로 바로 실행해 보기

저장소 최상위 폴더에서 실행합니다.

```bash
S=samples/synthetic

# 03 저장해 둔 status 응답 읽기
scripts/03_fpm_status.sh -f $S/WAS2/php-fpm/status-saturated.json

# 04 PHP-FPM 경고 (서버별로 따로)
scripts/04_fpm_warnings.sh -d 05-Mar-2030 -s 08:30 -e 08:55 $S/WAS2/php-fpm/error.log

# 05 Nginx 접근 로그: 분당 요청과 499
scripts/05_nginx_window.sh -d 05/Mar/2030 -s 08:30 -e 08:55 -r /api-n/notify/stream $S/WAS1/nginx/access.log-20300306.gz

# 06 slowlog: Worker가 어디서 시간을 썼나
scripts/06_slowlog_window.sh -d 05-Mar-2030 -s 08:30 -e 08:55 -p 'subscribeForStream()' $S/WAS2/php-fpm/www-slow.log-20300306.gz

# 07 MySQL error log (장애 전·중·후 같은 길이 구간), slow log
scripts/07_mysql_window.sh errors -d 2030-03-05 -w 07:30-07:55 -w 08:30-08:55 -w 09:00-09:25 $S/WAS2/mysql/mysql_error.log
scripts/07_mysql_window.sh slow -d 2030-03-05 -w 08:30-08:55 $S/WAS2/mysql/mysql_slow.log

# 08 두 날짜 같은 시간대 비교
scripts/08_compare_days.sh -s 08:30 -e 08:55 -r /api-n/notify/stream \
  05/Mar/2030 $S/WAS1/nginx/access.log-20300306.gz 06/Mar/2030 $S/WAS1/nginx/access.log-20300307.gz
```

`01`과 `02`는 샘플로 실행하지 않습니다. `01`은 지금 서버 상태를 보고, `02`가 읽는
sysstat `sa` 파일은 바이너리라 샘플에는 `sar` 출력 텍스트(`$S/WAS1/sar/sar_20300305.txt`)만
넣었습니다. 실제 서버에서는 예를 들어 `scripts/02_sar_history.sh -f /var/log/sa/sa05 -s 08:30:00 -e 08:55:59`
처럼 실행합니다 (배포판에 따라 `/var/log/sysstat/`).

## 운영 서버에서 실행하기 전에

- 스크립트는 로그나 설정을 바꾸지 않습니다 (`06`은 임시 파일을, `-o`를 주면 결과 파일을 씁니다).
  그래도 운영 서버에서는 내용을 먼저 읽어 보세요.
- 로그 형식을 맞추세요. `scripts/lib/common.sh`는 Nginx `combined` 형식
  (`$1` IP, `$4` 시각, `$7` URI, `$9` 상태코드)을 기준으로 합니다. 다르면 환경 변수로
  바꿉니다. 예: `NGINX_STATUS_FIELD=10 scripts/05_nginx_window.sh ...`
- 파일 이름이 아니라 로그 **안의** 시각으로 거르세요. `-20300306` 회전 파일에는
  보통 전날 기록이 들어 있습니다.
- 시간대 기준을 확인하세요 (MySQL 5.7 이상은 UTC로 남길 수 있음).
- 서버별로 따로 실행하세요. 여러 서버를 평균 하나로 합치지 마세요.
- PHP-FPM status 페이지를 외부에 공개하지 마세요.
- 출력에 IP와 URL이 들어갈 수 있습니다. 공유 전에 확인하세요.

필요한 도구: bash, awk, gzip/zcat, grep, sort. 01~02는 `sysstat`, 03은 `curl`.
Linux에서 bash 5.2, mawk 1.3.4, gawk 5.2, sysstat 12.6으로 시험했습니다.
`sar` 출력의 열 구성은 sysstat 버전마다 조금씩 다릅니다.

## Windows에서 실행해 보기

스크립트는 Linux용 bash 스크립트라 Windows 명령 프롬프트나 PowerShell에서는 바로 실행되지 않습니다.
아래 중 하나를 쓰세요.

1. **WSL (권장)**: Windows 안에서 실제 Linux(Ubuntu)를 실행하는 Microsoft 공식 기능입니다.
   관리자 PowerShell에서 `wsl --install`을 실행하고 재부팅한 뒤, Ubuntu 터미널에서 진행합니다.
   ```bash
   sudo apt update && sudo apt install -y git sysstat curl
   cd ~ && git clone https://github.com/reference-archive-books/php-low-cpu-slow.git
   cd php-low-cpu-slow && scripts/04_fpm_warnings.sh -d 05-Mar-2030 -s 08:30 -e 08:55 samples/synthetic/WAS2/php-fpm/error.log
   ```
   `C:\` 아래(`/mnt/c/...`)보다 WSL 홈 폴더(`~`)에 clone하는 편이 빠르고 권한 문제가 적습니다.
   `01`은 WSL 가상 머신 자신의 상태를 보여 줄 뿐 Windows나 운영 서버의 상태가 아닙니다.
2. **Git Bash**: Git for Windows에 함께 설치되는 bash입니다. 샘플 로그를 읽는 `03`(`-f`)~`08`은
   bash, awk, grep, sed, sort, gzip만 쓰므로 동작할 것으로 보지만 **직접 시험하지는 않았습니다**.
   `01`, `02`는 `sar`, `iostat`, `free`가 없어 쓸 수 없습니다.
3. **Cygwin**: Windows에서 Linux 명령을 쓰게 해 주는 도구 모음입니다. 설치할 때 `bash`, `gawk`,
   `grep`, `sed`, `gzip`, `curl` 패키지를 고르면 Git Bash와 같은 범위에서 쓸 수 있을 것으로 보지만
   **직접 시험하지는 않았습니다**. 처음이라면 WSL이 더 간단합니다.

Windows에서 clone하면 Git이 줄 끝을 CRLF로 바꿔 `pipefail: invalid option name` 같은 오류가 날 수
있습니다. 저장소의 `.gitattributes`가 스크립트를 LF로 유지하지만, 이 파일이 생기기 전에 clone했다면
폴더를 지우고 다시 clone하세요.

## 라이선스

- 스크립트, 설정 예시, 샘플 생성기: [MIT](LICENSE)
- 문서 (README, 책 명령어 모음, 체크리스트, 템플릿, 프롬프트): [CC BY 4.0](LICENSE-docs)
- 책 본문(설명·분석·실제 출력)은 포함하지 않으며, 저작권은 모두 Reference Archive에 있습니다.

오류 제보와 개선 의견을 환영합니다.
