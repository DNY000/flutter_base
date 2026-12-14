---
id: G-002
type: gotcha
area: flutter/layout
title: Vertical viewport was given unbounded height – ListView/GridView trong Column
tags: [flutter, layout, listview, column, scroll]
triggers: [Vertical viewport was given unbounded height, RenderBox was not laid out, NEEDS-LAYOUT NEEDS-PAINT]
source: https://docs.flutter.dev/testing/common-errors
verified: official
updated: 2026-11-09
confidence: high
status: active
---
## Hiện tượng
`Vertical viewport was given unbounded height`, kéo theo hàng loạt `RenderBox was not laid out` (lỗi phụ – sửa lỗi đầu tiên).
## Nguyên nhân
`ListView`/`GridView` nằm trực tiếp trong `Column` (chiều cao không giới hạn).
## Cách xử lý
`Expanded(child: ListView(...))`, hoặc `SizedBox(height: …)`. Danh sách ngắn trong trang cuộn: `shrinkWrap: true` + `NeverScrollableScrollPhysics` (chỉ khi ít item – tốn hiệu năng). Tốt nhất: `CustomScrollView` + `SliverList`.
## Đã thử nhưng sai
`shrinkWrap: true` cho list dài → giật, build toàn bộ item.
