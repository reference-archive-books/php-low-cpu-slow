# 8장 max_children을 올리는 것만으로 충분했을까? (책에 나온 명령)

책 「CPU 사용률은 낮은데, PHP 사이트는 왜 느릴까?」에 실린 명령을 **글자 그대로** 옮겼습니다. 경로·도메인·서버 이름은 책과 같이 익명화되어 있습니다(`example.kr`, `/api-n/`, `WAS1`~`WAS3`). 책의 실제 출력과 집계 결과는 싣지 않습니다(절 제목은 책 그대로).

- **책의 표시**: 책에서 명령 바로 위에 붙인 라벨(실제 실행 명령, 재현용 예시 등)과 절 첫머리의 [사후 재검증]·[재현용 예시] 표시를 그대로 옮겼습니다. 표시가 없으면 "없음"입니다.
- **샘플로 해 보기**: 저장소 최상위 폴더에서 가짜 샘플 로그(`samples/`)로 실행합니다. 날짜·파일만 바꾼 것이 기본이고, 그 밖에 바꾼 것은 "샘플용 변형"이라고 적었습니다.
- 운영 서버에서는 먼저 [운영 서버에서 실행하기 전에](../README.ko.md#운영-서버에서-실행하기-전에)를 읽으세요. 같은 확인을 날짜·서버만 바꿔 반복할 때는 [`scripts/`](../README.ko.md#스크립트-실행-방법)가 편합니다.

[English](./08-tuning-checks.md) · [목록](../README.ko.md#책-명령어-모음)

## 8.2 먼저 세 서버의 물리적 조건을 함께 놓고 봤다

### pm 설정 확인

- 책의 표시: 없음
- 언제: 서버마다 다른 pm 설정을 한눈에 비교할 때
- 바꿀 곳: 설정 파일 경로 (pool 파일이 여러 개면 모두)

```bash
grep -E '^[[:space:]]*pm[[:space:]]*=|^[[:space:]]*pm\.(max_children|start_servers|min_spare_servers|max_spare_servers|max_requests)[[:space:]]*=' /etc/php-fpm.d/www.conf
```

- 결과 읽는 법: 서버마다 실행해 `pm`, `max_children`, spare 값, `max_requests`를 표로 놓는다. 경고 종류가 서버마다 다르면 설정 차이부터 본다.
- 샘플로 해 보기: 샘플 대신 저장소의 설정 예시 파일에 실행합니다.

  ```bash
  grep -E '^[[:space:]]*pm[[:space:]]*=|^[[:space:]]*pm\.(max_children|start_servers|min_spare_servers|max_spare_servers|max_requests)[[:space:]]*=' configs/php-fpm/www.conf.example
  ```

## 8.4 WAS2는 실제 Worker 메모리를 재고 max_children을 350으로 올렸다

### Worker 평균 메모리

- 책의 표시: 실제 실행 명령
- 언제: `max_children`을 올리기 전에 Worker 하나가 쓰는 메모리를 잴 때
- 바꿀 곳: pool 이름 `pool www`, 프로세스 이름 `php-fpm`(배포판에 따라 `php-fpm8.2` 등)

```bash
ps --no-headers -o rss,cmd -C php-fpm | awk '/pool www/ {sum+=$1;n++} END {printf "children=%d avg=%.1fMB total=%.1fGB\n", n, sum/n/1024, sum/1024/1024}'
```

- 결과 읽는 법: `children`은 잰 순간의 Worker 수일 뿐 피크가 아니다. `avg × 늘릴 Worker 수`가 남는 메모리 안에 드는지 본다. RSS는 공유 메모리를 중복으로 세므로 실제보다 크게 나오는 편이다.
- 샘플로 해 보기: 현재 서버에서 실행하는 명령이라 샘플이 없습니다.

### 서버 메모리

- 책의 표시: 없음
- 언제: 서버 전체 메모리 여유를 볼 때
- 바꿀 곳: 없음

```bash
free -h
```

- 결과 읽는 법: `free`보다 `available` 열을 본다. Swap 사용량은 과거에 밀려난 양일 수 있으니 실제 입출력(`sar -W`)과 따로 본다.
- 샘플로 해 보기: 현재 서버에서 실행하는 명령이라 샘플이 없습니다.

### CPU 수·메모리·Worker 메모리 재확인

- 책의 표시: 현재 재검증 명령 · [사후 재검증]
- 언제: 변경한 설정이 유지되는지 다시 확인하면서 CPU 수·메모리·Worker 평균 메모리를 함께 기록할 때
- 바꿀 곳: pool 이름, 프로세스 이름

```bash
nproc
free -h
ps --no-headers -o rss,cmd -C php-fpm | awk '/php-fpm: pool www/ {sum+=$1; count++} END {if(count>0) printf "children=%d avg=%.1fMB total=%.1fGB\n",count,sum/count/1024,sum/1024/1024}'
```

- 결과 읽는 법: 세 값을 같은 시각에 함께 남긴다. Worker 평균 메모리는 잴 때마다 달라질 수 있다.
- 샘플로 해 보기: 현재 서버에서 실행하는 명령이라 샘플이 없습니다.
