# bloc_test – `blocTest` trên Bloc/Cubit THẬT

`blocTest` là khung chạy, không phải bản giả: `build` dựng Cubit/Bloc THẬT với repository THẬT; tình huống lấy từ nguồn dữ liệu (`TestApiServer`, `rule-real-stack.md`). Mẫu đầy đủ: `state-bloc.md`.

```dart
group(LoginCubit, () {                                     // setUp/tearDown đặt TRONG group (TS001)
  late TestApiServer server;
  setUp(() async => server = await TestApiServer.start());
  tearDown(() => server.close());

  blocTest<LoginCubit, LoginState>(                        // package bloc_test
    'khi API trả 401 thì phát loading rồi failure',
    setUp: () => server.respond('POST', '/login', status: 401, json: {'errorKey': 'invalid'}),
    build: () => LoginCubit(AuthRepository(baseUrl: resolveApiBaseUrl())),   // = server.baseUrl; có API_BASE_URL thì trỏ API dev
    act: (c) => c.submit('a@b.c', 'sai'),
    expect: () => [const LoginState.loading(), const LoginState.failure(Failure.unauthorized)],
  );
});
```
- Tham số: `setUp` (chuẩn bị nguồn dữ liệu), `build`, `seed`, `act` (PHẢI trả Future/`async`; Bloc có I/O thật thì chờ state cuối trong `act`: `await b.stream.firstWhere(...)`, xem `state-bloc.md`), `wait` (chỉ cho debounce/throttle; chờ thật – cubit chỉ có debounce, không I/O thì tua nhanh bằng `fakeAsync` trong `test()`, xem `rule-real-stack.md`; KHÔNG đoán số ms để chờ HTTP), `skip`, `expect`, `verify` (kiểm trên đối tượng THẬT, vd. `c.state`), `errors`, `tearDown` (KHÔNG chạy khi `expect` đỏ – dọn bằng `addTearDown`).
- State phải có `==` (Equatable/freezed) thì `expect: () => [...]` mới so sánh đúng. Không bơm state: không `emit` từ test, không `seed` (đó là `emit` từ test) – muốn "từ state X làm Y" thì đi tới X bằng đường thật trong `act` rồi `skip` các state đầu (`state-bloc.md`).
- **Cấm** cho lớp trong `lib/`: `MockCubit`, `MockBloc`, `whenListen`, `Mock`/`Fake` repository, `when(() => repo.x())`.
- `mocktail`: chỉ ở ranh giới I/O với đối tượng của package ngoài khi không có cách chạy thật (ghi lý do tại chỗ); khi dùng: `registerFallbackValue` cho kiểu tự định nghĩa với `any()`, mock private theo file, stub async bằng `thenAnswer((_) async => …)`, không trộn `mockito` và `mocktail`.

## Kiểm tra xong
- [ ] `build` dùng repository thật nhận `baseUrl` của máy chủ thử/API dev. · [ ] Không `Mock*`/`whenListen`/`when(() =>` cho lớp app. · [ ] Có `wait` khi có debounce; Bloc + I/O thật chờ state cuối trong `act` (không `wait:` đoán ms).
