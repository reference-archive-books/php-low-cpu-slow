# 운영 체크리스트 한눈에 보기

책: 12장. 읽기 전용 확인부터. 증거에 따라 순서는 바뀔 수 있다.

- [ ] 1. **시간과 범위** - 시작/피크 시각, 진행 중/종료, 어떤 기능, 어떤 사용자
- [ ] 2. **시스템 자원** - CPU 수 대비 Load, %iowait/%idle, available 메모리, swap 활동, 디스크 await/%util
- [ ] 3. **PHP-FPM** - idle, active, total, listen queue, `seems busy`, *이번 구간*의 `max_children`
- [ ] 4. **부족 원인 나누기** - 요청이 많은가(Nginx 분당 건수), 오래 걸리는가(slowlog, 응답 시간)?
- [ ] 5. **Nginx 결과** - 분당 499·5xx, 어떤 route, 상위 IP
- [ ] 6. **slowlog** - 반복되는 스크립트·함수, 가장 안쪽 프레임(DB? Redis? 외부 HTTP? stream?)
- [ ] 7. **DB** - 현재 긴 쿼리, 구간 내 slow log, 전·후 구간과 비교
- [ ] 8. **서버별로 따로** - 사양, Pool 설정, 경고, upstream weight, 같은 호스트의 다른 역할
- [ ] 9. **변경 전** - `before-change.ko.md`
- [ ] 10. **변경 후** - `after-change.ko.md`
- [ ] 11. **장애 종료 전** - 원인, 조치(변경 전후 값), 남은 위험을 기록

누적 카운터(`max children reached`, `slow requests`)는 Pool 시작 이후 값이다.
같은 가동 기간 안에서 두 번 읽어 비교한다.
