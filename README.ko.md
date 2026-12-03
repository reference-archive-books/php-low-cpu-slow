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

다른 예시는 [samples/README.md](samples/README.md)에 있습니다.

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

## 라이선스

- 스크립트, 설정 예시, 샘플 생성기: [MIT](LICENSE)
- 문서 (README, 체크리스트, 템플릿, 프롬프트): [CC BY 4.0](LICENSE-docs)
- 책 본문은 포함하지 않으며, 저작권은 모두 Reference Archive에 있습니다.

오류 제보와 개선 의견을 환영합니다.
