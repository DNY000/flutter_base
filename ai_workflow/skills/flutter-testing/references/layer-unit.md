# Unit test (tầng 1) – cách viết, bẫy, checklist

Quy định tầng và cây quyết định: `../SKILL.md`. **Quy tắc chạy code thật, chỉ giả dữ liệu: `rule-real-stack.md`.** Thư mục/tên/tag: `rule-organization.md`. Mẫu theo thư viện state: `state-bloc.md` / `state-riverpod.md` / `state-provider.md`. `blocTest`: `tool-bloc-test.md`. Dữ liệu xấu: `rule-hostile-data.md`.
Nếu phải `import 'package:flutter/material.dart'` hoặc `pumpWidget` thì đó là **widget test** (`layer-widget.md`).

## Kiểm gì / không kiểm gì
- **Kiểm:** state đi qua đúng các trạng thái (loading → data/error), repository (map JSON ↔ model, lỗi, retry chỉ với request idempotent, cache), use case, model, validator, util.
- **Không:** render widget, điều hướng, plugin/native thật (cần native thật → tầng cao hơn), chi tiết cài đặt (tên hàm private, thứ tự gọi nội bộ).

## Cách viết
1. **Code THẬT, dữ liệu thử:** dựng Cubit/Notifier/repository thật nối như trong app; chỉ ranh giới I/O nhận nguồn dữ liệu thử (`test/helpers/test_api_server.dart` – `TestApiServer.start()`, `baseUrl`, `respond(method, path, {status, json, delay})`, `close()`; base URL cấp cho repository bằng `resolveApiBaseUrl()` để cùng test chạy được với API dev thật qua `API_BASE_URL`, gắn `@Tags(['network'])`). Dữ liệu mẫu bằng builder `a<Entity>({...})` ở `test/builders/`. **Cấm** `Fake<X>`/`Mock<X>`/`when(() =>` cho lớp `lib/`. `setUp`/`setUpAll` **đặt trong `group`**; đối tượng dùng chung tạo **theo từng test**, không `static`.
2. **State theo thư viện:** Bloc/Cubit → `blocTest` trên Cubit thật; Riverpod → `ProviderContainer.test` (**chỉ Riverpod 3.x**; 2.x: `ProviderContainer(...)` + `addTearDown(container.dispose)`; chỉ override cấu hình I/O như `baseUrl`, dòng đó kèm `// real-stack: ignore <lý do>` – `rule-real-stack.md`); Provider → `addListener` đếm notify. Ví dụ chạy được: `dev test init --state <bloc|riverpod|provider>` → `test/_examples/<lib>/*.dart.example` (đổi đuôi `.dart` để thử, xong xoá).
3. **Plugin ném `MissingPluginException`** (nguồn: Flutter – Plugins in tests, nơi mock channel được xếp là cách CUỐI, "chủ yếu cho test nội bộ của plugin" – team dùng vì cấm Fake lớp `lib/`): code app gọi plugin vẫn chạy thật; trong `test()` thường (không phải `testWidgets`) gọi `TestWidgetsFlutterBinding.ensureInitialized();` ở đầu `main()` – thiếu thì ném "Binding has not yet been initialized" ✔; rồi đặt handler của channel để TRẢ DỮ LIỆU mẫu: `TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, …)` (nếu dự án có skill `flutter-platform-channel`: xem ở đó). Plugin federated: gán `…Platform.instance` bằng bản trả dữ liệu mẫu chỉ khi không có cách chạy thật, ghi lý do tại chỗ. Cần native thật → `integration_test`/Patrol/Maestro.
   Prefs: `SharedPreferences.setMockInitialValues({})` chỉ cho API cũ (`SharedPreferences.getInstance`, pub.dev báo sẽ deprecate); code dùng `SharedPreferencesAsync`/`WithCache` → `SharedPreferencesAsyncPlatform.instance = InMemorySharedPreferencesAsync.empty();` (thêm `dev:shared_preferences_platform_interface`; import `…/in_memory_shared_preferences_async.dart` + `…/shared_preferences_async_platform_interface.dart`; ✔ `setString`/`getString` chạy với platform_interface 2.4.1). drift/sqflite DB in-memory; Hive: thư mục tạm, đóng + xoá ở `tearDown`.
4. **Thời gian:** được điều khiển – debounce, timeout, retry/backoff, hết hạn token, đếm ngược, `Timer` → `fakeAsync` + `async.elapse(...)` (thêm `fake_async` vào `dev_dependencies`), code đọc giờ bằng `clock.now()` (`package:clock`; `withClock` để cố định một mốc) hoặc abstraction giờ của app (thay bản giờ cố định ở ranh giới); ví dụ chạy được: `rule-real-stack.md` mục "Đồng hồ – điều khiển thời gian". Ưu tiên công cụ của framework, không tự viết lớp clock giả. Lưu ý: không bọc HTTP/DB thật trong `fakeAsync` (không hoàn tất) – chạm I/O thật thì chờ điều kiện (poll + timeout) hoặc `wait:` của `blocTest`; không `Future.delayed` cố định đoán số. Không cần tua giờ thì assert theo quan hệ (sau/trước), không so giờ cố định. Ngày dữ liệu mẫu dùng `DateTime.utc(...)`, không phụ thuộc múi giờ máy.
5. Assert cụ thể (`hasLength(3)`, giá trị chính xác); giá trị mong đợi từ AC hoặc tính tay, không tính lại theo cách code tính. Mọi state/container tạo trong test phải đóng: `addTearDown(container.dispose)`, `cubit.close()`. Chạy được ở thứ tự ngẫu nhiên.
6. **Bug fix:** viết test tái hiện **trước** khi sửa (đỏ), sửa, xanh; gate chặn bản sửa không đụng `test/`.

## Mẫu tối thiểu
```dart
group('LoginCubit', () {
  late TestApiServer server;
  setUp(() async => server = await TestApiServer.start());   // theo từng test, trong group
  tearDown(() => server.close());

  blocTest<LoginCubit, LoginState>(
    'khi API trả 401 thì phát loading rồi failure.unauthorized',
    setUp: () => server.respond('POST', '/login', status: 401, json: {'errorKey': 'invalid'}),
    build: () => LoginCubit(AuthRepository(baseUrl: resolveApiBaseUrl())),   // THẬT; = server.baseUrl, có API_BASE_URL thì trỏ API dev
    act: (c) => c.submit('a@b.c', 'sai'),
    expect: () => [const LoginState.loading(), const LoginState.failure(Failure.unauthorized)],
  );
});
```

## Lệnh
`dev test run test/path/x_test.dart` (nhanh) · `dev test run --mode mr` (coverage + thứ tự ngẫu nhiên) · `flutter test --test-randomize-ordering-seed=<N>` tái hiện lỗi thứ tự.

## Kiểm tra xong
- [ ] Không import Flutter UI; không Fake/Mock/stub lớp `lib/` (`dev test lint` sạch TS009); không `sleep` cố định; thời gian tua bằng `fakeAsync`/`clock` hoặc assert theo quan hệ. · [ ] Tên là câu hành vi; có ít nhất một case lỗi và một case biên.
- [ ] Đã thử làm test đỏ (sửa code/kỳ vọng) để chắc nó bắt được lỗi. · [ ] Xanh khi chạy ngẫu nhiên thứ tự; mọi container/cubit đã đóng.
- [ ] `dev test run --mode mr` xanh, diff coverage ≥ `MIN_COVERAGE`; không `skip` thiếu lý do.
