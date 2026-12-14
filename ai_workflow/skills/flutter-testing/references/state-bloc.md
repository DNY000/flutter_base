# Test Bloc / Cubit (flutter_bloc + bloc_test, code THẬT)

Nguồn: [bloc_test](https://pub.dev/packages/bloc_test), [bloclibrary.dev/testing](https://bloclibrary.dev/testing/). Quy tắc chung: `rule-real-stack.md` (Cubit/Bloc + repository THẬT; chỉ giả dữ liệu ở ranh giới I/O). `blocTest` chi tiết: `tool-bloc-test.md`.
✔ = đã chạy · 📖 = từ tài liệu/đọc mã nguồn · ◻ = chưa chạy (cần API dev/emulator/máy thật). Các ghi chú ✔ về `blocTest`/vòng đời Cubit chạy trên Flutter 3.47.8 (flutter_bloc 9.1.1 + bloc 9.2.1 + bloc_test 10.0.0 + hydrated_bloc 11.0.0, và 8.1.6 + 9.1.7); mẫu máy chủ thử `TestApiServer` do `dev test init --state bloc` sinh – chạy lại trên dự án của bạn trước khi tin (◻ nếu chưa).

## Setup
**Bloc 8.x** ✔ (chạy 2026-11-17, Flutter 3.47.8): `pub add flutter_bloc:^8.1.6` rồi `pub add dev:bloc_test` → pub tự hạ xuống `bloc_test` 9.1.7 (flutter_bloc giữ 8.1.6); ngược lại, đã có `bloc_test` 10 rồi mới `pub add flutter_bloc:^8.1.6` → `version solving failed` (bloc_test ≥ 10 cần `bloc` ^9) → đặt `bloc_test: ^9.1.7` rồi thêm lại.
Package: `flutter_bloc`; dev: `bloc_test` (thêm package → hỏi người dùng trước). State kế thừa `Equatable` (hoặc tự cài `==`/`hashCode`); không được thì `expect:` dùng matcher (`isA<S>().having(...)`) 📖.
Vị trí: `test/<giống lib>/xxx_cubit_test.dart` · `xxx_bloc_test.dart` (unit) · `xxx_screen_widget_test.dart` (widget). Dùng `pumpApp(..., wrap:)` + `test/helpers/test_api_server.dart`.

## Unit – `blocTest` trên Cubit thật
```dart
group(ItemsCubit, () {
  late TestApiServer server;
  setUp(() async => server = await TestApiServer.start());
  tearDown(() => server.close());

  blocTest<ItemsCubit, ItemsState>(
    'khi API trả 2 phần tử thì phát loading rồi success',
    setUp: () => server.respond('GET', '/items', json: ['a', 'b']),
    build: () => ItemsCubit(ItemRepository(resolveApiBaseUrl())),   // repository THẬT
    act: (c) => c.load(),
    expect: () => const [ItemsState(status: ItemsStatus.loading),
                         ItemsState(status: ItemsStatus.success, items: ['a', 'b'])],
  );
  blocTest<ItemsCubit, ItemsState>('khi API trả 500 thì phát loading rồi failure',
    setUp: () => server.respond('GET', '/items', status: 500, json: {'errorKey': 'server'}),
    build: () => ItemsCubit(ItemRepository(resolveApiBaseUrl())),
    act: (c) => c.load(),
    expect: () => const [ItemsState(status: ItemsStatus.loading), ItemsState(status: ItemsStatus.failure)]);
});
```
**Cubit**: `act` phải TRẢ Future (`act: (c) => c.load()`) – viết `act: (c) { c.load(); }` thì `blocTest` đóng cubit ngay → `StateError: Cannot emit new states after calling close` ✔.
**Bloc + I/O thật** ✔: `bloc.add` trả `void` nên `blocTest` đóng bloc ngay sau `act` (kéo theo đóng repository/HTTP client → chỉ còn `[loading, failure]`). Phải chờ state cuối trong `act`, KHÔNG `wait:` đoán ms:
```dart
act: (b) async {
  b.add(ItemsRequested());
  await b.stream.firstWhere((s) => s.status == ItemsStatus.success || s.status == ItemsStatus.failure);
},
```
Rỗng: `json: []`. Tham số `blocTest`: xem `tool-bloc-test.md`.
Test luôn: state ban đầu (`ItemsCubit(repo).state`), từng nhánh (success / failure / empty / bấm 2 lần). "Load lại từ success" ✔: đi tới success bằng đường THẬT trong `act` (`await c.load(); api.respond('GET', '/items', json: ['n']); await c.load();`) rồi `skip: 2` bỏ hai state của lần đầu – KHÔNG `seed` state giả (`seed` là `emit` từ test, bị `rule-real-stack.md` cấm). Debounce (`stream_transform`) ✔: `act` thêm 3 event liên tiếp + `wait: Duration(milliseconds: 400)` (≥ debounce) – **không có `wait` thì `expect` rỗng** vì debounce chưa xong. Cubit/Bloc chỉ có debounce/timer (không chạm HTTP thật) thì tua nhanh bằng `fakeAsync` + `async.elapse(...)` trong `test()` thay vì chờ thật (`rule-real-stack.md`, mục "Đồng hồ – điều khiển thời gian"); có HTTP thật thì dùng `wait:` ≥ debounce (hoặc chờ state cuối như trên).
`bloc_concurrency` ✔ (0.3.0): `on<E>(handler, transformer: droppable())` – 3 event liên tiếp chỉ chạy 1 lần (`act` chờ `b.stream.first`, `verify` đếm số lần gọi); `restartable()`/`sequential()` test cùng cách. Lỗi cố ý (`addError`): `errors: () => [isA<StateError>()]` ✔. `emit.forEach(stream, onData:)`: test bằng nguồn dữ liệu phát nhiều giá trị rồi chờ state cuối 📖. **`blocTest(tearDown:)` KHÔNG chạy khi `expect` đỏ** 📖 (đọc mã bloc_test 10) → dọn tài nguyên bằng `addTearDown`/`tearDown` của `group`.

## Widget – Cubit thật + repository thật ✔
```dart
void main() {
  setUpAll(allowRealHttp);   // testWidgets CHẶN HttpClient mặc định (mọi request trả 400) – test/helpers/test_api_server.dart
  group(ItemsScreen, () {
    late TestApiServer server;
    setUp(() async => server = await TestApiServer.start());
    tearDown(() => server.close());

    testWidgets('hiện danh sách khi API trả dữ liệu', (tester) async {
      server.respond('GET', '/items', json: ['a']);
      final cubit = ItemsCubit(ItemRepository(resolveApiBaseUrl()));   // THẬT
      addTearDown(cubit.close);
      await pumpApp(tester, const ItemsScreen(),
          wrap: (app) => BlocProvider<ItemsCubit>.value(value: cubit, child: app));
      // bước KHỞI ĐỘNG request bọc runAsync: timer keep-alive 15 s của HttpClient phải là timer thật, không rơi vào đồng hồ giả
      await tester.runAsync(() => tester.tap(find.byType(ElevatedButton)));
      await tester.pump();                                    // thấy loading
      await pumpUntil(tester, () => find.text('a').evaluate().isNotEmpty, reason: 'danh sách chưa hiện');   // test/helpers/wait_until.dart
      expect(find.text('a'), findsOneWidget);
    });
  });
}
```
✔ đã chạy mẫu này trên app có scaffold (Flutter 3.47.8, flutter_bloc 9.1.1): xanh. Cách khác ✔: để `BlocProvider(create: (_) => ItemsCubit(ItemRepository(resolveApiBaseUrl())), …)` tạo cubit như `test/_examples/bloc/items_screen_widget_test.dart` – cubit đóng khi cây widget bị gỡ (kéo theo `repository.close()` huỷ timer keep-alive) nên `tester.tap` thường cũng đủ.
- **HTTP thật trong `testWidgets` cần BA thứ:** (1) `setUpAll(allowRealHttp)` – thiếu → mọi request trả 400, repository báo lỗi, test đỏ khó hiểu; (2) bước khởi động request (`tap`, `pumpApp`, `router.go` + `pump`) bọc `tester.runAsync` – thiếu (và cubit không do `BlocProvider(create:)` đóng) → `A Timer is still pending even after the widget tree was disposed` (✔ đã gặp); (3) chờ bằng `pumpUntil` (poll có timeout) – KHÔNG đoán số ms bằng `Future.delayed`.
- Loading: `respond(..., delay: Duration(milliseconds: 500))` rồi `pump()` → thấy indicator. Lỗi: `status: 500`. Rỗng: `json: []`.
- Side effect qua `BlocListener` (SnackBar/điều hướng): để nguồn dữ liệu trả lỗi rồi `await pumpUntil(tester, () => find.byType(SnackBar).evaluate().isNotEmpty)` (✔ mẫu `test/_examples/bloc/items_screen_widget_test.dart`) – `pump()` hai lần KHÔNG đủ khi HTTP thật, không `whenListen`.
- "Bấm nút thì gọi đúng hàm": kiểm HẬU QUẢ thật (state đổi, UI đổi, server nhận request – `server` ghi lại request nếu mẫu hỗ trợ), không `verify` trên đối tượng app.

## Lưu ý
- Cubit tạo sẵn → `BlocProvider.value`. `BlocProvider(create: (_) => cubit)` **đóng** cubit khi widget bị gỡ ✔ (lint TS006).
- Cubit tự tạo trong test → `addTearDown(cubit.close)`. Hàm async chạy sau `close` rồi `emit` ném `StateError: Cannot emit new states after calling close` ✔ → code kiểm `if (!isClosed) emit(...)`; test bằng `respond(..., delay:)`: gọi hàm, `await cubit.close()`, chờ hết delay, assert không ném.
- `HydratedCubit/HydratedBloc` ✔ (hydrated_bloc 11.0.0): storage THẬT trong thư mục tạm – `HydratedBloc.storage = await HydratedStorage.build(storageDirectory: HydratedStorageDirectory(tempDir.path))` (≤ 10 / bloc 8: truyền `Directory` 📖), không `Mock Storage`. Khôi phục: ghi state bằng chính cubit → `await cubit.close()` → `await HydratedBloc.storage.close()` (ÉP ghi đĩa: ghi chạy bất đồng bộ, tạo lại cubit ngay có thể đọc state cũ) → `build` lại storage cùng thư mục → tạo lại cubit → assert. `tearDown`: `await HydratedBloc.storage.close(); await tempDir.delete(recursive: true)`. Truyền thư mục thì không cần `TestWidgetsFlutterBinding.ensureInitialized()`.
- Tìm widget theo type / l10n / `bySemanticsIdentifier`; `Key` chỉ cho phần tử trong danh sách.
- `mocktail`/`registerFallbackValue`: chỉ ranh giới I/O (`tool-bloc-test.md`).
