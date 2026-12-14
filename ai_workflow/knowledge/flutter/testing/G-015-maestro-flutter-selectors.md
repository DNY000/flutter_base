---
id: G-015
type: gotcha
area: flutter/testing
title: "Maestro + Flutter: flow PASS giả do assert yếu, tab không khớp text, bàn phím che ô nhập"
tags: [maestro, flutter, e2e, ios, semantics, test]
triggers: [Element not found, Assertion is false, is visible, Tab 1 of 4, flow pass nhưng app chưa vào, bàn phím che]
confidence: high
status: active
---
## Hiện tượng
- Flow đăng nhập báo PASS nhưng ảnh chụp vẫn ở màn hình login (đang loading).
- `assertVisible: "Planning"` lỗi dù tab hiển thị rõ.
- `tapOn` ô mật khẩu báo "Element not found" sau khi nhập email.
## Nguyên nhân
- `notVisible: <hintText>` luôn đúng ngay khi ô có chữ (hint biến mất) – không chứng minh đã chuyển màn hình.
- Tab của BottomNavigationBar có accessibilityText dạng `"Planning\nTab 2 of 4"` – text khớp NGUYÊN chuỗi theo regex.
- Bàn phím iOS che nửa dưới màn hình nhỏ (iPhone 13) → phần tử bị che coi như không thấy.
## Cách xử lý
- Assert phần tử của MÀN HÌNH ĐÍCH (`extendedWaitUntil: visible` + `assertNotVisible` màn cũ), luôn xem ảnh chụp cuối trước khi tin PASS.
- Regex cho phần đuôi: `'(Planning|Planering)[\s\S]*'` (YAML nháy đơn). Xem nhãn thật: `maestro --device <id> hierarchy | grep accessibilityText`.
- `hideKeyboard` sau mỗi `inputText` trước khi chạm phần tử bên dưới.
- Lâu dài: `Semantics(identifier: '...')` cho widget cần chạm → `id:` ổn định, không phụ thuộc ngôn ngữ.

## Bổ sung 2026-11-19 (ABC-123): Maestro không thấy RenderFlex overflow
Debug build vẽ dải vàng đen "BOTTOM OVERFLOWED BY N PIXELS" nhưng nó KHÔNG có trong cây accessibility → mọi `assertVisible` vẫn PASS dù thẻ cuối bị cắt.
Cách bắt: chụp `xcrun simctl io <udid> screenshot` trước mỗi bước rồi XEM ảnh (hoặc widget test bắt `tester.takeException()` trên khung trang thật + máy nhỏ 320x640;
font Ahem trong test thấp hơn font thật nên ca 402x874 có thể không đỏ dù máy thật tràn, xem G-028).
Maestro iOS cũng gộp các Text liền nhau không bấm được (tiêu đề + pinyin + câu Hán) thành MỘT nút: dùng regex con `[\\s\\S]*你好[\\s\\S]*`; `maestro hierarchy` in cây để kiểm.
