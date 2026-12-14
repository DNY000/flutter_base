# Icon SVG từ Figma – có `<mask>` / `clip-path` thì precompile

Nguồn: ghi chú đo hiệu năng raster trên máy Android tầm trung (Impeller), profile mode; đã gỡ tên dự án/máy.
Trạng thái: ✔ = đã chạy thật (Flutter 3.47.8, 2026-11-11, app tạm: analyze + test) · 📖 = từ ghi chú đo · ◻ = chưa kiểm chứng.

## Vì sao 📖
`SvgPicture.asset` parse SVG lúc chạy với các optimizer TẮT (mask/clip/overdraw) → mỗi `<mask>` thành `saveLayer`
(offscreen pass) trên **mỗi frame** icon được vẽ. Một icon 4 mask lặp trong list → khoảng 16–22 saveLayer/frame → giật raster
(đo được ~28% frame đỏ trước khi sửa, ~0 sau). Lỗi nằm ở GPU/raster, không phải UI thread.

## Khi nào dùng
- SVG có `<mask>`, `clip-path`, hoặc icon lặp nhiều lần trong list/grid → **precompile lúc build**.
- SVG đơn giản (chỉ path/fill), dùng ít → `SvgPicture.asset` vẫn ổn; theo cách dự án đang làm.
- Icon nhỏ mà design xuất nhóm `opacity`/`mix-blend-mode`/`filter` → compiler không gỡ được: xin design xuất lại dạng đã flatten, hoặc dùng PNG/WebP.

## Cách làm ✔ (pubspec + tải được trong widget test)
```yaml
dependencies:  { flutter_svg: any, vector_graphics: any }
dev_dependencies: { vector_graphics_compiler: any }
flutter:
  assets:
    - path: assets/icons/compiled/      # CHỈ đặt SVG cần compile vào thư mục này
      transformers:
        - package: vector_graphics_compiler
```
```dart
import 'package:flutter_svg/flutter_svg.dart';
import 'package:vector_graphics/vector_graphics.dart';

SvgPicture(const AssetBytesLoader('assets/icons/compiled/masked.svg'), width: 24, height: 24)
```
Thêm dependency (`flutter pub add …`) chỉ sau khi người dùng đồng ý; sau đó `flutter pub get`, `flutter analyze`, `flutter test`.
Đã thử ✔: SVG có `<mask>` (hình vuông đục lỗ tròn) đặt trong thư mục `compiled/`, widget test dựng `SvgPicture(AssetBytesLoader(path))`
không lỗi. Đổi màu: truyền `colorFilter` của `SvgPicture` cho icon nhỏ; KHÔNG áp `colorFilter` lên ảnh lớn/lặp (bake màu vào asset).

## Quy tắc
- Không dùng `SvgPicture.asset` cho file trong `compiled/` (📖 nó là nhị phân đã tối ưu) và không dùng `AssetBytesLoader` cho SVG thô
  nằm ngoài thư mục có transformer. Thư mục `compiled/` chỉ chứa SVG định biên dịch.
- Màu/kích thước icon lấy từ token dự án; tên asset theo quy ước dự án; khai báo thư mục đúng trong `pubspec.yaml`.
- Đo hiệu quả (profile mode, máy thật, DevTools Performance – skill `flutter-performance` nếu dự án có): số `saveLayer` mỗi frame
  trước/sau ◻ chưa đo trong kit này; đừng khẳng định đã hết giật khi chưa đo.
- Tránh thêm `Opacity`/`ShaderMask`/`BackdropFilter`/`ColorFiltered` lên cây con lớn – mỗi cái là một saveLayer.
