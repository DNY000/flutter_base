---
id: G-006
type: gotcha
area: flutter/bug
title: Dùng BuildContext sau await – use_build_context_synchronously, crash "deactivated widget's ancestor" / setState after dispose
tags: [flutter, async, context, lifecycle, navigator, lint]
triggers: [use_build_context_synchronously, Don't use 'BuildContext's across async gaps, Looking up a deactivated widget's ancestor is unsafe, setState() called after dispose(), This widget has been unmounted]
confidence: high
status: active
---
## Hiện tượng
Crash/cảnh báo khi người dùng back trong lúc request đang chạy rồi code dùng `context`/`setState` sau `await`.
## Cách xử lý
```dart
final result = await repo.save();
if (!context.mounted) return;   // State: if (!mounted) return;
Navigator.of(context).pop(result);
```
Lấy `Navigator.of(context)`/`ScaffoldMessenger.of(context)` TRƯỚC `await` nếu cần dùng sau. ChangeNotifier: cờ `_disposed` trước `notifyListeners()`.
## Đã thử nhưng sai
`// ignore: use_build_context_synchronously` – chỉ tắt cảnh báo, crash vẫn còn.
