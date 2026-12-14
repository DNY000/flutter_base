---
id: R-008
type: recipe
area: flutter/testing
title: Chạy flutter run ngầm kèm --dart-define cho E2E Maestro: giữ stdin mở bằng tail -f, log ra file, chờ sẵn sàng ở tác vụ nền
tags: [flutter-run, dart-define, maestro, e2e, simulator]
triggers: [dev-perf start không có dart-define, flutter run ngầm, flutter run thoát khi stdin đóng, E2E_OPTION_FORMAT]
files: []
jira: 
created: 2026-11-13
updated: 2026-11-13
confidence: medium
status: active
---
## Khi nào dùng

Cần app debug trên máy ảo iOS mang một `--dart-define` (cờ bật dữ liệu giả cho E2E) và vẫn muốn Maestro điều khiển nó mà không mở lại app.
`dev-perf start` không nhận `--dart-define`; define được cố định lúc biên dịch nên hot reload không bật/tắt được, phải chạy lại `flutter run`.

## Các bước

1. Nếu máy ảo đang có một phiên `flutter run` cũ: **hỏi người dùng**, chỉ dừng đúng tiến trình đó (kiểm `ps -ww` đúng pid, `-d <udid>`, flavor, và KHÔNG có `--dart-define`), rồi `kill -TERM <pid>`.
2. Chạy ở nền, log ra file, giữ stdin mở để `flutter run` không thoát khi gặp EOF:
   `tail -f /dev/null | fvm flutter run --flavor qa -t lib/main_qa.dart --dart-define=X=true -d <udid> > run.log 2>&1`
3. Một tác vụ nền thứ hai chờ log có `Flutter run key commands` hoặc `A Dart VM Service` rồi mới kết thúc (vòng `grep` + `sleep` đặt TRONG lệnh nền; sleep ở foreground bị chặn).
4. Khi có thông báo xong: xác nhận define thật sự có trong bản đang chạy, đọc `DART_DEFINES` ở `ios/Flutter/Generated.xcconfig` (xem G-035), rồi mới chạy flow Maestro **không** `launchApp`.

## File/điểm chạm

`ios/Flutter/Generated.xcconfig` (DART_DEFINES, base64), log `run.log`. Lần chạy đo được: sẵn sàng sau ~75 giây (build gia tăng, debug, simulator).

## Kiểm tra

`DART_DEFINES` giải mã ra có `X=true`; `ps` thấy đúng một `flutter run` mới với `--dart-define`; giờ sửa `Generated.xcconfig` mới hơn lúc bạn chạy lệnh.

## Lỗi hay gặp

- Đứng chờ mà `Generated.xcconfig` không đổi giờ → chưa có `flutter run` mới nào (người dùng chưa chạy lại), đừng chạy E2E.
- App debug phản hồi rất chậm (chuyển màn hơn 30s, hộp thoại hiện sau >5s): dùng `extendedWaitUntil` timeout ≥ 60–120s, và chụp lại sau vài giây thay vì kết luận "bấm không ăn".
- Dừng phiên của người khác khi chưa được phép làm họ mất kết nối hot reload; luôn xin phép và kiểm đúng pid.
