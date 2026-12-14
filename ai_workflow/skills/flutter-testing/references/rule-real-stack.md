# Quy tắc: chạy code THẬT của app, chỉ giả DỮ LIỆU

Chủ dự án quyết định (2026-11-11): test dùng Cubit/Bloc/Notifier, repository, service, model, router, widget THẬT, nối như trong app. Chỉ **dữ liệu đầu vào** là dữ liệu thử. Thay cho cách cũ "fake trước, mock khi cần". File này là bản hướng dẫn đầy đủ cho dev.
**Cập nhật 2026-11-13:** ĐỒNG HỒ được nới – ĐƯỢC điều khiển thời gian (`fakeAsync`, `package:clock`, `tester.pump(Duration)`, giờ cố định ở ranh giới), xem mục "Đồng hồ – điều khiển thời gian" bên dưới. Mọi điều cấm khác giữ nguyên.
✔ = đã chạy · 📖 = từ tài liệu · ◻ = chưa chạy (cần API dev / emulator / máy thật).

## CẤM trong `test/`
- Lớp `Fake<X>` / `Mock<X>` / `extends Mock` / `implements <lớp lib/>` thay repository, service, cubit, bloc, notifier, widget của app.
- `MockCubit`, `MockBloc`, `whenListen`; `when(() => repo.x()).thenReturn/thenAnswer` ép kết quả hàm logic của app.
- Bơm state giả: `emit` gọi từ test, `overrideWith` / `overrideWithValue` thay provider logic của app, `Provider.value` bọc đối tượng giả.
- Widget thay thế để né render.
- (Không cấm: đồng hồ giả/điều khiển thời gian – `fakeAsync`, `withClock`, `tester.pump(Duration)`; chỉ để điều khiển THỜI GIAN, không thay lớp logic của app.)
Muốn có loading / empty / error / data: để **nguồn dữ liệu** (ranh giới I/O) trả đúng tình huống, rồi để code thật tự đi tới trạng thái đó.

## Ranh giới I/O – dùng gì
| Ranh giới | Cách làm |
|---|---|
| **Mạng** | HTTP thật tới API môi trường dev (sau này đổi sang API server test chỉ bằng đổi cấu hình). Repository THẬT nhận `baseUrl` qua cùng đường như bản chạy thật (flavor / `String.fromEnvironment`). Tình huống lỗi/rỗng/chậm: máy chủ thử chạy thật trong test (`TestApiServer`, bên dưới) hoặc endpoint của môi trường test – vẫn là HTTP thật |
| **Đồng hồ** | ĐƯỢC điều khiển thời gian để test debounce/timeout/retry/hết hạn/đếm ngược nhanh và xác định: `fakeAsync` + `async.elapse`, `clock.now()`/`withClock` (`package:clock`), `tester.pump(Duration)`, hoặc giờ cố định inject ở ranh giới (mục "Đồng hồ – điều khiển thời gian"). Chạm I/O thật (HTTP) thì chờ THẬT: `waitUntil(() => …)` (test thường) hoặc `pumpUntil(tester, () => …)` (`testWidgets`) ở `test/helpers/wait_until.dart` – poll có điều kiện + timeout; không `Future.delayed` cố định |
| **Storage** | Bản thật: `SharedPreferences.setMockInitialValues` (là dữ liệu mẫu); drift/sqflite DB in-memory; hive/isar thư mục tạm; đóng + xoá ở `tearDown`. Trong `testWidgets` (đồng hồ giả), lệnh ghi đĩa thật mà code app gọi không-await (vd. `box.put`) **không bao giờ xong** → test báo xanh nhưng `(tearDownAll)` (`Hive.close()`) treo vô hạn (✔ Flutter 3.47.8, hive 2.2.3); bọc bước gây ghi bằng `await tester.runAsync(…)` (✔ hết treo). `flutter test --timeout` KHÔNG cắt được cú treo này (✔ thử `20s` vẫn treo quá 90 s) – muốn lộ nhanh thì đặt `TEST_TIMEOUT_MINUTES` thấp khi `dev test run`. Hive 4/`hive_ce`/isar ◻ chưa thử |
| **Plugin native** | `setMockMethodCallHandler` của channel chỉ để TRẢ DỮ LIỆU mẫu; code app gọi plugin vẫn chạy thật. Plugin nối native bằng Pigeon (vd. `in_app_purchase_android`) không chặn được bằng handler channel → thay `…Platform.instance` bằng bản trả dữ liệu mẫu, kèm `// real-stack: ignore <lý do>` (mẫu ✔ nếu dự án có skill `flutter-in-app-purchase`: §3.4 của nó). Cần native thật → integration / Patrol / Maestro; hộp thoại hệ thống bên thứ ba ghi "kiểm tay" |
| **Firebase** | Firebase Emulator Suite (không `fake_cloud_firestore`, không mock Firebase); chưa có emulator → dự án Firebase dev với dữ liệu test riêng |
| **Điều hướng / DI** | `GoRouter`/`Navigator` và đồ thị DI THẬT; chỉ đổi cấu hình ranh giới (base URL, thư mục tạm, channel). Không thay lớp logic |

## Ví dụ trước / sau
```dart
// TRƯỚC (cấm): thay repository bằng đối tượng giả rồi ép kết quả
final repo = _MockItemRepository();
when(() => repo.fetch()).thenAnswer((_) async => ['a', 'b']);
blocTest<ItemsCubit, ItemsState>('...', build: () => ItemsCubit(repo), ...);

// SAU: repository THẬT, máy chủ thử trả dữ liệu mẫu (HTTP thật trên localhost)
late TestApiServer server;
setUp(() async => server = await TestApiServer.start());
tearDown(() => server.close());

blocTest<ItemsCubit, ItemsState>('khi API trả 2 phần tử thì phát loading rồi success',
  setUp: () => server.respond('GET', '/items', json: ['a', 'b']),
  build: () => ItemsCubit(ItemRepository(resolveApiBaseUrl())),   // = server.baseUrl; có API_BASE_URL thì trỏ API dev
  act: (c) => c.load(),
  expect: () => const [ItemsState(status: ItemsStatus.loading),
                       ItemsState(status: ItemsStatus.success, items: ['a', 'b'])]);
```
Tạo tình huống: rỗng `respond('GET', '/items', json: [])` · lỗi `respond(..., status: 500, json: {'errorKey': 'server'})` · JSON hỏng `json: {'sai': 1}` · chậm/loading `respond(..., delay: Duration(milliseconds: 300))` (rồi `pump` tới khi thấy loading). API: `TestApiServer.start({...})`, `baseUrl`, `respond(method, path, {status, json, delay})`, `close()` ở `test/helpers/test_api_server.dart` (mẫu: `dev test init --state <lib>`). Mẫu chạy thật trên localhost ✔; chạy với API dev thật ◻.

## Helper của scaffold (`dev test init`) – dùng ĐÚNG tên này, không tự viết bản khác
| Helper | File | Việc |
|---|---|---|
| `resolveApiBaseUrl()` | `test/helpers/test_api_server.dart` | base URL cho repository THẬT: `API_BASE_URL` (dart-define → API dev) nếu có, không thì máy chủ `TestApiServer` vừa `start()`. **Luôn dùng hàm này thay `server.baseUrl`** để cùng một test chạy được với cả hai nguồn. `usesRealApi` = đang trỏ API dev (test dựa vào `respond(...)` thì bỏ qua/đổi dữ liệu) |
| `allowRealHttp()` | cùng file | `testWidgets` mặc định CHẶN `HttpClient` (mọi request trả **400**, đã kiểm chứng Flutter 3.47.8). Widget test cần HTTP thật phải `setUpAll(allowRealHttp)`. `integration_test`/Patrol không bị chặn. Kèm theo: bước KHỞI ĐỘNG request (`tap`, `pumpApp`, `router.go` + `pump`) bọc `tester.runAsync`, nếu không timer keep-alive 15 s của `HttpClient` rơi vào đồng hồ giả → `A Timer is still pending even after the widget tree was disposed` (✔ đã gặp; ngoại lệ: cubit do `BlocProvider(create:)` tạo thì bị đóng khi cây gỡ) |
| `pumpUntil(tester, cond)` / `waitUntil(cond)` | `test/helpers/wait_until.dart` | chờ điều kiện bằng poll có timeout (giờ thật). `pumpUntil` chạy I/O trong `tester.runAsync` rồi `pump` – **dùng thay cho** `runAsync(Future.delayed(...))` đoán số ms |
| `pumpApp(tester, child, {wrap, size, locale, …})` | `test/helpers/pump_app.dart` | dựng `MaterialApp` + scope state (`wrap`) – tên duy nhất của kit |
**Override cấu hình ranh giới I/O** (`apiBaseUrlProvider.overrideWithValue(resolveApiBaseUrl())`…) là hợp lệ nhưng TS009 khớp theo tên `*Provider.overrideWith…` nên vẫn báo: thêm ngay dòng trên `// real-stack: ignore cấu hình ranh giới I/O: chỉ đổi base URL, không thay lớp logic` (lý do ≥ 8 ký tự). Override provider logic của app thì KHÔNG được ignore.

## Widget test gọi API dev THẬT – bẫy đã gặp (✔ chạy thật 2026-11-20, Flutter 3.32.8)
Dùng khi chủ dự án chọn "dùng thẳng API dev" thay cho `TestApiServer`. Gắn `@Tags(['network'])`; cấu hình tài khoản/URL qua `TEST_DART_DEFINE_FILE` (`dev test` đổi thành `--dart-define-from-file`); bỏ qua bằng `TEST_SKIP_NETWORK=true`.
1. **URL mặc định trong code có thể là production.** `flutter test` không có Remote Config nên `baseUrl` mang giá trị mặc định. Đặt URL dev từ cấu hình test mà người dùng đã xác nhận (allowlist, vd. `TEST_ALLOWED_BASE_URL`) và TỪ CHỐI khi nó trùng mặc định trong code; chưa cấu hình → fail rõ, không chạy.
2. **`HttpOverrides.global = null` phải gọi SAU `TestWidgetsFlutterBinding.ensureInitialized()`** (binding cài lại bộ chặn HTTP lúc khởi tạo; gọi trước thì vô hiệu).
3. **HTTP thật chỉ chạy trong `tester.runAsync`**, kể cả bước khởi động request (`tap`/`pump` làm màn gọi API); chờ kết quả bằng `pumpUntil` (`test/helpers/wait_until.dart`).
4. **`Image.network` tải ảnh thật trong đồng hồ giả → `A Timer is still pending…` (timer keep-alive 15 giây của HttpClient).** Cho ảnh nhận PNG giả bằng hook chính thức `debugNetworkImageHttpClientProvider` (API vẫn đi mạng thật). Hook phải trả về `null` NGAY trong thân test: flutter_test kiểm `debugAssertAllPaintingVarsUnset` ở cuối test, TRƯỚC cả `addTearDown` → bọc trong một hàm riêng gọi `testWidgets` + `try/finally`, không đặt một lần ở `setUpAll`.
5. **Code gọi API đọc `navigatorKey.currentContext!`** (service dùng `Provider`/context) → `pumpWidget` một `MaterialApp` có `navigatorKey` TRƯỚC khi đăng nhập/gọi API. Hai lần `pumpWidget` liên tiếp phải cùng kiểu `Provider` (`.value` hay `create:`), nếu không: `Bad state: Rebuilt _InheritedProviderScope using a different constructor`.
6. **Plugin native trong luồng đăng nhập (SDK chat, FCM…) không chạy trong `flutter test`** (có thể treo vì Completer không bao giờ xong) → đăng nhập bằng chính service/API thật, chỉ bỏ phần plugin.
7. **Đừng chạy trên API thật test khẳng định "KHÔNG được gửi request" khi app còn sai** (case phủ định đang đỏ): lúc chạy nó GHI dữ liệu thật. Case phủ định cần chặn được request (chưa có fix thì giữ ở tầng chặn request, hoặc không chạy trên API thật). Test ghi dữ liệu: tài khoản test riêng, đọc lại từ API để kiểm, dọn ở `tearDown`.
8. **Dữ liệu thật thiếu** (client chưa có activity, workout rỗng…) → FAIL với "THIẾU DỮ LIỆU: …" (hoặc BLOCKED ở Patrol), không `skip` im lặng.
9. **Chứng minh đường đi bằng giá trị khác dữ liệu thật:** truyền vào một chuỗi khác với chuỗi API trả (vd. tên truyền qua route khác tên trong profile). Nếu hai giá trị trùng nhau thì "thử phá" (bỏ truyền tham số) vẫn xanh – đã gặp thật.

## Đồng hồ – điều khiển thời gian (ĐƯỢC dùng, chủ dự án quyết 2026-11-13)
Dùng khi hành vi phụ thuộc thời gian (debounce, timeout, retry/backoff, hết hạn token, đếm ngược, `Timer`): chạy lớp THẬT của app nhưng tua đồng hồ thay vì chờ thật. Thứ tự chọn công cụ: **`fakeAsync` / `package:clock` / `tester.pump(Duration)` của framework trước**; app đã có abstraction giờ (`Clock`/`DateTimeProvider`) thì thay bản trả giờ cố định ở ranh giới; **không tự viết lớp clock giả** khi công cụ có sẵn đã đủ.
- **Cài:** `fakeAsync` nằm ở `package:fake_async` – `flutter_test` KHÔNG tự xuất nó → `dev_dependencies: fake_async` (✔ đã thử: thiếu thì `Method not found: 'fakeAsync'`). `clock` cho code app đọc giờ (`dependencies: clock`).
- **Đọc giờ bằng `clock.now()`** (hoặc abstraction giờ của app), không `DateTime.now()` trực tiếp: `fakeAsync` tua `Timer`/`Future.delayed`/microtask và `clock.now()`, còn `DateTime.now()` vẫn chạy giờ thật (✔ đã thử: `elapse(1 giờ)` → `clock.now()` +1 giờ, `DateTime.now()` +~1 ms).
- **Đừng bọc I/O thật trong `fakeAsync`:** HTTP/DB/file không hoàn tất trong vùng giờ giả (✔ đã thử: request tới `HttpServer` cục bộ khởi động trong `fakeAsync` không có kết quả). Tách phần thuần thời gian (debounce, hạn, backoff) ra test riêng; chỗ chạm mạng thì chờ thật (`waitUntil`/`pumpUntil`).
- Trong `testWidgets` đồng hồ đã là giả sẵn: tua bằng `tester.pump(Duration)`; không cần `fakeAsync`.
```dart
import 'dart:async';
import 'package:clock/clock.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';

group('Debouncer', () {
  test('gõ liên tiếp chỉ chạy 1 lần, sau 300 ms yên lặng', () {
    fakeAsync((async) {
      final calls = <String>[];
      final debouncer = Debouncer(const Duration(milliseconds: 300));   // lớp THẬT của app
      debouncer.run(() => calls.add('a'));
      async.elapse(const Duration(milliseconds: 200));
      debouncer.run(() => calls.add('b'));                              // gõ tiếp: đếm lại từ đầu
      async.elapse(const Duration(milliseconds: 299));
      expect(calls, isEmpty);
      async.elapse(const Duration(milliseconds: 1));
      expect(calls, ['b']);
      debouncer.dispose();
    });
  });
});

group('SyncService', () {
  test('nguồn không trả lời trong 10 s thì báo timedOut', () {
    fakeAsync((async) {
      SyncStatus? status;
      SyncService().sync(() => Completer<void>().future).then((s) => status = s);   // nguồn "treo": không bao giờ xong
      async.elapse(const Duration(seconds: 9));
      expect(status, isNull);
      async.elapse(const Duration(seconds: 1));
      expect(status, SyncStatus.timedOut);
    });
  });
});

group('retryWithBackoff', () {
  test('thử 3 lần, chờ 1 s rồi 2 s giữa các lần, hết lượt thì ném lỗi', () {
    fakeAsync((async) {
      var attempts = 0;
      Object? error;
      retryWithBackoff<void>(() async {
        attempts++;
        throw StateError('lỗi mạng');                                   // nguồn dữ liệu luôn lỗi (ranh giới I/O)
      }, maxAttempts: 3, baseDelay: const Duration(seconds: 1)).catchError((Object e) => error = e);
      async.flushMicrotasks();
      expect(attempts, 1);
      async.elapse(const Duration(seconds: 1));
      expect(attempts, 2);
      async.elapse(const Duration(seconds: 2));
      expect(attempts, 3);
      expect(error, isA<StateError>());
    });
  });
});

group('AuthToken', () {
  test('hết hạn đúng sau 1 giờ (clock chạy theo fakeAsync)', () {
    fakeAsync((async) {
      final token = AuthToken.issued(ttl: const Duration(hours: 1));    // lớp THẬT, đọc giờ bằng clock.now()
      async.elapse(const Duration(minutes: 59));
      expect(token.isExpired, isFalse);
      async.elapse(const Duration(minutes: 1));
      expect(token.isExpired, isTrue);
    });
  });

  test('giờ cố định ở một mốc bằng withClock', () {
    withClock(Clock.fixed(DateTime.utc(2026, 1, 1, 9)), () {
      expect(AuthToken(expiresAt: DateTime.utc(2026, 1, 1, 8)).isExpired, isTrue);
      expect(AuthToken(expiresAt: DateTime.utc(2026, 1, 1, 10)).isExpired, isFalse);
    });
  });
});

group('SearchBox', () {
  testWidgets('gõ rồi chờ 300 ms mới gọi tìm kiếm', (tester) async {
    final queries = <String>[];
    await pumpApp(tester, Scaffold(body: SearchBox(onSearch: queries.add)));   // widget THẬT
    await tester.enterText(find.byType(TextField), 'abc');
    await tester.pump(const Duration(milliseconds: 299));
    expect(queries, isEmpty);
    await tester.pump(const Duration(milliseconds: 1));
    expect(queries, ['abc']);
  });
});
```
App đã có abstraction giờ riêng (`Clock`/`DateTimeProvider`, mẫu ở skill `flutter-di`) thì thay bản giờ cố định ở ranh giới – lớp thật (`Session`) giữ nguyên:
```dart
class FixedClock implements Clock {                                      // Clock = abstraction giờ CỦA APP (lib/core/clock.dart)
  FixedClock(this._now);
  DateTime _now;
  @override
  DateTime now() => _now;
  void advance(Duration d) => _now = _now.add(d);
}

group('Session', () {
  test('hết hạn khi đủ ttl (giờ cố định inject ở ranh giới)', () {
    final clock = FixedClock(DateTime.utc(2026, 1, 1, 9));
    final session = Session(clock, ttl: const Duration(minutes: 30));   // lớp THẬT, chỉ nhận nguồn giờ khác
    clock.advance(const Duration(minutes: 29));
    expect(session.expired, isFalse);
    clock.advance(const Duration(minutes: 1));
    expect(session.expired, isTrue);
  });
});
```
`dev test lint` (TS009) KHÔNG báo lớp giờ ở ranh giới: tên kết thúc bằng `Clock`/`DateTimeProvider`/`TimeProvider`/`NowProvider` và không dựa `extends Mock`/`extends Fake` (mocktail vẫn bị báo, kể cả mang tên `MockClock`). Có công cụ framework (`fakeAsync`, `package:clock`) đủ dùng thì dùng chúng, đừng tự viết thêm lớp clock giả. `Future.delayed` nằm TRONG thân `fakeAsync(...)` không bị TS002; ngoài `fakeAsync` vẫn bị.
Lớp trong mẫu (`Debouncer`, `SyncService`, `retryWithBackoff`, `AuthToken`, `SearchBox`, `Session`) là ví dụ cho code `lib/` của app (thay bằng lớp thật của dự án). Mẫu ✔ chạy thật trên Flutter 3.47.8 (7 test xanh trong app tạm; đổi `Debouncer` 300 → 200 ms thì đỏ). Test chạm API dev vẫn ◻ như các mục khác.

## API dev thật, cấu hình, dọn dữ liệu
- Cấu hình ở `config/test.env.json` (**gitignore, không commit**; commit bản `config/test.env.example.json`): base URL + tài khoản test. Chạy: `TEST_DART_DEFINE_FILE=config/test.env.json dev test run` (mặc định dùng file đó nếu có) = `flutter test --dart-define-from-file=...`. Không hardcode URL/token trong test.
- Test cần mạng gắn `@Tags(['network'])` (`dart_test.yaml` khai báo tag) → lọc bằng `--tags network` / `-x network`. CI chưa chạy test mạng khi chưa có secret môi trường dev.
- Test ghi (POST/PUT/DELETE) chỉ dùng tài khoản/dữ liệu test riêng, **dọn ở `tearDown`** (xoá bản ghi vừa tạo bằng chính repository thật; tên dữ liệu có hậu tố ngẫu nhiên để không đụng test khác).

## Dọn dữ liệu test (`test/helpers/test_data_tracker.dart`)
```dart
group('ItemRepository (API dev)', () {
  late TestDataTracker data;
  setUp(() => data = useTestDataTracker());              // tự gắn addTearDown(cleanUp) – không thể quên
  test('tạo item', () async {
    final id = await repo.create(testName('item'));      // "test-<runId>-item" (giờ thật trong tên)
    data.track('item $id', () => repo.delete(id));       // đăng ký NGAY sau khi tạo, trước mọi assert
  });
});
```
- `cleanUp()` xoá theo thứ tự ngược (tạo sau xoá trước), lỗi một cái vẫn xoá tiếp, cuối cùng ném `TestDataCleanupException` liệt kê cái còn sót (test ĐỎ, không nuốt lỗi); gọi lại không xoá lần hai; `pending` = số chưa dọn.
- Mọi dữ liệu tạo lên API dev phải đặt tên bằng `testName(...)`; `isTestName(s)` lọc được để dọn tay/script.
- `sweepLeftovers(list:, delete:, olderThan:)` dọn sót của lần chạy bị kill (chỉ tên khớp `isTestName` và cũ hơn `olderThan`, mặc định 6 giờ). KHÔNG tự chạy – gọi có chủ đích.
- Mẫu test của helper: `test/helpers/test_data_tracker_test.dart.example` (DELETE tới `TestApiServer` thật) ✔ chạy trên Flutter 3.47.8; chạy với API dev thật ◻.

## Dấu hiệu vi phạm (quét tự động)
- `dev test lint`: luật **TS009** "fake/mock/stub lớp lib/" (cảnh báo/lỗi theo cấu hình). Bỏ qua có lý do: `// real-stack: ignore <lý do ≥ 8 ký tự>` ngay dòng đó.
- grep: `extends Mock`, `Fake`, `MockCubit`, `MockBloc`, `whenListen`, `when(() =>`, `@GenerateMocks`/`@GenerateNiceMocks`, `when(repo.x())`, `verify(`, `overrideWith`. (`fakeAsync`/`withClock` không còn là dấu hiệu vi phạm.)
- **TS009 là regex theo từng dòng, không bắt hết** (kiểm 2026-11-17 trên scratch): `class _Stub extends <lớp lib/>` (chỉ bắt `implements`), `overrideWithBuild(`/`overrideWith2(`, `.overrideWith…` rơi xuống dòng khác hoặc bọc `p(Foo(1)).overrideWith`; và `// real-stack: ignore <lý do>` đặt trên `overrideWith` của provider logic vẫn được chấp nhận dù quy tắc nói KHÔNG được ignore (chỉ cấu hình ranh giới I/O mới được). Reviewer kiểm tay bằng grep trên (mục 0 của `flutter-test-review`).
- `mocktail`/`mockito` chỉ cho đối tượng của package ngoài ở ranh giới I/O khi không có cách chạy thật; ghi lý do ngay tại chỗ dùng; không bao giờ cho lớp trong `lib/`.
- Dự án đã có nhiều test cũ dùng Mock/Fake: kiểm kê bằng `dev test audit` rồi chuyển dần theo `rule-migrate-real-stack.md`.

## Kiểm tra xong
- [ ] Không còn lớp Fake/Mock/stub/state giả thay lớp `lib/`; `dev test lint` không báo TS009. · [ ] Trạng thái loading/empty/error tạo bằng nguồn dữ liệu.
- [ ] Thời gian: chờ theo điều kiện hoặc tua bằng `fakeAsync`/`clock`/`pump(Duration)` (không `Future.delayed` cố định; không bọc HTTP thật trong `fakeAsync`); storage thật (tạm, đã dọn); test ghi API dev có dọn `tearDown` và tag `network`.
