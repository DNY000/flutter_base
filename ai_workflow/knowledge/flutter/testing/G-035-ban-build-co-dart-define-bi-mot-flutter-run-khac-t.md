---
id: G-035
type: gotcha
area: flutter/testing
title: Bản build có --dart-define bị một flutter run khác trong cùng thư mục ghi đè (Runner.app, Generated.xcconfig) nên cài lên máy ảo mất define; kiểm bằng DART_DEFINES
tags: [dart-define, flutter-run, ios, simulator, e2e]
triggers: [dart-define không có tác dụng, DART_DEFINES, Generated.xcconfig, bool.fromEnvironment, Runner.app bị build đè]
files: []
jira: 
created: 2026-11-13
updated: 2026-11-13
confidence: high
status: active
---
## Hiện tượng

Build một lần `flutter build ios --simulator --debug --flavor qa -t … --dart-define=X=true`, vài phút sau `xcrun simctl install` bản đó lên máy ảo.
App chạy nhưng hành vi bật bằng `bool.fromEnvironment('X')` không xuất hiện (không có dữ liệu giả, không có log). Build báo thành công, không lỗi nào.

## Nguyên nhân

Mọi lần `flutter build/run ios` trong cùng một thư mục dự án dùng chung `build/ios/iphonesimulator/Runner.app` và `ios/Flutter/Generated.xcconfig`.
Giữa lúc build và lúc cài, người khác (hoặc phiên khác) chạy `flutter run` không kèm define: nó ghi đè cả hai file. Bản bạn cài thực chất là bản của họ.
Dấu hiệu: giờ sửa của `Runner.app` và `Generated.xcconfig` MUỘN hơn giờ log build của bạn, và có tiến trình `flutter`/`frontend_server_aot` mới khởi động.

## Cách xử lý

Trước khi cài (và khi nghi define không có tác dụng), giải mã `DART_DEFINES` mà lần build gần nhất ghi lại:

```python
import base64, re
t = open('ios/Flutter/Generated.xcconfig').read()
print([base64.b64decode(x).decode() for x in re.search(r'^DART_DEFINES=(.*)$', t, re.M).group(1).split(',')])
```
Không thấy `X=true` trong danh sách → bản đó không có define. Đừng cài; build lại, hoặc để người đang chạy `flutter run` tự thêm `--dart-define`.
So giờ: `ls -l build/ios/iphonesimulator/Runner.app ios/Flutter/Generated.xcconfig` với giờ cuối file log build; `ps -ww -axo etime,command | …flutter…` xem phiên nào đang chạy.

## Cách tránh

- Hỏi/biết ai đang dùng thư mục build và máy ảo trước khi build + cài. Nếu người dùng đang có phiên `flutter run`, để họ chạy lại `flutter run … --dart-define=X=true`; bạn chỉ chạy Maestro (không build, không cài).
- Cài ngay sau khi build trong cùng một lệnh, rồi kiểm define bằng cách quan sát hành vi, không tin "build thành công".
