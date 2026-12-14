---
id: G-008
type: gotcha
area: flutter/bug
title: ScrollController attached to multiple scroll views – dùng chung controller
tags: [flutter, scroll, controller, tabs]
triggers: [ScrollController attached to multiple scroll views, The provided ScrollController is currently attached to more than one ScrollPosition]
source: https://docs.flutter.dev/testing/common-errors
verified: official
updated: 2026-11-09
confidence: high
status: active
---
## Nguyên nhân
Một `ScrollController` gắn cho nhiều `ListView`/`SingleChildScrollView` (hay gặp với TabBarView, PageView giữ nhiều trang).
## Cách xử lý
Mỗi scrollable một controller riêng (tạo trong `initState`, dispose trong `dispose`), hoặc dùng `PrimaryScrollController` cho scrollable chính.
