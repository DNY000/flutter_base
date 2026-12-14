# Mẫu DI ✔ (build_runner + analyze + test trên Flutter 3.47.8)

## get_it + injectable
```dart
// lib/di/di.dart
import 'package:get_it/get_it.dart';
import 'package:injectable/injectable.dart';
import 'di.config.dart';                       // do build_runner sinh (skill flutter-codegen)

final getIt = GetIt.instance;

@InjectableInit()
void configureDependencies({String? environment}) => getIt.init(environment: environment);

abstract class Clock { DateTime now(); }

@LazySingleton(as: Clock)                      // đăng ký theo interface
class SystemClock implements Clock { @override DateTime now() => DateTime.now(); }

@injectable                                    // factory: mỗi lần resolve một instance mới
class Greeter { Greeter(this.clock); final Clock clock; }
```
`main()`: `configureDependencies(environment: Environment.prod); runApp(...)`. Sinh mã: `dart run build_runner build --delete-conflicting-outputs` (có fvm: thêm tiền tố fvm).

## Test composition root (bắt "Object not registered" sớm)
```dart
test('DI resolve được các kiểu gốc', () {
  configureDependencies();
  expect(getIt<Greeter>().clock.now(), isA<DateTime>());
  addTearDown(getIt.reset);
});
```

## Cấu hình ranh giới I/O trong test (get_it thủ công) ✔ (chạy thật get_it 9.3.0, Flutter 3.47.8, app tạm 2026-11-12)
Đồ thị THẬT như app; chỉ giá trị cấu hình I/O khác (`ApiConfig`, `AuthRepository`… là tên ví dụ – theo dự án). Cấm đăng ký `Fake`/`Mock` của lớp app (TS009; `flutter-testing` → `references/rule-real-stack.md`).
```dart
group(AuthRepository, () {
  late TestApiServer server;
  setUp(() async {
    await getIt.reset();                                    // reset trả Future – phải await
    server = await TestApiServer.start();                   // test/helpers/test_api_server.dart
    addTearDown(server.close);
    getIt.registerSingleton<ApiConfig>(ApiConfig(baseUrl: resolveApiBaseUrl()));         // cấu hình I/O
    getIt.registerLazySingleton<AuthRepository>(() => AuthRepository(getIt<ApiConfig>())); // THẬT
  });
  tearDown(getIt.reset);

  test('khi server trả token thì login trả token', () async {
    server.respond('POST', '/login', json: {'token': 't'});
    expect(await getIt<AuthRepository>().login('a', 'pw'), 't');
    expect(server.requests.single.path, '/login');          // request thật đã tới máy chủ thử
  });
});
```

## Scope theo phiên đăng nhập (get_it)
```dart
void onLogin(User u) {
  getIt.pushNewScope(scopeName: 'session', init: (g) {
    g.registerSingleton<SessionRepository>(SessionRepository(u.token), dispose: (r) => r.close());
  });
}
Future<void> onLogout() => getIt.popScopesTill('session', inclusive: true);   // huỷ mọi thứ của phiên; PHẢI await (dispose bất đồng bộ)
```
✔ đã chạy test: sau `await onLogout()` kiểu trong scope không còn đăng ký; không `await` thì test vẫn thấy còn (get_it 9.x).

## Riverpod tương đương
```dart
final clockProvider = Provider<Clock>((_) => SystemClock());
// test: chỉ override CẤU HÌNH I/O, provider logic giữ bản thật:
//   ProviderContainer(overrides: [apiBaseUrlProvider.overrideWithValue(resolveApiBaseUrl())])  // kèm `// real-stack: ignore <lý do>`
```
Provider phụ thuộc user: `ref.watch(authProvider)` để tự tạo lại khi logout.
