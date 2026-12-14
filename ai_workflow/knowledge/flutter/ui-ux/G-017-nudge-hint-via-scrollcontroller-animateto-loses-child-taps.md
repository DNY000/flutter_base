---
id: G-017
type: gotcha
area: flutter/ui-ux
title: Nudge/hint bằng ScrollController.animateTo làm mất tap của con – dùng Transform.translate item thay vì cuộn
tags: [flutter, animation, pageview, scroll, gesture, hint]
triggers: [tap không ăn khi đang animateTo, shouldIgnorePointer, PageView hint nudge]
files: []
jira: 
created: 2026-10-30
updated: 2026-10-30
confidence: high
status: active
---
## Triệu chứng
Làm hint "carousel tự trượt nhẹ rồi về" bằng `PageController/ScrollController.animateTo(...)`: trong lúc trượt, tap vào nút/card
bên trong không có tác dụng (chạm chỉ dừng animation), vi phạm yêu cầu "không cản thao tác người dùng".

## Nguyên nhân
`animateTo` chạy `DrivenScrollActivity` có `shouldIgnorePointer == true` → Scrollable bọc con trong IgnorePointer suốt animation.
Chạm vào chỉ tạo `hold()` huỷ animation; tap bị nuốt. (Ngoài ra tạo `PageController` trong `build` → controller mới mỗi rebuild.)

## Cách xử lý
Không cuộn thật: animate một `AnimationController` 0→1→0 và bọc mỗi item `Transform.translate(Offset(-d * value, 0))`
(trong itemBuilder, để viewport vẫn clip đúng – translate cả PageView sẽ hở mép phải). Hit-test theo transform nên tap/drag vẫn chạy;
vị trí trang không đổi nên kết thúc luôn đúng chỗ. `Listener(onPointerDown:)` → stop + animate về 0 nhanh.
Test: pump từng frame 16ms; chuỗi `await animateTo().orCancel` bắt `TickerCanceled`.

## Liên quan
Gặp ở widget carousel/danh sách ngang có hiệu ứng "gợi ý vuốt" (nudge) khi mở màn hình.
