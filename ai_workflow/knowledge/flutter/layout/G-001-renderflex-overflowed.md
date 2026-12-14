---
id: G-001
type: gotcha
area: flutter/layout
title: A RenderFlex overflowed by N pixels – Row/Column con vượt kích thước
tags: [flutter, layout, overflow, row, column, text]
triggers: [A RenderFlex overflowed by, overflowed by pixels on the right, overflowed on the bottom]
source: https://docs.flutter.dev/testing/common-errors
verified: official
updated: 2026-11-09
confidence: high
status: active
---
## Hiện tượng
Sọc vàng-đen + log `A RenderFlex overflowed by 1146 pixels on the right/bottom`.
## Nguyên nhân
Con của `Row`/`Column` lớn hơn không gian cha (thường `Text` dài trong `Row`, hoặc màn hình nhỏ/font scale lớn, bàn phím bật).
## Cách xử lý
- Ngang: bọc con bằng `Expanded`/`Flexible`; `Text(maxLines:, overflow: TextOverflow.ellipsis)`.
- Dọc: `SingleChildScrollView`/`CustomScrollView`, hoặc `Expanded` cho phần co giãn.
- Ảnh/icon cố định kích thước theo `.w/.h` nhưng không cộng vượt chiều rộng màn hình nhỏ (320).
## Cách tránh
Widget test với `tester.view.physicalSize = Size(320, 640)` và textScaler 1.3; skill official `flutter-fix-layout-issues`.
