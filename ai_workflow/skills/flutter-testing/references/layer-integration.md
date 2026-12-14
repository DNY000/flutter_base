# Integration test – "IT" (tầng 4) – cách viết, mẫu, bẫy, checklist

Quy định tầng: `../SKILL.md`. Máy ảo/app xác định: `rule-determinism.md`. Thiết kế case: skill `flutter-test-case-design`. Nguồn: Flutter docs (integration testing) + chạy thật (Flutter 3.47, iOS Simulator: `flutter test integration_test -d <id>` PASS).

## Khi nào dùng / không dùng
- **Dùng:** luồng **hai màn trở lên** phải cùng chạy – điều hướng + truyền kết quả, route guard/deep link nội bộ, state sống qua nhiều màn (giỏ hàng, form nhiều bước), lưu storage rồi mở lại app. **Nguồn dữ liệu thử** (`TestApiServer` hoặc API dev), app THẬT chạy trong process Flutter trên máy ảo (ổn định, nhanh, thấy được widget tree).
- **Không:** một màn (state THẬT, dữ liệu thử) → widget (`layer-widget.md`); hộp thoại quyền/thông báo/WebView/Home, picker ảnh → Patrol (`layer-patrol.md`; opt-in theo dự án); backend dev/stage thật, push thật, smoke trên app đã cài → Maestro (`layer-maestro.md`); chi tiết UI từng màn → widget. Không viết cùng kịch bản ở IT và Maestro.

## Cài và đặt tên
`dev_dependencies: integration_test: {sdk: flutter}` (hỏi người dùng trước khi thêm package). File `integration_test/<luồng>_flow_test.dart` (đề xuất của kit; bắt buộc đuôi `_test.dart`). `main()` mở đầu bằng `IntegrationTestWidgetsFlutterBinding.ensureInitialized();`. `testWidgets('<luồng> khi <điều kiện> thì <kết quả>')`.

## Cách viết
1. **Dựng app THẬT, chỉ đổi cấu hình ranh giới I/O.** Tách `main()` thành hàm nhận cấu hình (`Future<Widget> buildApp({String? baseUrl})` hoặc `main_e2e.dart`) – đồ thị DI, repository, router vẫn là bản thật; `baseUrl` trỏ tới API dev (`TEST_DART_DEFINE_FILE`, `@Tags(['network'])`) hoặc máy chủ thử `TestApiServer` cho tình huống lỗi. Dùng lại `test/builders/` (dữ liệu mẫu). Thời gian ở tầng này là THẬT (live binding: `pump(Duration)` chờ bằng `Timer` thật – 📖 đọc mã Flutter 3.47.8), assert theo quan hệ; muốn tua debounce/timeout/hết hạn thì test ở tầng unit/widget bằng `fakeAsync`/`pump(Duration)` (`rule-real-stack.md`). Cách cấp cấu hình theo thư viện state: mục "Cấp cấu hình ranh giới I/O" bên dưới (✔ chạy với máy chủ thử cục bộ trên máy dev; ◻ chưa chạy với API dev thật của một dự án).
2. **Chọn phần tử:** `Key`/type dùng được ngay trong test Dart. Nếu dự án có Maestro hoặc muốn một nguồn id chung cho mọi tầng thì dùng `find.bySemanticsIdentifier(id)` thẳng được – `testWidgets` mặc định `semanticsEnabled: true` (tự bật và tự đóng handle; ✔ chạy `flutter test` 2026-11-17, Flutter 3.47.8), KHÔNG cần `tester.ensureSemantics()`. Chỉ khi test đặt `semanticsEnabled: false` mới phải gọi `tester.ensureSemantics()` và `handle.dispose()` trong thân test (không `addTearDown` – Flutter báo "A SemanticsHandle was active"); `enterText` phải nhắm `TextField` bên trong: `find.descendant(of: finder, matching: find.byType(TextField))`. Quy ước id: `tool-maestro-selectors.md`. Không ép `Semantics` chỉ để viết integration test.
3. **Chờ đúng cách:** `pumpAndSettle` **treo** nếu có animation vô hạn (indicator, shimmer, Lottie) → `pump(const Duration(milliseconds: 300))` hoặc `pumpUntil(tester, () => finder.evaluate().isNotEmpty)` (`test/helpers/wait_until.dart`: vòng lặp pump có timeout, chờ thật). Timeout mặc định của `pumpAndSettle` là **10 phút** (✔ đọc SDK 3.47.8) – ở tầng này luôn đặt ngắn: `pumpAndSettle(const Duration(milliseconds: 100), EnginePhase.sendSemanticsUpdate, const Duration(seconds: 10))` để animation vô hạn báo `pumpAndSettle timed out` thay vì treo cả lượt chạy.
4. **Assert màn ĐÍCH** (vd. gốc màn Home) và trạng thái sống qua nhiều màn; không assert số lần gọi nội bộ. Mỗi test tự đứng: reset `SharedPreferences.setMockInitialValues`, singleton ở đầu test.
5. **Case xấu:** máy chủ thử trả lỗi/timeout/401 giữa luồng (`respond(..., status:, delay:)`); back giữa chừng; mở màn cần đăng nhập khi chưa đăng nhập → về Login, sau đăng nhập tới đúng màn; tắt-mở app (storage) còn dữ liệu.
6. Hiệu năng (jank): file riêng cùng thư mục + `dev perf test` (skill `flutter-performance`), không trộn với test chức năng.

## Mẫu (dùng `Semantics(identifier)`; chỉ chạy test Dart thì thay bằng `find.byKey(const Key('…'))`)
```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:my_app/app.dart';                 // buildApp({String? baseUrl}) – tách khỏi main() (bước 1): app THẬT, chỉ đổi baseUrl
import '../test/helpers/test_api_server.dart';    // TestApiServer, resolveApiBaseUrl(), usesRealApi
import '../test/helpers/wait_until.dart';         // pumpUntil

void main() {
  // Binding này KHÔNG chặn HTTP (khác testWidgets trong test/ → không cần allowRealHttp).
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  group('Đăng nhập', () {
    late TestApiServer api;
    setUp(() async => api = await TestApiServer.start());
    tearDown(() => api.close());

    testWidgets('đăng nhập → Home', (tester) async {
      api.respond('POST', '/login', json: {'token': 't'});   // dữ liệu thử; trỏ API dev thật (API_BASE_URL) thì bỏ dòng này
      // find.bySemanticsIdentifier dùng thẳng: testWidgets mặc định semanticsEnabled: true → không cần ensureSemantics()
      await tester.pumpWidget(await buildApp(baseUrl: resolveApiBaseUrl()));
      await tester.pumpAndSettle(const Duration(milliseconds: 100), EnginePhase.sendSemanticsUpdate, const Duration(seconds: 10));

      // identifier nằm ở Semantics bọc ngoài → tìm TextField bên trong nó để enterText
      Finder field(String id) =>
          find.descendant(of: find.bySemanticsIdentifier(id), matching: find.byType(TextField));
      await tester.enterText(field('login_email'), 'a@b.c');
      await tester.enterText(field('login_password'), 'pw');
      await tester.tap(find.bySemanticsIdentifier('login_submit'));
      // Chờ theo điều kiện, KHÔNG pumpAndSettle: mạng thật (API dev, emulator) chậm hơn máy chủ cục bộ → pumpAndSettle trả về trước khi phản hồi tới
      await pumpUntil(tester, () => find.bySemanticsIdentifier('home_screen').evaluate().isNotEmpty, reason: 'chưa tới màn Home');

      expect(find.bySemanticsIdentifier('home_screen'), findsOneWidget);   // assert màn hình ĐÍCH
    });
  });
}
```
✔ đã chạy iOS Simulator (iPhone 13, iOS 18.6) VÀ Android Emulator (Pixel_10, system image android-37.0), Flutter 3.47.8, 2026-11-12 (bản mẫu CŨ có `ensureSemantics()` + `finally`): `bySemanticsIdentifier` + `buildApp(baseUrl:)` + `TestApiServer` – 2/2 xanh. Bản mẫu hiện tại bỏ `ensureSemantics()`: ✔ `find.bySemanticsIdentifier` chạy được không cần nó trong `testWidgets` (host, `flutter test`, 2026-11-17; `semanticsEnabled: false` → `StateError`; `addTearDown(handle.dispose)` → "A SemanticsHandle was active"); ✔ trên máy ảo cũng vậy (`integration_test`, bản mẫu bỏ `ensureSemantics()`, 2/2 xanh trên iOS Simulator iPhone 13 VÀ Android emulator Pixel_10, 2026-11-17; test đặt `semanticsEnabled: false` thì tự `ensureSemantics()` + `handle.dispose()` trong thân test cũng xanh) (đăng nhập → Home; server trả 401 → ở lại Login, hiện lỗi). `TestApiServer` chạy trong chính tiến trình app trên máy ảo nên `baseUrl` localhost dùng được. Chế độ "API thật" ✔ với một máy chủ HTTP cục bộ trên máy dev (không phải API dev của dự án – cái đó ◻) (Android: `--dart-define=API_BASE_URL=http://10.0.2.2:<cổng>` – emulator thấy máy dev qua `10.0.2.2`): test chờ bằng `pumpUntil` xanh; test ép tình huống bằng `server.respond` (401…) phải `skip: usesRealApi` (`testWidgets('…', skip: usesRealApi, …)`) vì API thật không tạo được tình huống đó. `dev e2e nightly` truyền `E2E_DART_DEFINES` cho cả integration_test lẫn Patrol, nên đặt `API_BASE_URL` ở đó = mọi test này chạy với API đó. Máy Android thật: ◻.

## Cấp cấu hình ranh giới I/O theo thư viện state (Bloc ✔ iOS Simulator; Riverpod ✔ ở widget test, chưa qua `buildApp` trên máy ảo; Provider 📖)
Tách `main()` thành hàm nhận cấu hình để dựng app y hệt bản thật, chỉ khác `baseUrl`/thư mục tạm (chỉ đổi ranh giới I/O, KHÔNG thay lớp logic):
- **Riverpod:** `ProviderScope(overrides: [apiBaseUrlProvider.overrideWithValue(baseUrl)], child: const MyApp())` (nếu dòng này nằm trong file test thì kèm `// real-stack: ignore cấu hình ranh giới I/O: chỉ đổi base URL` – TS009).
- **Bloc/Cubit:** `RepositoryProvider<ItemRepository>(create: (_) => ItemRepository(baseUrl: baseUrl), child: const MyApp())` (repository THẬT; các `BlocProvider` trong app tự lấy từ context).
- **Provider:** `MultiProvider(providers: [Provider<ItemRepository>(create: (_) => ItemRepository(baseUrl: baseUrl)), ...], child: const MyApp())`.
State sống qua nhiều màn (giỏ hàng, form nhiều bước) là lý do chính để có integration test.

## Chạy
`flutter test integration_test -d <id máy ảo>` (`dev e2e devices` xem id) · hằng đêm `dev e2e nightly` (tự truyền `E2E_FLAVOR`, `E2E_DART_DEFINES`). **Lệnh này GỠ app khỏi máy ảo khi kết thúc** (đã gặp: flow Maestro chạy sau đó báo "Unknown error" / `FBSOpenApplicationServiceErrorDomain code=4`) → chạy xong phải `dev e2e build <nền tảng>` lại trước khi chạy Maestro (`dev e2e run` báo rõ nếu app chưa cài). Nightly đã xếp Maestro TRƯỚC integration_test và build lại mỗi đêm; thứ tự: `rule-combine.md`.

## Debug nhanh
| Triệu chứng | Nguyên nhân thường gặp |
|---|---|
| `StateError: Semantics are not enabled` | test đặt `semanticsEnabled: false` – bỏ tham số đó (mặc định bật), hoặc gọi `tester.ensureSemantics()` |
| `A SemanticsHandle was active at the end of the test` | tự gọi `ensureSemantics()` rồi dispose bằng `addTearDown` – dispose trong thân test, hoặc bỏ hẳn (không cần) |
| `findsNothing` dù id có trong code | màn hình chưa dựng (thiếu `pump`), phần tử ngoài vùng nhìn (`ensureVisible`/`scrollUntilVisible`), hoặc `skipOffstage` (route cũ) |
| `enterText` lỗi "no TextField" | finder trả về Semantics bọc ngoài – dùng `find.descendant(of: …, matching: find.byType(TextField))` |
| Treo ở `pumpAndSettle` / `pumpAndSettle timed out` | còn animation vô hạn – xem "Chờ đúng cách" (đặt timeout ngắn để thấy lỗi thay vì treo) |
| Gọi mạng thật | `buildApp` chưa nhận `baseUrl` nên gọi nhầm môi trường – sửa tại gốc, đừng thêm retry |

## Kiểm tra xong
- [ ] Luồng thật sự cần ≥ 2 màn (một màn → widget test). · [ ] Nguồn dữ liệu thử (`TestApiServer`, hoặc API dev + `@Tags(['network'])`), không Fake/Mock lớp `lib/` (đồng hồ giả/`fakeAsync` được phép nhưng không tua được app đang chạy thật ở tầng này – tua thời gian ở unit/widget).
- [ ] Nếu dùng id Semantics: đúng quy ước (không cần `ensureSemantics()`). · [ ] Có ít nhất một case lỗi/back giữa chừng.
- [ ] Không trùng kịch bản với flow Maestro/Patrol. · [ ] Chạy 2 lần liên tiếp cùng kết quả; đã `dev e2e build` lại nếu cần Maestro sau đó.
