# 6장 어떤 요청이 Worker를 오래 붙잡고 있었을까? (책에 나온 명령)

책 「CPU 사용률은 낮은데, PHP 사이트는 왜 느릴까?」에 실린 명령을 **글자 그대로** 옮겼습니다. 경로·도메인·서버 이름은 책과 같이 익명화되어 있습니다(`example.kr`, `/api-n/`, `WAS1`~`WAS3`). 책의 실제 출력과 집계 결과는 싣지 않습니다(절 제목은 책 그대로).

- **책의 표시**: 책에서 명령 바로 위에 붙인 라벨(실제 실행 명령, 재현용 예시 등)과 절 첫머리의 [사후 재검증]·[재현용 예시] 표시를 그대로 옮겼습니다. 표시가 없으면 "없음"입니다.
- **샘플로 해 보기**: 저장소 최상위 폴더에서 가짜 샘플 로그(`samples/`)로 실행합니다. 날짜·파일만 바꾼 것이 기본이고, 그 밖에 바꾼 것은 "샘플용 변형"이라고 적었습니다.
- 운영 서버에서는 먼저 [운영 서버에서 실행하기 전에](../README.ko.md#운영-서버에서-실행하기-전에)를 읽으세요. 같은 확인을 날짜·서버만 바꿔 반복할 때는 [`scripts/`](../README.ko.md#스크립트-실행-방법)가 편합니다.

[English](./06-slowlog.md) · [목록](../README.ko.md#책-명령어-모음)

## 6.2 PHP-FPM slowlog에서 오래 걸린 요청을 찾다

### slow 경고 건수

- 책의 표시: 없음
- 언제: 구간 안에서 slowlog 기준 시간을 넘긴 요청이 몇 건인지 셀 때
- 바꿀 곳: 날짜 `08-Sep-2026`, 시 `08`, 분 정규식 `(3[0-9]|4[0-9]|5[0-5])`(30~55분), error.log 경로(배포판마다 다름)

```bash
zgrep -h -E '08-Sep-2026 08:(3[0-9]|4[0-9]|5[0-5])' /var/log/php-fpm/error.log* \
| grep -F 'executing too slow' \
| wc -l
```

- 결과 읽는 법: 숫자 하나가 나온다. `executing too slow`는 `request_slowlog_timeout`이 설정되어 있어야 기록된다.
- 샘플로 해 보기:

  ```bash
  zgrep -h -E '05-Mar-2030 08:(3[0-9]|4[0-9]|5[0-5])' samples/synthetic/WAS2/php-fpm/error.log | grep -F 'executing too slow' | wc -l
  ```

### slow 경고의 route별 건수

- 책의 표시: 없음
- 언제: 느린 요청이 어떤 route(기능)에 몰렸는지 볼 때
- 바꿀 곳: 날짜 `08-Sep-2026`, 시 `08`, 분 정규식 `(3[0-9]|4[0-9]|5[0-5])`(30~55분), error.log 경로(배포판마다 다름). Front Controller가 아니면 `route=` 대신 경로를 뽑도록 바꾼다

```bash
zgrep -h -E '08-Sep-2026 08:(3[0-9]|4[0-9]|5[0-5])' /var/log/php-fpm/error.log* \
| grep -F 'executing too slow' \
| sed -n 's/.*[?&]route=\([^&"]*\).*/\1/p' \
| sort \
| uniq -c \
| sort -nr
```

- 결과 읽는 법: `건수 route`가 많은 순. 한 route에 몰리면 그 기능의 코드 경로부터, 고르게 퍼지면 DB 같은 공통 병목부터 의심한다.
- 샘플로 해 보기: 샘플 로그의 route는 `%2F`로 인코딩되어 그대로 출력됩니다.

  ```bash
  zgrep -h -E '05-Mar-2030 08:(3[0-9]|4[0-9]|5[0-5])' samples/synthetic/WAS2/php-fpm/error.log | grep -F 'executing too slow' | sed -n 's/.*[?&]route=\([^&"]*\).*/\1/p' | sort | uniq -c | sort -nr
  ```

### slowlog 설정 확인

- 책의 표시: 없음
- 언제: slowlog가 켜져 있는지, 기준 시간과 파일 위치를 확인할 때
- 바꿀 곳: 설정 파일 경로 (예: Debian·Ubuntu는 `/etc/php/<버전>/fpm/`)

```bash
grep -R -E '^[[:space:]]*(request_slowlog_timeout|slowlog)[[:space:]]*=' \
/etc/php-fpm.conf /etc/php-fpm.d/*.conf
```

- 결과 읽는 법: 아무 줄도 없으면 검색한 파일에는 설정이 없다는 뜻이다. 실제로 쓰는 pool 설정인지, `request_slowlog_timeout`이 0보다 큰지 함께 본다. `slowlog` 경로가 다음 명령에서 읽을 파일이다.
- 샘플로 해 보기: 샘플 대신 저장소의 설정 예시 파일에 실행합니다.

  ```bash
  grep -R -E '^[[:space:]]*(request_slowlog_timeout|slowlog)[[:space:]]*=' configs/php-fpm/www.conf.example
  ```

### slowlog trace 하나 보기

- 책의 표시: 없음
- 언제: slowlog에서 trace 하나를 줄 번호로 꺼내 볼 때
- 바꿀 곳: 파일 이름, 줄 범위 (먼저 `grep -n`으로 원하는 trace의 줄 번호를 찾는다)

```bash
zcat /var/log/php-fpm/www-slow.log-20260909.gz \
| sed -n '53597,53603p'
```

- 결과 읽는 법: 맨 위 줄이 기준 시간을 넘긴 순간 Worker가 있던 함수이고, 아래로 갈수록 호출한 쪽이다. trace 한 건만으로 시간 전체를 그 함수에서 썼다고 단정하지 않는다.
- 샘플로 해 보기: 샘플용 변형: 줄 범위를 샘플 파일의 첫 trace(1~7줄)로 바꿨습니다.

  ```bash
  zcat samples/synthetic/WAS2/php-fpm/www-slow.log-20300306.gz | sed -n '1,7p'
  ```
