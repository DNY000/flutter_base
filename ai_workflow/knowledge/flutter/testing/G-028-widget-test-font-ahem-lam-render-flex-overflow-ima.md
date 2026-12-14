---
id: G-028
type: gotcha
area: flutter/testing
title: Widget test: font Ahem làm RenderFlex overflow, Image.network bị HTTP 400, đừng nuốt FlutterError để test qua
tags: [widget-test, flutter-test, font, image, overflow]
triggers: [RenderFlex overflowed, NetworkImageLoadException, HTTP request failed, FlutterError.onError]
files: []
jira: 
source: chạy flutter test 3.32 (đỏ→xanh sau khi nạp font app và fake HTTP)
verified: test
created: 2026-11-09
updated: 2026-11-09
confidence: medium
status: active
---
## Hiện tượng
- Dựng một màn thật trong `testWidgets` thì gần như mọi test đỏ với `A RenderFlex overflowed by N pixels on the right`, dù trên máy thật không tràn (hay gặp ở dòng chữ dài trong `Row`).
- Màn có `Image.network` đỏ với `NetworkImageLoadException … HTTP request failed, statusCode: 400`.

## Nguyên nhân
- `flutter test` vẽ mọi chữ bằng font **Ahem** (mỗi ký tự rộng 1em), KHÔNG tự nạp font khai báo ở `pubspec.yaml`/`ThemeData(fontFamily: …)` → chữ rộng hơn máy thật nhiều lần. Đổi cỡ màn không cứu được nếu dự án co giãn theo chiều rộng (screenutil `.sp`): tỉ lệ tràn giữ nguyên.
- `flutter test` chặn mạng thật và trả HTTP 400 cho mọi request.
- Cách "chữa" hay gặp là gán `FlutterError.onError` bỏ qua các lỗi này → test xanh nhưng che luôn lỗi thật. Máy chủ thử HTTP tự viết cũng hay trả ảnh không decode được (mảng byte PNG gõ tay sai CRC), rồi bộ lọc nuốt lỗi che việc đó.

## Cách xử lý
- Nạp font thật của app một lần trong `setUpAll` (hoặc helper dựng app): `FontLoader('<họ font>')` + `addFont(rootBundle.load('assets/fonts/<tệp>.ttf'))` + `await loader.load()`, và đặt `theme: ThemeData(fontFamily: '<họ font>')` cho `MaterialApp` trong test.
- `HttpOverrides.global = <lớp trả 200 + ảnh PNG 1×1 hợp lệ>` (ví dụ `base64Decode('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA60e6kgAAAABJRU5ErkJggg==')`), đặt lại `null` ở `tearDownAll`. Đặt thành helper dùng chung, không chép vào từng file test.
- Bỏ mọi `FlutterError.onError` nuốt lỗi; còn lỗi nào thì tìm nguồn (font, mạng, asset) rồi sửa ở helper.

## Cách tránh
- Khi một test mới đỏ hàng loạt vì overflow/ảnh, nghĩ tới font và mạng TRƯỚC khi sửa code màn hình.
- Kiểm test bằng cách phá cố ý logic rồi thấy đỏ (không chỉ xanh), nhất là sau khi gỡ bộ lọc lỗi.
- Log dạng `failed to get …: No Firebase App '[DEFAULT]'` thường chỉ là log in ra (Crashlytics chưa init), không phải `FlutterError`: không cần xử lý.
