---
name: flutter-adaptive
description: Giao diện thích ứng Flutter – điện thoại, tablet/gập, web/desktop – theo lớp kích thước cửa sổ (compact/medium/expanded), LayoutBuilder/MediaQuery.sizeOf, NavigationBar↔NavigationRail, master-detail, giới hạn chiều rộng nội dung, chuột/bàn phím/hover/focus, xoay màn, SafeArea. Dùng khi app bị kéo giãn xấu trên tablet/web, RenderFlex overflow khi xoay, thêm bố cục nhiều cột, hỗ trợ bàn phím/chuột.
---

# Flutter adaptive / responsive

Nguồn: docs.flutter.dev/ui/adaptive-responsive, Material 3 window size classes; ví dụ ✔ chạy thật Flutter 3.47.8 (2026-11-11).
**Quy tắc số 1: chỉ làm adaptive cho nền tảng dự án THỰC SỰ phát hành** (grep `ios/ android/ web/ macos/` + yêu cầu task) – không thêm bố cục tablet/web khi app chỉ có điện thoại.

## 1. Nguyên tắc
| Chủ đề | Quy tắc |
|---|---|
| Đo gì | Theo **không gian cửa sổ** (`MediaQuery.sizeOf(context).width`, `LayoutBuilder` cho vùng con), **không** theo loại thiết bị/`Platform.isIPad` – cửa sổ có thể chia đôi/gập/đổi cỡ |
| Lớp kích thước | compact < 600 · medium 600–839 · expanded ≥ 840 (dp, theo Material 3); đặt ở **một** hàm dùng chung, không rải số 600 khắp nơi |
| API đúng | `MediaQuery.sizeOf(context)` thay `MediaQuery.of(context).size` (chỉ rebuild khi kích thước đổi); `LayoutBuilder` khi cần kích thước của cha |
| Điều hướng | compact: `NavigationBar` dưới · medium: `NavigationRail` · expanded: rail mở rộng/`NavigationDrawer`. Giữ **một** danh sách đích, render khác nhau (skill `flutter-navigation`) |
| Nội dung | Giới hạn chiều rộng đọc (`ConstrainedBox(maxWidth: ~640–840)` + căn giữa) thay vì kéo giãn form/văn bản toàn màn; lưới dùng `SliverGridDelegateWithMaxCrossAxisExtent` thay số cột cố định |
| Master-detail | expanded: danh sách + chi tiết cạnh nhau; compact: danh sách rồi đẩy màn chi tiết. Cùng một state, chỉ khác bố cục |
| Không khoá hướng | Không `setPreferredOrientations` chỉ-dọc nếu hỗ trợ tablet (Android 16+ bỏ qua khoá hướng trên màn ≥ 600dp; iPad yêu cầu hỗ trợ xoay nếu khai báo multitasking) – ◻ kiểm theo quy định store hiện hành |
| Chữ & chạm | Vẫn đủ vùng chạm 48dp và chữ co giãn (skill `flutter-accessibility`) |
| Input | Web/desktop: hover (`MouseRegion`), focus nhìn thấy, phím tắt (`Shortcuts`/`Actions`), cuộn bằng bánh xe, chọn văn bản (`SelectionArea`) |
| Hình/ảnh | Ảnh theo mật độ/kích thước hiển thị (`cacheWidth`), không tải ảnh 4K vào ô nhỏ (skill `flutter-performance`) |
| Web | Không `dart:io` (dùng `kIsWeb`/conditional import); URL/route thật (`go_router`), tải lần đầu có splash (skill `flutter-navigation`) |

## 2. Thứ tự làm
1. Chốt nền tảng + cỡ cửa sổ cần hỗ trợ (từ task/Figma: có frame tablet/web không).
2. Thêm hàm lớp kích thước + `AdaptiveShell` (mẫu dưới); chuyển điều hướng trước, rồi tới từng màn.
3. Sửa lỗi tràn: `Flexible/Expanded`, `Wrap`, cuộn được; thử cỡ chữ lớn.
4. Test bằng cỡ cửa sổ giả (mục 3) + chạy tay trên máy ảo tablet / `-d chrome` thay đổi kích thước.

## 3. Test (widget test, không cần máy ảo)
```dart
testWidgets('đổi điều hướng theo chiều rộng', (t) async {
  addTearDown(t.view.reset);
  t.view.physicalSize = const Size(400, 800); t.view.devicePixelRatio = 1;   // compact
  await t.pumpWidget(const MaterialApp(home: AdaptiveShell(body: SizedBox())));
  expect(find.byType(NavigationBar), findsOneWidget);
  t.view.physicalSize = const Size(1000, 800);                              // expanded
  await t.pumpWidget(const MaterialApp(home: AdaptiveShell(body: SizedBox())));
  expect(find.byType(NavigationRail), findsOneWidget);
});
```
Test ở các cỡ biên (599/600, 839/840) và xoay; golden theo cỡ nếu dự án có golden (skill `flutter-testing`).

Mẫu `AdaptiveShell` + master-detail + hover/phím tắt → [references/patterns.md](references/patterns.md).

## Xong khi
- [ ] Không còn RenderFlex overflow ở cỡ biên (599/600, 839/840) và khi xoay; chữ lớn vẫn đọc được.
- [ ] Điều hướng đổi đúng theo lớp kích thước; có widget test cỡ cửa sổ giả.
- [ ] Đã chạy tay trên máy ảo tablet hoặc `-d chrome` (nếu nền tảng đó được phát hành).
