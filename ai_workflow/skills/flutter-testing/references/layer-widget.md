# Widget test và golden (tầng 2–3) – cách viết, bẫy, checklist

Quy định tầng: `../SKILL.md`. Thư mục/tên: `rule-organization.md`. **Chạy code thật, chỉ giả dữ liệu: `rule-real-stack.md`.** State theo thư viện (`.value`, `ProviderScope`): `state-bloc.md` / `state-riverpod.md` / `state-provider.md`. Dữ liệu xấu: `rule-hostile-data.md`. Golden: `tool-golden-alchemist.md`. A11y: skill `flutter-accessibility`.

## Kiểm gì / không kiểm gì
- **Kiểm:** hiển thị đúng theo từng trạng thái state (loading/empty/error/data), tap/nhập/cuộn gọi đúng hàm hoặc đổi state, thông báo validate, không overflow ở 320×640 và chữ lớn, a11y (`meetsGuideline`), l10n.
- **Không:** logic nghiệp vụ sâu (→ `layer-unit.md`), luồng nhiều màn (→ `layer-integration.md`), plugin/native thật, pixel (→ golden, cuối file).

## Cách viết
1. **Dựng bằng `pumpApp`** ở `test/helpers/pump_app.dart` – tên duy nhất của kit (agent `widget-tester` tìm đúng tên này; không tạo helper thứ hai). Chữ ký + cách dùng ở "Mẫu" bên dưới; chưa có file → `dev test init --state <bloc|riverpod|provider>`.
2. **State THẬT + repository THẬT**, trạng thái hiếm (lỗi, rỗng, 10.000 phần tử, chậm) tạo bằng nguồn dữ liệu (`TestApiServer.respond(...)`, `rule-real-stack.md`). Cấm `MockCubit`/`whenListen`, `overrideWith` provider logic, gán state từ test. HTTP thật trong `testWidgets` cần `setUpAll(allowRealHttp)` (thiếu → mọi request trả 400), bước khởi động request bọc `tester.runAsync` (thiếu → "A Timer is still pending") và chờ bằng `pumpUntil` (`test/helpers/wait_until.dart`: poll có timeout) – xem `rule-real-stack.md` và mẫu "Widget" của `state-*.md`. `BlocProvider(create: (_) => cubit)` sẽ đóng cubit – dùng `.value` khi cubit của test (lint TS006).
3. **Mỗi trạng thái một test:** loading, empty, error (hiện lỗi + có nút thử lại), data, và trạng thái trung gian (đang gửi → nút bị chặn). Side effect qua listener (SnackBar/điều hướng): để nguồn dữ liệu trả lỗi rồi `pump()` hai lần.
4. **Tìm widget:** theo type, `Key('…')` hoặc `find.bySemanticsIdentifier('id')`. Test Dart dùng `Key` trực tiếp được; chỉ dùng `bySemanticsIdentifier` khi dự án đã có id `Semantics` dùng chung với Maestro. `testWidgets` đã bật Semantics sẵn (`semanticsEnabled: true` mặc định) nên KHÔNG cần `tester.ensureSemantics()` ✔; chỉ khi test đặt `semanticsEnabled: false` mới ném "Semantics are not enabled" ✔; nếu tự gọi thì `handle.dispose()` **trong thân test**, không `addTearDown`. Chữ hiển thị lấy từ l10n, không hardcode.
5. **Overflow/chữ lớn:** `pumpApp(…, size: const Size(320, 640))` (tự reset) hoặc thủ công `tester.view.physicalSize = const Size(320, 640); tester.view.devicePixelRatio = 1; addTearDown(tester.view.reset);`, và chữ lớn bằng `tester.platformDispatcher.textScaleFactorTestValue = 2.0; addTearDown(tester.platformDispatcher.clearAllTestValues);` ✔ (KHÔNG bọc `MediaQuery(data: MediaQueryData(textScaler: …))` – làm `MediaQuery.sizeOf` = 0×0 ✔ nên widget phản hồi theo kích thước bị test sai); `RenderFlex overflowed` làm test fail – đó là điều muốn bắt.
6. `pumpAndSettle` chỉ khi không có animation vô hạn (indicator, shimmer); nếu có, dùng `pump(const Duration(milliseconds: 300))`. Timeout mặc định là 10 phút → đặt ngắn: `pumpAndSettle(const Duration(milliseconds: 100), EnginePhase.sendSemanticsUpdate, const Duration(seconds: 10))`; `pumpAndSettle timed out` = còn animation vô hạn ✔. Debounce/`Timer`/đếm ngược trong widget: `testWidgets` có sẵn đồng hồ giả → tua bằng `tester.pump(Duration)` (mẫu: `rule-real-stack.md`, mục "Đồng hồ"), không chờ thật; request HTTP thật vẫn cần `runAsync`/`pumpUntil`.
7. **Dữ liệu xấu** cho màn: text rất dài/emoji, danh sách 0/1/100 phần tử, lỗi 401/500/timeout, bấm hai lần, locale khác `en` (chọn dòng áp dụng ở `rule-hostile-data.md`).
8. **A11y:** `expectLater(tester, meetsGuideline(textContrastGuideline))`, `androidTapTargetGuideline`, `iOSTapTargetGuideline` (app có iOS), `labeledTapTargetGuideline` ✔ (không cần `ensureSemantics`). Nhãn/vai trò: `expect(tester.getSemantics(find.text('Lưu')), isSemantics(label: 'Lưu', isButton: true))` hoặc `matchesSemantics(…)` (khớp CẢ tập action/flag) ✔; KHÔNG dùng `containsSemantics` – deprecated từ Flutter 3.41 ✔ (analyze báo `deprecated_member_use` ở 3.47.8).
9. Mọi controller/state tạo trong test được dispose; ranh giới I/O theo `rule-real-stack.md` (mạng = máy chủ thử/API dev, storage tạm, channel chỉ trả dữ liệu mẫu); không Fake/Mock lớp `lib/`.

## Mẫu
```dart
// test/helpers/pump_app.dart – file scaffold của `dev test init`, DÙNG như có sẵn (không viết bản thứ hai). Chữ ký:
Future<void> pumpApp(WidgetTester tester, Widget child, {
  Widget Function(Widget app)? wrap,   // cấp state THẬT: ProviderScope(…) · BlocProvider.value(…) · MultiProvider(…) – xem state-*.md
  ThemeData? theme, Locale? locale,
  Iterable<LocalizationsDelegate<dynamic>>? localizationsDelegates,   // l10n của dự án → test đọc chữ thật
  Iterable<Locale> supportedLocales = const <Locale>[Locale('en')],
  Size? size,                          // vd. const Size(320, 640): bắt overflow, tự reset sau test
}) async { /* MaterialApp(home: child) → tester.pumpWidget(wrap?.call(app) ?? app) → tester.pump() */ }

testWidgets('khi ô rỗng thì nút Đăng nhập bị vô hiệu', (tester) async {
  await pumpApp(tester, const LoginScreen(),
      size: const Size(320, 640),
      wrap: (app) => app /* thay bằng state THẬT + repository THẬT, baseUrl = resolveApiBaseUrl() (state-*.md) */);
  final button = tester.widget<ElevatedButton>(find.byKey(const Key('login_submit')));
  expect(button.onPressed, isNull);
});
```

## Golden (Alchemist) – chỉ khi giao diện cần giữ nguyên
Chỉ cho component dùng chung/màn chính (sáng/tối, chữ dài), **không** cho mọi màn; `diffThreshold` = 0; chỉ commit ảnh CI (`goldens/ci/`). Cài đặt, lệnh, quy tắc: `tool-golden-alchemist.md` (cùng thư mục này). Baseline phải được người đối chiếu **design** duyệt (baseline chụp từ UI hiện tại chỉ phát hiện thay đổi). `flutter test --tags golden` / bỏ bằng `-x golden`.

## Lệnh
`dev test run test/path/x_widget_test.dart` · `LEAK_TRACKING=true flutter test` (leak controller/FocusNode, xem `tool-leak-test.md`) · `dev test run --mode mr`.

## Kiểm tra xong
- [ ] Đủ trạng thái loading/empty/error/data (tạo bằng nguồn dữ liệu, không state giả); có case dữ liệu xấu. · [ ] Không overflow ở 320×640 và chữ lớn; a11y guideline đạt.
- [ ] Không hardcode chữ; không `pumpAndSettle` khi có animation vô hạn; nếu tự gọi `ensureSemantics()` (thường không cần) thì `handle.dispose()` trong thân test.
- [ ] Đã thử làm test đỏ; xanh khi thứ tự ngẫu nhiên; `dev test run --mode mr` xanh.
