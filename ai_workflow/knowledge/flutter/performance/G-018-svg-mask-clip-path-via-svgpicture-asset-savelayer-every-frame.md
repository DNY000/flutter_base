---
id: G-018
type: gotcha
area: flutter/performance
title: SVG có <mask>/clip-path vẽ bằng SvgPicture.asset → saveLayer mỗi frame, raster giật (nhất là icon lặp trong list)
tags: [flutter, performance, raster, svg, flutter_svg, impeller]
triggers: [raster giật, saveLayer, svg mask, icon svg trong list chậm]
files: []
jira: 
created: 2026-11-04
updated: 2026-11-04
confidence: high
status: active
---
## Hiện tượng
Frame đỏ ở cột **Raster** (UI thread vẫn nhẹ) khi mở/cuộn màn hình có icon SVG lặp lại trong list. Timeline: frame chậm có
nhiều `Canvas::saveLayer` / `RenderPassGLES::EncodeCommandsInReactor` hơn hẳn frame nhanh (đo thật: ~22 so với ~2,5 mỗi frame).
Nặng nhất trên Android chạy Impeller bằng OpenGL ES (máy tầm trung đời cũ).

## Nguyên nhân
`<mask>` là khuôn: nhóm nội dung chỉ hiện trong vùng của khuôn. Muốn vẽ, GPU phải vẽ nội dung ra layer tạm, vẽ khuôn ra layer
tạm khác rồi ghép (`saveLayer`) – **ở mọi frame**, cho mọi bản sao của icon. Figma hay xuất mask kiểu "2 hình lệch nhau +
khuôn cắt" để làm viền/bóng. `flutter_svg` parse SVG lúc chạy với bộ tối ưu TẮT (`enableMaskingOptimizer: false`,
`enableClippingOptimizer: false` trong `flutter_svg/lib/src/loaders.dart`) nên mask giữ nguyên thành saveLayer.

## Cách xử lý
Biên dịch SVG lúc build – compiler tính sẵn giao của khuôn và nội dung thành path thường (0 saveLayer):
```yaml
dependencies:
  vector_graphics: any
dev_dependencies:
  vector_graphics_compiler: any
flutter:
  assets:
    - assets/icons/
    - path: assets/icons/compiled/      # chỉ SVG cần biên dịch (thư mục con, entry trên không quét đệ quy)
      transformers:
        - package: vector_graphics_compiler
```
```dart
import 'package:vector_graphics/vector_graphics.dart';
SvgPicture(AssetBytesLoader('assets/icons/compiled/x.svg'))   // KHÔNG dùng SvgPicture.asset – file đã là nhị phân
```
Kiểm chứng trước khi sửa: script `svg_savelayer_check.dart` trong skill `flutter-performance` (so `parseWithoutOptimizers`
với `parse`, đếm `DrawCommandType.saveLayer`). Chạy bằng dart đi kèm Flutter (`$(dirname $(which flutter))/cache/dart-sdk/bin/dart`).

## Cách tránh
- Nhận xét kiểu "AssetBytesLoader không nhanh hơn SvgPicture.asset" chỉ đúng khi KHÔNG có transformer.
- Compiler KHÔNG gỡ được `<g opacity>`, `mix-blend-mode`, `<filter>` → nhờ design xuất lại (flatten) hoặc dùng PNG/WebP.
- Rà nhanh: `grep -lE "<mask|<clipPath|<filter|opacity=|mix-blend-mode" assets/**/*.svg`.
