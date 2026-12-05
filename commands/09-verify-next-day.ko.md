# 9장 조치 후 정말 나아졌는가? 같은 시간대로 다시 검증하다 (책에 나온 명령)

책 「CPU 사용률은 낮은데, PHP 사이트는 왜 느릴까?」에 실린 명령을 **글자 그대로** 옮겼습니다. 경로·도메인·서버 이름은 책과 같이 익명화되어 있습니다(`example.kr`, `/api-n/`, `WAS1`~`WAS3`). 책의 실제 출력과 집계 결과는 싣지 않습니다(절 제목은 책 그대로).

- **책의 표시**: 책에서 명령 바로 위에 붙인 라벨(실제 실행 명령, 재현용 예시 등)과 절 첫머리의 [사후 재검증]·[재현용 예시] 표시를 그대로 옮겼습니다. 표시가 없으면 "없음"입니다.
- **샘플로 해 보기**: 저장소 최상위 폴더에서 가짜 샘플 로그(`samples/`)로 실행합니다. 날짜·파일만 바꾼 것이 기본이고, 그 밖에 바꾼 것은 "샘플용 변형"이라고 적었습니다.
- 운영 서버에서는 먼저 [운영 서버에서 실행하기 전에](../README.ko.md#운영-서버에서-실행하기-전에)를 읽으세요. 같은 확인을 날짜·서버만 바꿔 반복할 때는 [`scripts/`](../README.ko.md#스크립트-실행-방법)가 편합니다.

[English](./09-verify-next-day.md) · [목록](../README.ko.md#책-명령어-모음)

## 9.2 먼저 PHP-FPM 경고를 다시 확인했다

### 다음 날 PHP-FPM 경고

- 책의 표시: 실제 실행 명령 · [사후 재검증]
- 언제: 조치 다음 날 같은 시간대에 PHP-FPM 경고가 줄었는지 볼 때
- 바꿀 곳: 날짜 `09-Sep-2026`, 시 `08`, 분 정규식 `(3[0-9]|4[0-9]|5[0-5])`(30~55분), error.log 경로(배포판마다 다름)

```bash
zgrep -h -E '09-Sep-2026 08:(3[0-9]|4[0-9]|5[0-5])' /var/log/php-fpm/error.log* | grep -Ei 'max_children|seems busy'
```

- 결과 읽는 법: 서버마다 실행해 조치 전날과 경고 종류·횟수를 비교한다. 줄었더라도 트래픽이 같았는지(9.3)를 함께 봐야 한다.
- 샘플로 해 보기: 샘플 PHP-FPM error.log에는 다음 날 기록이 없습니다.

## 9.3 트래픽이 줄어서 좋아진 것은 아닐까?

### 다음 날 요청 총량과 상태코드

- 책의 표시: 실제 실행 명령 · [사후 재검증]
- 언제: 조치 전후 같은 구간의 요청 총량과 상태코드를 비교할 때 (트래픽이 줄어서 좋아 보이는 것은 아닌지)
- 바꿀 곳: 날짜 `09/Sep/2026:08:`, 로그 파일, 분 범위 `$3>=30 && $3<=55`. `-F:`로 나눈 `$2`(시)·`$3`(분)와 `$4`·`$7`·`$9`는 Nginx `combined` 형식 기준. 첫 명령은 `split($4, t, ":")`로 분을 뽑는다

```bash
zgrep '09/Sep/2026:08:' \
/var/log/nginx/example.kr.access.log-20260910.gz \
| awk '
{
    split($4, t, ":")
    minute = t[3] + 0
    if (minute >= 30 && minute <= 55)
        count++
}
END { print count }
'

zgrep '09/Sep/2026:08:' /var/log/nginx/example.kr.access.log-20260910.gz | awk -F: '$2=="08" && $3>=30 && $3<=55' | awk '{count[$9]++} END {for (code in count) print code, count[code]}' | sort -k2nr
```

- 결과 읽는 법: 첫 명령은 구간 전체 요청 수 하나, 둘째는 `상태코드 건수`. 전날 같은 구간과 같은 방식으로 세서 비교한다.
- 샘플로 해 보기: 샘플용 변형: 첫 번째 명령만, 한 줄로 붙였습니다.

  ```bash
  zgrep '06/Mar/2030:08:' samples/synthetic/WAS1/nginx/access.log-20300307.gz | awk '{ split($4, t, ":"); minute = t[3] + 0; if (minute >= 30 && minute <= 55) count++ } END { print count }'
  ```

## 9.4 499는 총량뿐 아니라 순간적인 폭증도 줄었다

### 다음 날 499 분당 건수

- 책의 표시: 실제 실행 명령 · [사후 재검증]
- 언제: 조치 다음 날 499가 특정 분에 몰리는지 볼 때
- 바꿀 곳: 날짜 `09/Sep/2026:08:`, 로그 파일, 분 범위 `$3>=30 && $3<=55`. `-F:`로 나눈 `$2`(시)·`$3`(분)와 `$4`·`$7`·`$9`는 Nginx `combined` 형식 기준

```bash
zgrep '09/Sep/2026:08:' /var/log/nginx/example.kr.access.log-20260910.gz | awk -F: '$2=="08" && $3>=30 && $3<=55' | awk '$9 == 499 {count[substr($4,14,5)]++} END {for (t in count) print t, count[t]}' | sort
```

- 결과 읽는 법: 한 줄이 `시:분 건수`. 전날의 분당 499(7.4)와 최댓값과 분포를 비교한다.
- 샘플로 해 보기:

  ```bash
  zgrep '06/Mar/2030:08:' samples/synthetic/WAS1/nginx/access.log-20300307.gz | awk -F: '$2=="08" && $3>=30 && $3<=55' | awk '$9 == 499 {count[substr($4,14,5)]++} END {for (t in count) print t, count[t]}' | sort
  ```

## 9.5 원인 후보였던 /sms/stream도 다시 분리해서 봤다

### 다음 날 499 route

- 책의 표시: 실제 실행 명령 · [사후 재검증]
- 언제: 조치 다음 날 499를 route별로 다시 나눠 볼 때
- 바꿀 곳: 날짜 `09/Sep/2026:08:`, 로그 파일, 분 범위 `$3>=30 && $3<=55`. `-F:`로 나눈 `$2`(시)·`$3`(분)와 `$4`·`$7`·`$9`는 Nginx `combined` 형식 기준

```bash
zgrep '09/Sep/2026:08:' /var/log/nginx/example.kr.access.log-20260910.gz | awk -F: '$2=="08" && $3>=30 && $3<=55' | awk '$9 == 499' | sed -n 's/.*[?&]route=\([^& " ]*\).*/\1/p' | sort | uniq -c | sort -nr | head -30
```

- 결과 읽는 법: `건수 route`. 의심하던 route의 499가 줄었는지, 다른 route는 어떤지 전날(7.5)과 비교한다.
- 샘플로 해 보기: 샘플 로그의 route는 `%2F`로 인코딩되어 그대로 출력됩니다.

  ```bash
  zgrep '06/Mar/2030:08:' samples/synthetic/WAS1/nginx/access.log-20300307.gz | awk -F: '$2=="08" && $3>=30 && $3<=55' | awk '$9 == 499' | sed -n 's/.*[?&]route=\([^& " ]*\).*/\1/p' | sort | uniq -c | sort -nr | head -30
  ```
