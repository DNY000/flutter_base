---
name: flutter-navigation
description: Điều hướng Flutter theo router dự án đang dùng (go_router mặc định; Navigator 1.0/auto_route giữ nguyên, không migrate) – bảng route, typed route, redirect/guard đăng nhập, ShellRoute cho bottom tab, truyền tham số/nhận kết quả, PopScope/predictive back, test. Dùng khi thêm màn/route, tab giữ state, chặn màn khi chưa đăng nhập, redirect loop, nút back thoát app. (Deep link/push → flutter-push-deeplink nếu có)
---

# Flutter navigation

Nguồn: pub.dev `go_router` (docs + CHANGELOG), `go_router_builder`, docs.flutter.dev/ui/navigation,
docs.flutter.dev/platform-integration/android/predictive-back.
**Quy tắc số 1: dùng router dự án ĐANG dùng.** Dự án dùng `Navigator` 1.0 (`onGenerateRoute`, `pushNamed`) hoặc `auto_route` →
viết route mới theo đúng kiểu đó; **không migrate** sang go_router trong task (migrate = task riêng, người quyết định).

## 1. Nhận diện trước
```bash
grep -nE "^\s+(go_router|go_router_builder|auto_route|auto_route_generator|beamer|get):" pubspec.yaml
grep -rnE "GoRouter\(|TypedGoRoute|@RoutePage|onGenerateRoute|MaterialApp\.router|routerConfig" lib | head
grep -rnE "redirect:|refreshListenable|StatefulShellRoute|ShellRoute" lib | head
```
Đọc file router trung tâm (bảng route, redirect, error page) + **một route mới gần nhất** rồi làm theo mẫu đó (path dạng gì, đặt
tên route thế nào, có hằng số tên route không, typed hay string). Phiên bản go_router: đọc CHANGELOG của bản trong `pubspec.lock`
– API đổi giữa các major (vd. `params` → `pathParameters`, `onExit`, kiểu redirect).

## 2. Thêm một route (go_router)
1. Khai báo trong bảng route (cùng nhánh với màn hình cha để URL phân cấp: `/orders/:id`).
2. Tham số: id/khoá ngắn qua **path/query** (deep link được, sống qua restore); object lớn **không** qua `extra` (mất khi deep link,
   không serialize được cho web/restore) → truyền id, màn hình đích tự load.
3. Dùng `name` + hằng số (hoặc typed route) thay vì chuỗi path rải rác.
4. Màn hình đích parse + validate tham số; sai/thiếu → màn hình lỗi/empty, không crash.
5. Test (§7).

Mẫu route có path param + validate (✔ đã chạy), ví dụ ❌ object qua `extra`, typed route (chỉ khi dự án đã dùng `go_router_builder`) → [references/go-router-patterns.md](references/go-router-patterns.md).

## 3. go vs push, kết quả trả về
| Muốn | Dùng |
|---|---|
| Thay cả stack theo URL (tab, sau login, deep link) | `context.go(...)` / `goNamed` |
| Mở màn hình con, back quay lại | `context.push(...)` / `pushNamed` |
| Nhận kết quả từ màn con | `final picked = await context.push<Product>('/products/pick');` ở màn con `context.pop(product)` |
| Đóng dialog/bottom sheet | `Navigator.of(context).pop(value)` (dialog không phải route của go_router) |
Kết quả có thể `null` (người dùng back) – luôn xử lý. Sau `await` kiểm `if (!context.mounted) return;`.

## 4. Redirect / guard đăng nhập
Mẫu đầy đủ (redirect top-level, `refreshListenable`, giữ `from`, tránh vòng lặp) → [references/go-router-patterns.md](references/go-router-patterns.md).
- Redirect top-level đọc **state đồng bộ** (auth status đã load); trạng thái "đang kiểm tra" → về splash, không trả về login ngay.
- `refreshListenable` = Listenable của auth (ChangeNotifier/stream bọc lại) để router chạy lại redirect khi login/logout.
- Mọi nhánh trả `null` khi không cần đổi – thiếu điều kiện dừng là redirect loop.
- Tham số `from` chỉ chấp nhận path nội bộ bắt đầu bằng `/` (không mở URL ngoài) – skill `flutter-security`.
- Luồng đăng nhập Google/Apple/Facebook (nút, token gửi backend, liên kết/xoá tài khoản) → skill `flutter-social-login` nếu dự án có; skill này chỉ lo redirect.

## 5. Bottom tab
`StatefulShellRoute.indexedStack` – mỗi tab một `StatefulShellBranch` có navigator riêng, giữ stack + scroll khi đổi tab;
đổi tab bằng `navigationShell.goBranch(index, initialLocation: index == navigationShell.currentIndex)` (bấm lại tab đang mở → về gốc tab).
`ShellRoute` thường chỉ khi tab không cần giữ state riêng. Màn hình toàn màn hình (không bottom bar) đặt ngoài shell hoặc dùng `parentNavigatorKey: rootNavigatorKey`.

## 6. Back: PopScope & predictive back
- `WillPopScope` đã deprecated → `PopScope(canPop: …, onPopInvokedWithResult: (didPop, result) { … })` (Flutter ≥ 3.24; bản cũ hơn dùng `onPopInvoked`). `didPop == true` thì không pop lại.
- Form chưa lưu: `canPop: !hasUnsavedChanges`, trong callback hỏi xác nhận rồi `Navigator.of(context).pop()` (skill `flutter-forms`).
- Android predictive back (Android 14+, mặc định bật với app target Android 16 – kiểm trang Android chính thức): bật bằng
  `android:enableOnBackInvokedCallback="true"` trong manifest khi dự án chọn; logic chặn back phải nằm trong `PopScope`, không dựa
  vào bắt sự kiện phím back native.
- Back ở root của tab → về tab đầu hoặc thoát app theo quy ước dự án; không tự `SystemNavigator.pop()` ở nhiều nơi.

## 7. Deep link
URL deep link đi thẳng vào bảng route → route phải tự đủ (load theo id, không cần extra). Cấu hình App Links/Universal Links, push
→ route, `pendingRoute` khi chưa đăng nhập: skill `flutter-push-deeplink` nếu dự án có. Bật deep linking mặc định của Flutter hay tắt khi dùng `app_links` – theo skill đó (chưa có skill → theo cách dự án đang làm).

## 8. Lỗi kinh điển
`go` thay `push` (mất stack) hoặc ngược lại; tạo `GoRouter` trong `build()`; redirect async gọi API; `context` sau `await` không kiểm; điều hướng trong `build()`; hai cơ chế cùng xử lý deep link → giải thích đầy đủ trong references.

## 9. Kiểm chứng
- Unit: hàm redirect thuần (input: auth state + location → output path/null) cho mọi tổ hợp, gồm cả đang tải.
- Widget: `MaterialApp.router(routerConfig: router)` với router thật + repository THẬT (dữ liệu từ `TestApiServer`, `setUpAll(allowRealHttp)`; `flutter-testing` → `references/rule-real-stack.md`); `router.go('/orders/42')` →
  `pumpAndSettle` (hoặc `pumpUntil` khi chờ HTTP) → `expect(find.byType(OrderDetailScreen), findsOneWidget)`; tham số sai → `NotFoundScreen`; chưa login → LoginScreen.
- Kết quả trả về: push màn chọn → tap item → assert màn cha nhận giá trị. PopScope: `tester.binding.handlePopRoute()` giả lập back hệ thống.
- Luồng nhiều màn + guard: integration_test (bắt buộc theo `flutter-testing`). Lệnh: `flutter analyze`, `flutter test`.

## 10. Trong dev auto (không có người)
Thêm route theo router hiện có: làm luôn, ghi tên/path đã chọn vào RULINGS.md nếu AC không nói. Path/URL deep link phải khớp backend/marketing
mà không có trong spec → BLOCKED `requirements`. AC đòi đổi router (migrate) → BLOCKED `scope`. Kiểm deep link trên máy thật → `manual_checks`.

## Việc → đọc file nào
| Việc | Đọc |
|---|---|
| Mẫu route/typed route, redirect + guard, bottom tab, nhận kết quả, PopScope, test, Navigator 1.0/auto_route | [references/go-router-patterns.md](references/go-router-patterns.md) |
| Deep link, push → route | skill `flutter-push-deeplink` nếu dự án có |

## Xong khi
- [ ] Route mới theo đúng kiểu router và quy ước đặt tên của dự án
- [ ] Tham số qua path/query, validate ở màn đích; không object lớn qua `extra`
- [ ] go/push đúng ý đồ; kết quả trả về xử lý cả `null`; kiểm `context.mounted` sau `await`
- [ ] Guard đăng nhập không loop, có trạng thái đang tải, `from` chỉ nhận path nội bộ
- [ ] Bottom tab giữ state; màn toàn màn hình đặt đúng navigator
- [ ] Back/predictive back không làm mất dữ liệu form
- [ ] Test redirect + widget test route mới; deep link tới route mới đã thử (người dùng hoặc E2E)
