---
id: G-040
type: gotcha
area: flutter/bug
title: iOS SystemContextMenu assert 'Attempted to show while another instance was still visible' (Flutter 3.47): lỗi framework, chỉ debug; cách dựng test tái hiện
tags: [ios, context-menu, textfield, framework-bug]
triggers: [Attempted to show while another instance was still visible, SystemContextMenu, showWithItems, supportsShowingSystemContextMenu]
files: []
jira: 
verified: test
created: 2026-11-16
updated: 2026-11-16
confidence: medium
status: active
---

## Triệu chứng

Trên iOS, bản debug, khi thao tác với ô nhập: `Failed assertion ... text_input.dart: '_lastShown == null || _lastShown == this || !_lastShown!.isVisible'`
và thông báo "Attempted to show while another instance was still visible". Stack trỏ vào `_SystemContextMenuState.build` và `MaterialApp`, không có frame nào của code app.

## Nguyên nhân (đọc source Flutter 3.47.5)

- `TextField`/`TextFormField` mặc định dùng menu hệ thống của iOS (`material/text_field.dart:896`, `SystemContextMenu.isSupportedByField`).
- `_SystemContextMenuState.build` gọi `showWithItems` (`widgets/system_context_menu.dart:220`), còn instance cũ chỉ `hide()` trong `dispose`.
  Nếu menu cũ bị gỡ và menu mới được chèn trong CÙNG một frame, State mới build trước khi State cũ bị dispose (unmount ở finalizeTree), nên assert ném lỗi.
- Đây chỉ là `assert`, nên bản release bỏ qua và iOS tự thay menu cũ bằng menu mới. Bản debug thì có ô lỗi đỏ trong overlay, có thể chặn thao tác bấm (ảnh hưởng E2E).

## Đã thử nhưng KHÔNG tái hiện được (widget test, 2 ô TextFormField, iOS)

Nhấn giữ một ô 2 lần; nhấn giữ ô A rồi ô B; chạm đúp 2 lần; nhấn giữ rồi chạm. Cả 4 thao tác đều không lỗi. Thao tác thật gây lỗi chưa xác định (dự án A, 2026-11-16, đang hỏi người dùng).

## Cách dựng test (gotcha)

- Phải đặt `MediaQuery(...copyWith(supportsShowingSystemContextMenu: true))` trong `MaterialApp.builder`. Đặt trong `home` thì Overlay nằm ngoài tầng đó,
  và gặp assert khác là `SystemContextMenu.isSupported(context)` (ô lỗi đỏ phủ toàn màn).
- Cần thêm `debugDefaultTargetPlatformOverride = TargetPlatform.iOS` (nhớ trả về null), và mock `SystemChannels.platform`.

## Hướng sửa (phải đánh đổi)

1. Không sửa: ghi nhận là lỗi framework chỉ có ở debug.
2. Đặt `contextMenuBuilder: (c, s) => AdaptiveTextSelectionToolbar.editableText(editableTextState: s)` để bỏ menu hệ thống.
   Đổi lại, trên iOS 16 trở lên, mỗi lần dán người dùng phải bấm "Allow Paste", tức trải nghiệm bản release kém đi.
