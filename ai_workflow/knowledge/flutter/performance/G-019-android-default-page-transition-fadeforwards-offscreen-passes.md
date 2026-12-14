---
id: G-019
type: gotcha
area: flutter/performance
title: Hiệu ứng chuyển trang mặc định Android (FadeForwards) làm mờ cả 2 trang → raster giật lúc push/pop trên máy OpenGL ES
tags: [flutter, performance, raster, navigation, transition, android]
triggers: [giật khi chuyển màn, push route lag, page transition jank]
files: []
jira: 
created: 2026-11-04
updated: 2026-11-04
confidence: high
status: active
---
## Hiện tượng
Màn hình đứng yên/cuộn thì mượt, nhưng frame đỏ (Raster) xuất hiện **theo cụm 4–6 frame** đúng lúc push/pop route.
Timeline: ở frame chậm `SurfaceFrame::Submit` lớn hơn hẳn `SurfaceFrame::Encode` (chờ GPU vẽ xong ~10 ms+) → GPU bão hoà, không phải code Dart.

## Nguyên nhân
Flutter 3.4x trên Android mặc định `PredictiveBackPageTransitionsBuilder` → `FadeForwardsPageTransitionsBuilder`: trượt + **làm
mờ cả trang mới lẫn trang cũ**. Mỗi lớp mờ toàn màn hình = một lượt vẽ offscreen toàn màn hình mỗi frame trong ~300 ms; cộng
nền/ảnh lớn của trang cũ là quá sức GPU máy tầm trung chạy Impeller OpenGL ES.

## Cách xử lý
Dùng hiệu ứng chỉ trượt (thay đổi UX – báo design/PO; Android có thêm vuốt mép trái để back):
```dart
import 'package:flutter/cupertino.dart' show CupertinoPageTransitionsBuilder; // 3.4x: material không export nữa
ThemeData(pageTransitionsTheme: const PageTransitionsTheme(builders: {
  TargetPlatform.android: CupertinoPageTransitionsBuilder(),
  TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
}))
```
Route tạo bằng `PageRouteBuilder` tự định nghĩa transition → không theo theme, phải sửa riêng.

## Cách tránh
Đo ngay chuyển trang trên một máy Android tầm trung (profile mode) khi dựng app mới; một frame ~100 ms ở lần chuyển đầu tiên
thường là chuẩn bị shader/texture lần đầu, chấp nhận được – cụm frame đỏ ở MỌI lần chuyển mới là vấn đề.
