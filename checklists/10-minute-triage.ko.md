# 10분 점검: CPU는 낮은데 PHP 사이트가 느릴 때

책: 10장. 목표는 최종 원인이 아니라, 계층별로 가능성을 좁히고 다음 조사 대상을
정하는 것이다. 분 단위 구분은 속도 기준일 뿐 규칙이 아니다.

| 분 | 볼 것 | 스크립트 | 다음 단계로 넘어갈 때 |
|---|---|---|---|
| 0-2 | 시작 시각, 진행 중 여부, 전체/일부 기능, 영향 범위 | `templates/incident-record.ko.md` | 모든 로그를 맞출 시간 구간이 정해짐 |
| 2-4 | Load, CPU(%iowait, %idle), available 메모리, swap 활동, 디스크 대기 | `01_system_now.sh`(진행 중) / `02_sar_history.sh`(지난 장애) | 지속적인 포화가 없거나, 추적할 포화를 찾음 |
| 4-6 | PHP-FPM idle / total / listen queue, `seems busy`, `max_children` | `03_fpm_status.sh`, `04_fpm_warnings.sh` | Worker Pool 부족 여부를 앎 |
| 6-8 | 오래 실행 중인 쿼리, 시간대별 Nginx 상태코드와 499/5xx | `07_mysql_window.sh`, `05_nginx_window.sh` | DB가 대기를 설명하는지, 어떤 요청이 실패했는지 앎 |
| 8-10 | slowlog 호출 스택에서 Worker가 머무는 위치 | `06_slowlog_window.sh` | 가설 하나와 그 다음 확인 항목이 생김 |

## 관측 -> 다음 질문

| 이런 것이 보이면 | 다음 질문 |
|---|---|
| CPU 여유 있음 | 더 작은 제한 자원 중 무엇이 바닥나고 있는가? |
| Swap 가득 참 | 지금 swap *활동*이 있는가, 예전 점유만 남은 것인가? |
| idle Worker가 0에 가까움 | 요청이 너무 많은가, 요청이 너무 오래 걸리는가? |
| `max children reached` | *이번 구간*에 상한에 도달했는가? (누적 카운터) |
| 499가 많음 | 서버 안에서 기다리다 클라이언트가 포기했는가? |
| slowlog가 한 경로에 몰림 | 그 요청은 무엇을 기다리는가 (DB, Redis, 외부 HTTP, stream)? |

## 10분 뒤 좋은 결론의 예

"CPU와 디스크는 포화가 아니다. Pool에 idle Worker가 거의 없다. DB에는 느린
쿼리가 몇 건 있지만 이것만으로는 설명되지 않는다. slow trace가 한 endpoint의
X 대기에 몰려 있다. 다음은 그 endpoint와 X를 확인한다."
