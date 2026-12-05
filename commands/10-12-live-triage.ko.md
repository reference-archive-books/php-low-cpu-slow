# 10장·12장 10분 점검과 Production Checklist (책에 나온 명령)

책 「CPU 사용률은 낮은데, PHP 사이트는 왜 느릴까?」에 실린 명령을 **글자 그대로** 옮겼습니다. 경로·도메인·서버 이름은 책과 같이 익명화되어 있습니다(`example.kr`, `/api-n/`, `WAS1`~`WAS3`). 책의 실제 출력과 집계 결과는 싣지 않습니다(절 제목은 책 그대로).

- **책의 표시**: 책에서 명령 바로 위에 붙인 라벨(실제 실행 명령, 재현용 예시 등)과 절 첫머리의 [사후 재검증]·[재현용 예시] 표시를 그대로 옮겼습니다. 표시가 없으면 "없음"입니다.
- **샘플로 해 보기**: 저장소 최상위 폴더에서 가짜 샘플 로그(`samples/`)로 실행합니다. 날짜·파일만 바꾼 것이 기본이고, 그 밖에 바꾼 것은 "샘플용 변형"이라고 적었습니다.
- 운영 서버에서는 먼저 [운영 서버에서 실행하기 전에](../README.ko.md#운영-서버에서-실행하기-전에)를 읽으세요. 같은 확인을 날짜·서버만 바꿔 반복할 때는 [`scripts/`](../README.ko.md#스크립트-실행-방법)가 편합니다.

[English](./10-12-live-triage.md) · [목록](../README.ko.md#책-명령어-모음)

## 10.3 2~4분 — CPU, Memory, Load, Disk에서 큰 병목부터 제거한다

### 시스템 자원 빠른 점검

- 책의 표시: 재현용 예시
- 언제: 장애가 진행 중일 때 CPU·메모리·부하·디스크에 큰 병목이 있는지 빠르게 볼 때
- 바꿀 곳: 없음 (`sar -u 1 5`는 1초 간격 5회)

```bash
uptime
sar -u 1 5
free -h
iostat -xz 1 5
```

- 결과 읽는 법: `uptime`의 load average는 CPU 수(`nproc`)와 함께 본다. `sar -u`는 `%idle`·`%iowait`, `free -h`는 `available`과 swap, `iostat -xz`는 `%util`·`await`. `iostat`의 첫 출력은 부팅 이후 평균이라 버린다.
- 샘플로 해 보기: 현재 서버에서 실행하는 명령이라 샘플이 없습니다.

## 10.4 4~6분 — PHP-FPM Worker Pool이 막혀 있는지 확인한다

### PHP-FPM status 조회

- 책의 표시: 재현용 예시
- 언제: PHP-FPM status 페이지로 지금 Worker 상태를 볼 때
- 바꿀 곳: 주소·포트·경로. `pm.status_path`와 내부 전용 location이 미리 있어야 한다 (`configs/nginx/fpm-status.conf.example`)

```bash
curl -s 'http://127.0.0.1:8081/fpm-status?json'
```

- 결과 읽는 법: `active`·`idle`·`total processes`, `listen queue`를 본다. `max children reached`와 `slow requests`는 기동 이후 누적값이라 두 시점의 차이로 본다. 조회 실패만으로 FPM 상태를 판단하지 않는다.
- 샘플로 해 보기: 샘플용 변형: 서버에 묻는 대신 저장해 둔 응답 예시를 엽니다 (`status-normal.json`과 비교).

  ```bash
  cat samples/synthetic/WAS2/php-fpm/status-saturated.json
  ```

### 현재 로그의 Worker 부족 경고

- 책의 표시: 없음
- 언제: 현재 PHP-FPM 로그에서 Worker 부족 경고를 찾을 때
- 바꿀 곳: error.log 경로

```bash
grep -Ei 'seems busy|max_children' /var/log/php-fpm/error.log
```

- 결과 읽는 법: 출력의 날짜·시각을 보고 지금 장애 구간의 경고인지 가린다. 오래된 경고도 섞여 나온다.
- 샘플로 해 보기:

  ```bash
  grep -Ei 'seems busy|max_children' samples/synthetic/WAS2/php-fpm/error.log
  ```

## 10.5 6~8분 — DB와 Nginx를 함께 본다

### DB 실행 중 쿼리

- 책의 표시: 재현용 예시
- 언제: 지금 DB에서 오래 실행 중인 쿼리나 쌓인 연결이 있는지 볼 때
- 바꿀 곳: 접속 계정·대상 DB (`-u`, `-h` 등)

```bash
mysql -e 'SHOW FULL PROCESSLIST;'
```

- 결과 읽는 법: `Time`은 `Command`·`State`와 함께 읽는다. `Sleep`의 `Time`은 쉬고 있는 시간이다. 실행 중(`Query`)인데 `Time`이 큰 쿼리, 같은 `State`로 쌓인 연결을 본다. 다른 계정의 세션까지 보려면 `PROCESS` 권한이 필요하다.
- 샘플로 해 보기: 현재 DB에 실행하는 명령이라 샘플이 없습니다.

### 최근 1,000줄의 상태코드

- 책의 표시: 재현용 예시
- 언제: 최근 로그의 상태코드 분포를 빠르게 훑을 때
- 바꿀 곳: 로그 파일, 줄 수, 상태코드 필드 `$9`

```bash
tail -n 1000 /var/log/nginx/example.kr.access.log | awk '{count[$9]++} END {for (code in count) print code, count[code]}' | sort -k2nr
```

- 결과 읽는 법: `상태코드 건수`. 최근 1,000줄은 표본일 뿐이라 이것만으로 증가를 판단하지 않는다. 증가 여부는 같은 길이의 구간끼리 비교한다.
- 샘플로 해 보기: 샘플용 변형: 샘플은 `.gz`라 `zcat`으로 풀어서 넘깁니다.

  ```bash
  zcat samples/synthetic/WAS1/nginx/access.log-20300306.gz | tail -n 1000 | awk '{count[$9]++} END {for (code in count) print code, count[code]}' | sort -k2nr
  ```

## 10.6 8~10분 — slowlog에서 Worker가 어디에 머물러 있는지 본다

### 최근 slowlog

- 책의 표시: 재현용 예시
- 언제: slowlog 최근 trace에서 Worker가 어디에 머무는지 볼 때
- 바꿀 곳: slowlog 경로, 줄 수

```bash
tail -n 100 /var/log/php-fpm/www-slow.log
```

- 결과 읽는 법: trace마다 맨 위 함수가 반복되는지 본다. 같은 함수가 계속 나오면 그 호출 경로가 다음 확인 대상이다.
- 샘플로 해 보기: 샘플용 변형: 샘플은 `.gz`라 `zcat`으로 풀어서 넘깁니다.

  ```bash
  zcat samples/synthetic/WAS2/php-fpm/www-slow.log-20300306.gz | tail -n 100
  ```

## 12.3 1차 Checklist — 서버 전체 자원

- 책의 표시: 재현용 조회 명령

이 절의 명령은 [10.3절](#103-24분--cpu-memory-load-disk에서-큰-병목부터-제거한다)과 같습니다.

## 12.4 2차 Checklist — PHP-FPM Worker

- 책의 표시: 재현용 조회 명령 — 사전 설정과 주소·포트 적용은 10.4절 참조

이 절의 명령은 [10.4절](#104-46분--php-fpm-worker-pool이-막혀-있는지-확인한다)과 같습니다.

## 12.6 3차 Checklist — Nginx에서 사용자가 겪은 결과를 본다

### access log 전체의 상태코드

- 책의 표시: 재현용 예시 — 현재 access log의 상태코드 분포
- 언제: 현재 access log 전체의 상태코드 분포를 볼 때
- 바꿀 곳: 로그 파일, 상태코드 필드 `$9`

```bash
awk '{count[$9]++} END {for (code in count) print code, count[code]}' /var/log/nginx/example.kr.access.log | sort -k2nr
```

- 결과 읽는 법: `상태코드 건수`가 많은 순. 파일 하나가 담은 시간 길이가 다르므로 비교할 때는 시간으로 거른다.
- 샘플로 해 보기: 샘플용 변형: 샘플은 `.gz`라 `zcat`으로 풀어서 넘깁니다.

  ```bash
  zcat samples/synthetic/WAS1/nginx/access.log-20300306.gz | awk '{count[$9]++} END {for (code in count) print code, count[code]}' | sort -k2nr
  ```

## 12.8 5차 Checklist — DB가 Worker를 붙잡고 있는가

- 책의 표시: 재현용 조회 명령

이 절의 명령은 [10.5절](#105-68분--db와-nginx를-함께-본다)과 같습니다.

## 12.11 명령 실행 전 Safety Checklist

### PHP-FPM 설정 문법 확인

- 책의 표시: 없음
- 언제: PHP-FPM 설정을 바꾼 뒤 reload 전에 문법을 확인할 때
- 바꿀 곳: 실행 파일 이름 (배포판에 따라 `php-fpm8.2 -t` 등)

```bash
php-fpm -t
```

- 결과 읽는 법: `test is successful`이 나와야 reload한다. 문법 확인일 뿐 값이 적절한지는 알려 주지 않는다.
- 샘플로 해 보기: 현재 서버에서 실행하는 명령이라 샘플이 없습니다.
