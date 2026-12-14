---
id: G-027
type: gotcha
area: flutter/testing
title: Test mobile: toast hoặc snackbar chỉ hiện ~1.5s – kiểm không thành công sau bước chờ dài luôn pass oan
tags: [test, flutter, toast, flushbar, assert]
triggers: [Flushbar,SnackBar,toast,expect không hiện,pass oan,kiểm tra phủ định]
files: []
jira: 
created: 2026-11-07
updated: 2026-11-07
confidence: medium
status: active
---
## Hiện tượng
Test kiểm "thao tác thất bại thì KHÔNG hiện toast/snackbar thành công" luôn pass, kể cả khi app thật sự lưu thành công. Gặp ở dự án A, màn Profile detail (Flushbar `alertTopNotification`, `duration: 1500ms`).

## Nguyên nhân
Toast chỉ tồn tại ~1.5s. Kiểm tra đặt sau một bước chờ dài khác (vd. chờ lỗi ô nhập tới 20s) thì toast đã biến mất, "không thấy" trở thành đúng oan. Phát hiện vì khi quan sát ngay sau Save, trường hợp SĐT 25 số hiện toast thành công.

## Cách xử lý
- Ngay sau hành động, vòng lặp ngắn (200ms) kiểm CẢ toast lỗi lẫn toast thành công, trả về `fail`/`success`/`none`, lưu vào biến.
- Assert sau đó trên biến đã lưu; các kiểm tra chờ lâu để sau.
- Nếu nhiều kiểm tra độc lập: chạy hết rồi báo gộp (không dừng ở kiểm tra đầu hỏng).

## Cách tránh
- Kiểm tra phủ định pass ngay lần đầu thì nghi ngờ: thử cố tình làm nó fail xem test có bắt được không. Liên quan: [[R-005]].
