# Test Riverpod 2.x và 3.x (flutter_riverpod, code THẬT)

Nguồn: [Riverpod – Testing](https://riverpod.dev/docs/how_to/testing), [What's new in 3.0](https://riverpod.dev/docs/whats_new), Code With Andrea ([state mgmt](https://codewithandrea.com/articles/flutter-state-management-riverpod/), [unit test AsyncNotifier](https://codewithandrea.com/articles/unit-test-async-notifier-riverpod/)).
Quy tắc chung: `rule-real-stack.md` (notifier + repository THẬT; chỉ giả dữ liệu ở ranh giới I/O; không `overrideWith` provider logic của app). Đoạn dùng `TestApiServer` (mẫu `dev test init --state riverpod`) chạy lại trên dự án của bạn trước khi tin.
✔ = đã chạy: flutter_riverpod 3.5.0 (Flutter 3.47.8; bản 3.5 cần Dart ^3.12, 3.0 cần ^3.8) và 2.6.1 · 📖 = từ tài liệu/đọc mã nguồn · ◻ = chưa kiểm chứng. Không cần package test riêng.
**Xem `flutter_riverpod` trong `pubspec.lock` trước** – mẫu bên dưới ghi rõ chỗ nào chỉ có ở 3.x. Ví dụ `dev test init --state riverpod` viết cho **3.x** (có `retry:` – bắt buộc ở 3.x, xem mục Lưu ý). Dự án 2.x: xoá các dòng `retry: …` và đổi `(_, _)` thành `(_, __)` (✔ chạy lại trên 2.6.1 sau khi sửa).

| Việc | 3.x | 2.x (2.6.1) |
|---|---|---|
| Container trong unit test | `ProviderContainer.test()` (tự dispose) | `ProviderContainer(...)` + `addTearDown(container.dispose)` – chạy cả 3.x |
| Container trong widget test | `tester.container()` | `ProviderScope.containerOf(tester.element(find.byType(X)))` – chạy cả 3.x |
| Retry | tham số `retry:` – **luôn** `(_, _) => null` trong test | không có (không cần) |
| Kiểu `Override`, `ProviderException` | `package:flutter_riverpod/misc.dart` | `Override` export sẵn; không có `ProviderException` |
| Callback bỏ qua tham số | `(_, _)` cần Dart ≥ 3.7 | viết `(_, __)` để chạy mọi bản |
Vị trí: `test/<giống lib>/xxx_notifier_test.dart` (unit) · `xxx_screen_widget_test.dart` (widget). Dependency ngoài khai báo qua `Provider` để override.

## Unit – `ProviderContainer.test()` với repository THẬT ✔ (tự dispose cuối test; KHÔNG dùng chung container giữa các test 📖)
Chỉ cấu hình **ranh giới I/O** qua provider cấp `baseUrl` (hoặc cấu hình tương đương của app); provider repository/notifier giữ nguyên bản thật.
```dart
final server = await TestApiServer.start();  addTearDown(server.close);
server.respond('GET', '/items', json: ['a']);
final container = ProviderContainer.test(   // Riverpod 3.x; 2.x: ProviderContainer(overrides: …) + addTearDown(container.dispose), bỏ dòng retry
  // real-stack: ignore cấu hình ranh giới I/O: chỉ đổi base URL, không thay lớp logic (TS009 khớp theo tên provider)
  overrides: [apiBaseUrlProvider.overrideWithValue(resolveApiBaseUrl())],
  retry: (_, _) => null,   // 3.x: tắt tự thử lại – thiếu thì test nhánh lỗi (500/JSON hỏng) treo tới timeout, xem Lưu ý
);
await expectLater(container.read(itemsProvider.future), completion(['a']));   // async

final states = <AsyncValue<List<String>>>[];                                   // ghi chuyển trạng thái
container.listen(itemsProvider, (_, next) => states.add(next), fireImmediately: true);
states.clear();                                                                // bỏ trạng thái hiện tại (data 'a'); chỉ giữ chuyển trạng thái sau refresh
server.respond('GET', '/items', json: ['b']);
await container.read(itemsProvider.notifier).refresh();
expect(states.first, isA<AsyncLoading<List<String>>>());
expect(states.last.requireValue, ['b']);
```
Lỗi: `server.respond('GET', '/items', status: 500, json: {...})` rồi `await expectLater(container.read(itemsProvider.future), throwsA(anything))`; sau đó `container.listen(...).read().hasError` ✔. Loading: `delay:`. Rỗng: `json: []`.
Container tự tạo bằng `ProviderContainer(...)` (không `.test`) → `addTearDown(container.dispose)`.

## Widget – `ProviderScope` với đồ thị THẬT
Mẫu đầy đủ đã chạy ✔ (Riverpod 3.5.0, Flutter 3.47.8): `test/_examples/riverpod/items_screen_widget_test.dart` (`dev test init --state riverpod`). Bản rút gọn dưới đây cũng đã chạy ✔ nguyên văn (app tạm, 2026-11-12):
```dart
setUpAll(allowRealHttp);   // testWidgets CHẶN HttpClient mặc định (mọi request trả 400) – test/helpers/test_api_server.dart
// … trong group: server = await TestApiServer.start() ở setUp, server.close() ở tearDown
server.respond('GET', '/items', json: ['a']);
// HTTP thật phải chạy trong vùng thời gian thật: bọc bước dựng màn bằng runAsync (timer keep-alive của HttpClient không được rơi vào đồng hồ giả)
await tester.runAsync(() => pumpApp(tester, const ItemsScreen(),
  wrap: (app) => ProviderScope(
    retry: (_, _) => null,   // 3.x: tắt tự thử lại (2.x: bỏ dòng này)
    // real-stack: ignore cấu hình ranh giới I/O: chỉ đổi base URL, không thay lớp logic
    overrides: [apiBaseUrlProvider.overrideWithValue(resolveApiBaseUrl())],
    child: app)));
await pumpUntil(tester, () => find.text('a').evaluate().isNotEmpty);     // data – poll có timeout (test/helpers/wait_until.dart)
server.respond('GET', '/items', json: ['z']);
final container = ProviderScope.containerOf(tester.element(find.byType(ItemsScreen)));   // 3.x: tester.container()
await tester.runAsync(() => container.read(itemsProvider.notifier).refresh());           // gọi hàm THẬT của notifier, không gán state
await tester.pump();
expect(find.text('z'), findsOneWidget);
```
Mỗi `testWidgets` có `ProviderScope` mới → không cần setUp/tearDown cho state 📖. Chờ HTTP thật bằng `pumpUntil` (không `Future.delayed` đoán số ms); `await` một Future chạm mạng trong `testWidgets` phải bọc `tester.runAsync`, nếu không treo.

## Lưu ý
- **Unit và widget để file RIÊNG** ✔: file có `testWidgets` làm HttpClient trả 400 cho CẢ `test()` cùng file; Riverpod 3 lại tự thử lại lỗi nên test unit treo tới timeout 30 s thay vì đỏ ngay. Unit (`*_notifier_test.dart`) không có `testWidgets`.
- **autoDispose**: provider không ai nghe có thể bị huỷ giữa test → `container.listen` giữ sống rồi mới `read` 📖.
- **Không `new Notifier()`** (dùng `ref` → `LateInitializationError`); luôn đọc qua container 📖.
- **Không mock/override Notifier của app** (`overrideWith(() => mock)`, `overrideWithBuild`, `with Mock`): lớp `lib/` chạy thật; muốn state nào thì để repository nhận dữ liệu tương ứng từ máy chủ thử. `overrideWith` chỉ cho provider cấu hình ranh giới I/O (`baseUrl`, thư mục tạm) và dòng đó phải kèm `// real-stack: ignore <lý do>` (TS009 khớp theo tên provider – xem `rule-real-stack.md`).
- **Retry tự động – PHẢI tắt trong test** (3.x). Mặc định `ProviderContainer.defaultRetry` thử lại tối đa 10 lần (200 ms nhân đôi tới 6,4 s) CHỈ khi lỗi là `Exception` (`ClientException`, `FormatException`, `SocketException`…); `Error` (`StateError`) và `ProviderException` không bị thử lại 📖 (đọc mã riverpod 3.5.0). Repository thật ném `Exception` ⇒ ✔ đã chạy: bỏ `retry:` khỏi ví dụ thì 2 test lỗi (500, JSON hỏng) treo tới timeout (`Test timed out after 15 seconds` với `--timeout 15s`). **Luôn** đặt `retry: (_, _) => null` ở `ProviderContainer.test`/`ProviderScope` (kể cả trong `pumpApp(wrap:)`). Test chính logic retry ✔: `ProviderContainer.test(retry: (n, e) => n < 5 ? const Duration(milliseconds: 10) : null)`, provider lỗi 2 lần rồi thành công → `await c.read(p.future)` trả `ok`, repo gọi 3 lần (nhớ `container.listen` giữ sống).
- **`ProviderException`** ✔: đọc provider đồng bộ lỗi (`container.read(p)`) ném `ProviderException` (lỗi gốc ở `.exception`); `await container.read(p.future)` và `AsyncValue.error` vẫn trả lỗi gốc (`StateError`). Test: `throwsA(isA<ProviderException>())`; import `package:flutter_riverpod/misc.dart` (không có trong `flutter_riverpod.dart`).
- **Pause khi widget ẩn** (`TickerMode`) ✔: widget trong `TickerMode(enabled: false)` KHÔNG cập nhật khi provider đổi; bật lại (`enabled: true`) + `pump()` thì cập nhật. Test màn nằm sau tab/route ẩn phải đưa nó lên hiển thị trước khi assert.
- **Thông báo lọc bằng `==`** 📖: state phải có `==` đúng nếu test đếm số lần notify.
- Generic phải ghi kiểu (`AsyncData<void>(null)`). `ref.invalidate`/`refresh` khi đã có dữ liệu cho `AsyncData` với `isLoading == true` (KHÔNG phải `AsyncLoading`) → so bằng `state.isLoading` (✔ chạy 2026-11-17 trên cả 2.6.1 và 3.5.0: chuỗi state là `AsyncData(isLoading: true)` rồi `AsyncData(isLoading: false)`); `isA<AsyncLoading>()` chỉ đúng khi code tự gán `state = const AsyncLoading()` (như `refresh()` của ví dụ ✔).
- **Chờ provider dựng lại** (3.x) 📖: sau `ref.invalidate`/đổi dependency, `await container.pump()` đợi provider rebuild/dispose và listener nhận thông báo (có trong mã riverpod 3.5.0). Từ 3.5.0 `provider.future` hoàn tất bằng `ProviderDisposedException` (không còn `StateError`) khi provider bị huỷ trước khi có giá trị – test autoDispose bắt đúng kiểu này (`package:flutter_riverpod/misc.dart`).
- Truy cập notifier/ref đã dispose ném lỗi (`ref.mounted`) 📖. Provider legacy ở `package:flutter_riverpod/legacy.dart` 📖. Codegen (`@riverpod`) ✔: provider sinh ra (`counterProvider`, `greetingProvider`) dùng `overrideWith`, `overrideWithBuild`, `container.listen` y hệt; sinh code bằng dart của Flutter (`<flutter>/bin/cache/dart-sdk/bin/dart run build_runner build`), không dùng dart cài riêng nếu cũ.
- Dự án dùng CẢ Provider lẫn Riverpod: `Provider`/`FutureProvider` trùng tên → `import 'package:provider/provider.dart' as pv;` ✔ (lỗi `ambiguous_import`).
