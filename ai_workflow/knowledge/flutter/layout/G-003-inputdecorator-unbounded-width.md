---
id: G-003
type: gotcha
area: flutter/layout
title: An InputDecorator cannot have an unbounded width – TextField trong Row
tags: [flutter, layout, textfield, row, form]
triggers: [An InputDecorator, which is typically created by a TextField, cannot have an unbounded width]
source: https://docs.flutter.dev/testing/common-errors
verified: official
updated: 2026-11-09
confidence: high
status: active
---
## Nguyên nhân
`TextField`/`TextFormField` trong `Row` không có ràng buộc chiều rộng.
## Cách xử lý
Bọc bằng `Expanded` hoặc `SizedBox(width: …)`.
