---
id: G-020
type: gotcha
area: flutter/performance
title: DecorationImage có colorFilter (darken/multiply…) + ImageRepeat.repeat → lọc lại từng ô ảnh mỗi frame, raster nặng theo độ dài list
tags: [flutter, performance, raster, image, colorfilter]
triggers: [ảnh nền lặp giật, colorFilter chậm, DecorationImage repeat]
files: []
jira: 
created: 2026-11-04
updated: 2026-11-04
confidence: medium
status: active
---
## Hiện tượng
Màn hình có ảnh nền lớn lặp dọc theo list (lộ trình, pattern) với
`DecorationImage(colorFilter: ColorFilter.mode(c, BlendMode.darken), repeat: ImageRepeat.repeat)`: raster tốn GPU ở mọi frame
vẽ màn đó (kể cả lúc nó là trang nền trong hiệu ứng chuyển trang), list càng dài càng nhiều ô lặp.

## Nguyên nhân
Bộ lọc màu được áp lại cho **từng ô lặp ở mỗi frame**. Blend mode "nâng cao" (darken, multiply, screen, overlay…) trên Impeller
OpenGL ES không có framebuffer fetch còn cần thêm lượt vẽ trung gian.

## Cách xử lý
Tô sẵn màu vào file ảnh rồi bỏ `colorFilter` (giữ nguyên `repeat` – việc lặp không đổi). Ảnh không có alpha + màu lọc đục:
`darken` = `min(pixel, màu)` từng kênh; `multiply` = `pixel * màu / 255`. Script mẫu `bake_darken.dart` trong skill
`flutter-performance` (package `image`). Ghi comment cạnh `DecorationImage` để không ai thêm lại filter (sẽ tối gấp đôi).

## Cách tránh
Không dùng `colorFilter`/`ColorFiltered`/blend mode lúc chạy cho ảnh lớn hoặc lặp – xin design ảnh đã đúng màu.
Mức cải thiện đo riêng cho mục này chưa tách được (sửa cùng G-018, G-019) → confidence medium.
