# Patrol (tầng 5 – tuỳ chọn, opt-in theo dự án) – quy trình, bẫy, checklist

Cài đặt Android/iOS, API native, finder, tag, chạy chung với Maestro, gỡ rối: **`tool-patrol.md`** (không lặp ở đây). Quy định tầng: `../SKILL.md`. Bẫy thật và quy trình chẩn đoán nằm trong knowledge của dev-tools: `G-023…G-027`, `R-004` (chẩn đoán Patrol fail), `R-005` (test case sheet → auto test) – tìm bằng `dev memory search "patrol"`.

## Dùng khi nào
Chỉ khi có **bước native trong test Dart**: quyền (cho phép **và** từ chối), thông báo, Home → mở lại, WebView/trình duyệt/app khác, Wi-Fi/dark mode, chọn ảnh. Không có bước native → `integration_test` (`layer-integration.md`). Chỉ cần bấm "Cho phép" đơn giản hoặc dự án chưa có Patrol → Maestro (`layer-maestro.md`). Patrol cần `patrol_cli`, sửa native Android/iOS, bản build kiểm thử riêng, Flutter ≥ 3.32 → **hỏi người dùng trước khi thêm**; không tự cài công cụ toàn cục (chỉ in lệnh).

## Đặt tên và chỗ đặt
`patrol_test/<tính_năng>_test.dart` · `patrolTest('<mô tả hành vi>', tags: ['native'], ($) async {…})` (**`patrolTest`**, không phải `patrol(...)`) · tên test/group **không chứa `/`** (G-025) · `patrol_test/helpers/` cho harness dùng chung · khung: `dev test init --patrol`.

## Quy trình viết (bổ sung cho `tool-patrol.md` mục 5)
1. **Đọc code trước, chạy một test thăm dò** (`expect(1 + 1, 2)`, không gọi code app) để chắc hạ tầng ổn rồi mới viết test thật.
2. **Khởi tạo app:** không gọi `main()`, `runApp()`/`ensureInitialized`, không đổi `FlutterError.onError`; gọi hàm dựng app `await` được rồi `$.pumpWidgetAndSettle(app)`.
3. **Lỗi async không bắt** (Crashlytics ghi đè `onError`, API `completeError`, FCM `getToken` trên simulator) làm test fail/treo: init Firebase đúng một lần và trả lại `onError` ngay; chạy thân test trong `runZonedGuarded`, chỉ bỏ qua lỗi nhiễu ĐÃ BIẾT (khớp chính xác kiểu + mã), báo lỗi gốc cho chủ code (G-024). Frame của app chạy ở zone CHA nên `runZonedGuarded` không thấy lỗi do app tự khởi tạo (query nền sau đăng xuất…): gán lại `PlatformDispatcher.instance.onBeginFrame/onDrawFrame` trong zone phiên (G-024, mục 2026-11-20).
4. **Một phiên cho một nhóm case** (iOS: mỗi `patrolTest` = một process app mới, G-025): mở app một lần, case chạy tuần tự, mỗi case tự đưa màn về sạch, lỗi ghi nhận rồi đi tiếp, cuối phiên fail kèm bảng kết quả; case đổi màn/rời app xếp cuối. Đăng nhập ở **`patrolSetUp`** (lỗi → các case BLOCKED kèm lý do); case sửa dữ liệu thật có **`patrolTearDown`** trả lại. Dùng `patrolSetUp`/`patrolTearDown` (patrol ≥ 3.1), KHÔNG dùng `setUp`/`tearDown` của flutter_test: bản của Patrol chỉ chạy `body` khi native yêu cầu thực thi đúng test đó (✔ đọc `patrol-4.11.0/lib/src/common.dart` và chạy spike 2 `patrolTest` + `print` trên Android emulator Pixel_10, 2026-11-17: mỗi lần khởi chạy bản build kiểm thử `patrolSetUp`/`patrolTearDown` chạy ĐÚNG 1 lần cho test được yêu cầu, còn `setUp` thường chạy thêm cho cả test KHÔNG được yêu cầu – 2 test/2 lần khởi chạy = 2× `patrolSetUp` nhưng 4× `setUp`; ✔ iOS Simulator iPhone 13, iOS 18.6 cho đúng kết quả đó).
   - **Không thoát/kill/mở lại app giữa case**, kể cả để "cho sạch". Ngoại lệ: case mà chính hành vi cần kiểm chỉ có khi app bị tắt (còn đăng nhập sau khi mở lại, khởi động nguội/deep link, đổi thứ chỉ đọc lúc khởi động) – xếp cuối phiên, ghi lý do. Đưa app ra nền rồi `openApp()` không phải kill.
   - **Thiếu tài khoản hoặc thao tác chưa chắc:** ghi câu hỏi, bỏ qua (test báo BLOCKED kèm lý do, không `skip` trần), chạy tiếp; cuối phiên hỏi gộp rồi chạy lại riêng các case đó (`flutter-test-from-cases/references/complete-steps.md` mục 10).
   - **Thiếu dữ liệu một phần = BLOCKED, không PASS giảm độ phủ:** case nói "gồm A và B" mà dữ liệu chỉ có A thì báo BLOCKED kèm lý do (chọn dữ liệu khác), đừng chạy riêng A rồi báo PASS.
   - **Case âm tính trên backend THẬT có thể GHI dữ liệu thật:** sheet nói "để trống/nhập sai → lỗi" nhưng app đã đổi nghiệp vụ thì app lưu thành công. Trước khi chạy, đọc hàm dựng payload hiện tại của app; `tearDown` snapshot và trả MỌI trường case có thể đổi, kể cả trường đi kèm không hiện trên màn (mã vùng). Hồ sơ đã bẩn thì khôi phục bằng API (đăng nhập → PATCH đủ trường → đọc lại), chi tiết ở knowledge G-048.
   - **`tearDown` cũng cần cửa sổ bỏ qua lỗi API không bắt như `setUp`:** bước trả dữ liệu (đăng nhập lại, đổi lại giá trị) cũng gọi API; không bật thì một lỗi API ở đó làm chết cả phiên giữa chừng, bỏ dở việc trả dữ liệu.
   - **Assert theo cấu trúc widget thật, không `findsWidgets`/`greaterThan(0)`:** đọc widget để biết cái gì LUÔN được vẽ (tiêu đề, các mục cố định, mỗi phần tử một lần) và đếm theo dữ liệu backend (gọi lại service thật với đúng id của màn đang mở), đừng chỉ kiểm "có gì đó hiện ra".
5. **Hộp thoại quyền:** `isPermissionDialogVisible()` rồi `grantPermissionWhenInUse()`/`denyPermission()`; ở màn không được xin quyền thì assert **không** có hộp thoại bất ngờ.
6. **Finder:** `$(#key)` / `$('chữ')` dùng thẳng được (không cần `Semantics`). `$(find.bySemanticsIdentifier('id'))` chỉ khi dự án có Maestro hoặc muốn một nguồn id chung – dùng thẳng được, KHÔNG cần `ensureSemantics()`: `patrolTest` mặc định `semanticsEnabled: true` (📖 `common.dart`; chỉ gọi `$.tester.ensureSemantics()` + `dispose` trong thân test khi đặt `semanticsEnabled: false`).
7. **Giới hạn đã biết:** Simulator iOS không lấy được nội dung Safari (G-026) → chỉ khẳng định "đã rời app", đừng tuyên bố đã kiểm URL; muốn kiểm URL thì đặt handler channel `url_launcher` chỉ để ghi nhận URL (dữ liệu) ở widget test hoặc dùng máy thật.
8. **Kiểm môi trường trước:** backend test là URL nào (flavor "dev" có thể trỏ chỗ khác); chốt chặn chỉ chạy case gọi backend khi URL nằm trong danh sách cho phép; một case đăng nhập thật xem tài khoản có tồn tại.

## Chẩn đoán khi fail (R-004) – bằng chứng trước, chạy lại sau (mỗi lần 2–10 phút)
1. Đọc dòng `Total` trong `Test summary`: **`Total: 0` = không test nào chạy** (exit code vẫn 0).
2. Chạy test thăm dò. Fail → hạ tầng: dòng `FLUTTER_TARGET` đặt cứng trong `ios/Runner.xcodeproj/project.pbxproj` đè `--target` → "did not become ready on port 8082" (G-023); tên có `/` (G-025).
3. Lấy lý do từ stdout của app trong `.xcresult` (`xcrun xcresulttool export diagnostics` vào thư mục MỚI, grep `Expected|Actual|EXCEPTION CAUGHT|Failed assertion|\[patrol\]`) – lệnh đầy đủ ở R-004.
4. Phân loại có bằng chứng: hạ tầng · lỗi nhiễu của app (G-024) · bug app thật (`Expected` ≠ `Actual` đúng ý spec) · lỗi test. Lặp nhanh khi viết: `patrol develop` (hot restart).

## Chạy
`patrol test [--tags smoke] [--flavor X]` (`dart` của Flutter đầu PATH; dự án ghim fvm: cú pháp ở mục "Lỗi hay gặp" của R-004). `dev e2e nightly` chạy `patrol_test/` **cuối cùng** và **không chạy lại** test Patrol (không retry); thứ tự và hai bản build: `rule-combine.md`.

## Kiểm tra xong
- [ ] Mỗi test Patrol có ít nhất một bước native. · [ ] Đã chạy test thăm dò; `Total` ≠ 0. · [ ] Tên không có `/`; không sửa `FlutterError.onError`.
- [ ] Case cùng nhóm gom thành phiên; có `patrolSetUp`/`patrolTearDown`; hộp thoại quyền có chủ đích. · [ ] Kỳ vọng lấy từ AC/sheet, không từ hành vi app. · [ ] App chỉ mở một lần cả phiên (kill/mở lại chỉ ở case đặc thù); case thiếu thông tin đã ghi, hỏi gộp, chạy lại.
- [ ] Chạy lặp cùng kết quả; ít nhất một case fail đúng chỗ chứng tỏ harness bắt được lỗi; điều chưa chạy được ghi rõ.
