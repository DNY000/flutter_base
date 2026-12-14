---
id: G-042
type: gotcha
area: flutter/testing
title: package:http MockClient: response.request = null trừ khi handler tự gắn request: (IOClient thật luôn gắn)
tags: [http, mockclient, test, request, headers]
triggers: [response.request null, MockClient, request?.headers]
files: []
jira: 
verified: test
created: 2026-11-18
updated: 2026-11-19
confidence: high
status: active
---

## Triệu chứng
Code đọc `response.request?.headers[...]` (vd so header `Authorization` đã gửi) chạy đúng trên máy thật nhưng trong test với `MockClient` luôn ra null.

## Nguyên nhân
`package:http` `lib/src/mock_client.dart`: MockClient tạo `StreamedResponse(..., request: response.request)` – tức lấy từ response mà handler TRẢ VỀ (1.4.0: dòng 53 và 67; 1.6.0: dòng 58 và 72). `http.Response('', 401)` không có request → null. `IOClient` thật luôn gắn request đã gửi.

## Cách làm
Trong handler gắn lại request: `MockClient((request) async => http.Response('', 401, request: request, headers: {...}))`.
`BaseRequest.headers` không phân biệt hoa thường (`base_request.dart:101`) nên `headers['authorization']` khớp `Authorization`.

## Lưu ý
- Quy tắc test của kit (skill `flutter-testing`: chạy code thật, chỉ giả dữ liệu) KHÔNG dùng `MockClient` cho test mới – `dev test lint` TS009 chặn. HTTP thật tới `TestApiServer` đi qua client thật nên `response.request` luôn có; lỗi này chỉ gặp ở test cũ còn `MockClient`. Dự án chưa chuyển thì dùng cách trên làm tạm, đừng thêm `// real-stack: ignore` để che.
- Đã chạy thật 2026-11-19 (Flutter 3.47.8, package:http 1.6.0): handler không gắn → `res.request` là null; gắn `request: request` → `headers['authorization']` và `headers['Authorization']` cùng ra giá trị đã gửi.
- Gặp ở dự án A (test kiểm header `Authorization` đã gửi khi API trả 401).
