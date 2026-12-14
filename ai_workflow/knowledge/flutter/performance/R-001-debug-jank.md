---
id: R-001
type: recipe
area: flutter/performance
title: Điều tra màn hình giật/lag (jank) bằng DevTools ở profile mode
tags: [flutter, performance, jank, devtools, rebuild]
triggers: [giật, lag, jank, chậm, scroll không mượt, frame drop]
source: https://docs.flutter.dev/perf
verified: community
updated: 2026-11-09
confidence: high
status: active
---
## Các bước
1. Chạy **profile mode** trên máy thật: `fvm flutter run --profile --flavor <f> -t lib/main_<f>.dart` (debug mode luôn chậm – không đo ở debug).
2. DevTools → Performance: tìm frame đỏ; xem UI thread (build/layout) hay Raster thread (vẽ: shadow, clip, opacity, ảnh lớn).
3. Bật "Track widget rebuilds" → widget rebuild nhiều bất thường → thu hẹp `context.watch` thành `context.select`/`Selector`, tách widget, thêm `const`.
4. UI thread nặng do tính toán/parse JSON → `compute`/`Isolate.run`.
5. Raster nặng → `RepaintBoundary` cho phần vẽ phức tạp, giảm `Opacity`/`ClipRRect` lồng nhau, resize ảnh (`memCacheWidth`).
6. Raster nặng mà không thấy widget nào khả nghi → đếm `Canvas::saveLayer` mỗi frame qua VM service (skill `flutter-performance`
   mục 2b). Thủ phạm hay gặp: icon SVG có mask (G-018), hiệu ứng chuyển trang mặc định Android làm mờ toàn màn hình (G-019),
   `colorFilter` trên ảnh lớn/lặp (G-020).
## Kiểm tra
So sánh trước/sau bằng cùng thao tác, ghi lại số frame > 16ms.
## Nguồn
`docs.flutter.dev/perf` chỉ là trang tổng quan trỏ tới DevTools/rendering performance, không chứa các bước trên; các bước là kinh nghiệm của team (đối chiếu ngày 2026-11-09), vì vậy chỉ đánh `community`.
