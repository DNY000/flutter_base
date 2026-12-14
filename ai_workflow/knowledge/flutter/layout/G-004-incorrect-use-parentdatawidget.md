---
id: G-004
type: gotcha
area: flutter/layout
title: Incorrect use of ParentDataWidget – Expanded/Flexible/Positioned sai cha
tags: [flutter, layout, expanded, positioned, stack]
triggers: [Incorrect use of ParentDataWidget]
source: https://docs.flutter.dev/testing/common-errors
verified: official
updated: 2026-11-09
confidence: high
status: active
---
## Nguyên nhân
`Expanded`/`Flexible` không nằm TRỰC TIẾP trong `Row`/`Column`/`Flex`; `Positioned` không trực tiếp trong `Stack`; `TableCell` ngoài `Table`. Thường do bọc thêm `Padding`/`Container` ở giữa.
## Cách xử lý
Đưa widget lên làm con trực tiếp của cha cần thiết; chuyển `Padding` vào bên trong `Expanded`.
