---
id: G-036
type: gotcha
area: flutter/testing
title: Maestro tapOn theo chữ báo COMPLETED nhưng nút không chạy: vùng truy cập (bounds) của nút Flutter gộp rộng cả màn hình nên bấm trúng tâm vùng đó
tags: [maestro, semantics, bounds, tapOn, flutter]
triggers: [tapOn COMPLETED nhưng không có tác dụng, bounds gần cả màn hình, dev e2e ids --live bounds, nút Check không ăn, extendedWaitUntil visible không khớp nhãn gộp]
files: []
jira: 
created: 2026-11-13
updated: 2026-11-13
confidence: high
status: active
---
## Hiện tượng

Flow có `- tapOn: "Check"` (chữ của nút). Maestro báo `COMPLETED`, nhưng nút không được kích hoạt: màn hình y nguyên, bước sau chờ hộp kết quả bị quá giờ.
Ảnh chụp cho thấy nút "Check" vẫn nằm ở đáy màn hình, các hàng ở giữa không đổi.

## Nguyên nhân

Trên màn đó nút nằm trong `Positioned` của một `Stack` cùng với vùng cuộn, và nút `Check` được app báo bounds `[20,159][370,810]` (gần cả màn hình).
Maestro bấm vào **tâm của bounds** (≈ giữa màn hình), tức là trúng nội dung khác chứ không phải nút (nút thật ở sát đáy). `dev e2e ids --live` in đúng bounds này.
Cùng nhóm lỗi: lời hỏi + pinyin + Hán gộp thành một nút nhãn `Choose the answer ⏎ nǐ hǎo ⏎ 你好`, nên `extendedWaitUntil: visible: "Choose the answer"`
(khớp nguyên chuỗi) không bao giờ đúng.

## Cách xử lý

- Đọc bounds trước khi nghi app lỗi: `dev e2e ids --live`. Nếu bounds của nút lớn hơn nhiều so với nút thật thì đừng bấm theo chữ.
- Bấm theo vị trí của nút thật: `tapOn: {point: "50%,90%"}` (ghi chú lý do trong flow để `dev e2e lint` cảnh báo toạ độ không bị coi là bất cẩn). Tốt hơn: đặt `Semantics(identifier)` đúng nút (xem `tool-maestro-selectors.md`).
- Nhãn gộp nhiều dòng: khớp theo cụm con bằng regex `"[\\s\\S]*Choose the answer[\\s\\S]*"` (có `\n` trong nhãn nên `.` không đủ).

## Cách tránh

Khi một bước `tapOn` COMPLETED mà không thấy hệ quả, kiểm bounds + ảnh chụp ngay, đừng tăng timeout hoặc bấm lặp. Nếu muốn app dễ test/dễ truy cập: bounds của nút nên bám đúng nút (bọc `Semantics` hoặc đặt nút ngoài vùng `Stack` gộp), việc này cũng tốt cho người dùng đọc màn hình.
