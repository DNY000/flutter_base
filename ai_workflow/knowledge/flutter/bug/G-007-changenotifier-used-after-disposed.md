---
id: G-007
type: gotcha
area: flutter/bug
title: A ChangeNotifier was used after being disposed – notifyListeners sau dispose
tags: [flutter, provider, changenotifier, async, lifecycle]
triggers: [A ChangeNotifier was used after being disposed, was used after being disposed]
confidence: high
status: active
---
## Nguyên nhân
Request async hoàn thành sau khi màn hình/Provider bị dispose rồi gọi `notifyListeners()`; hoặc tạo `ChangeNotifierProvider.value` với notifier đã dispose.
## Cách xử lý
Cờ `_disposed` (set trong `dispose()`), kiểm tra trước `notifyListeners`; huỷ subscription/timer trong `dispose`; dùng `ChangeNotifierProvider(create:)` cho notifier do màn hình sở hữu, `.value` chỉ cho notifier sống lâu hơn.
