# php-low-cpu-slow

**「CPU 사용률은 낮은데, PHP 사이트는 왜 느릴까?」**(NAR Series #1, Reference Archive)의
보조 자료 저장소입니다. [English README](README.md)

책은 CPU는 대부분 놀고 있는데 PHP 사이트가 느려진 실제 장애 하나를 따라갑니다.
원인은 무언가를 기다리며 점유된 PHP-FPM Worker였습니다. 이 저장소는 책의 진단
흐름을 자신의 서버에서 바로 쓸 수 있는 파일로 정리했습니다.

- Nginx, PHP-FPM, MySQL, sysstat 로그용 읽기 전용 진단 스크립트
- 설정 예시 (PHP-FPM Pool, 내부 전용 status, upstream weight, 로그 보존)
- 체크리스트, 장애 기록 양식, AI 질문 양식 (한국어·영어)
- 서버 없이 모든 스크립트를 시험할 수 있는 가짜 샘플 로그

**이 파일들은 다시 쓰기 좋게 일반화한 것이며, 책 속 장애 당시 실행한 명령이나
실제 출력이 아닙니다.** 샘플 로그도 새로 만든 가짜 데이터입니다.

## 바로 해 보기

```bash
git clone https://github.com/reference-archive-books/php-low-cpu-slow.git
cd php-low-cpu-slow
S=samples/synthetic
scripts/05_nginx_window.sh -d 05/Mar/2030 -s 08:30 -e 08:55 -r /api-n/notify/stream $S/WAS1/nginx/access.log-20300306.gz
```

스크립트별 옵션과 예시는 [스크립트 실행 방법](#스크립트-실행-방법), 샘플 설명은 [samples/README.md](samples/README.md)에 있습니다.

## 구성

| 경로 | 내용 | 책 |
|---|---|---|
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

`01`만 옵션 없이 실행합니다. `02`~`08`은 **날짜, 시간 구간, 로그 파일**을 지정해야 합니다.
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

- 모든 스크립트는 **읽기 전용**입니다. 그래도 운영 서버에서는 내용을 먼저 읽어 보세요.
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
- 문서 (README, 체크리스트, 템플릿, 프롬프트): [CC BY 4.0](LICENSE-docs)
- 책 본문은 포함하지 않으며, 저작권은 모두 Reference Archive에 있습니다.

오류 제보와 개선 의견을 환영합니다.
