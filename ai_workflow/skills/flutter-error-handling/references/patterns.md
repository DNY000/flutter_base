# Mẫu error handling ✔ (analyze + test trên Flutter 3.47.8)

## AppException + Result (Dart 3 sealed)
```dart
sealed class AppException implements Exception {
  const AppException(this.message);
  final String message;
}
final class NetworkException extends AppException { const NetworkException() : super('network'); }
final class UnauthorizedException extends AppException { const UnauthorizedException() : super('unauthorized'); }
final class ValidationException extends AppException {
  const ValidationException(this.fields) : super('validation');
  final Map<String, String> fields;            // tên field → lỗi, đưa về đúng ô nhập (skill flutter-forms)
}
final class UnknownException extends AppException { const UnknownException(this.cause) : super('unknown'); final Object cause; }

sealed class Result<T> {
  const Result();
  R when<R>({required R Function(T) ok, required R Function(AppException) err}) =>
      switch (this) { Ok(:final value) => ok(value), Err(:final error) => err(error) };
}
final class Ok<T> extends Result<T> { const Ok(this.value); final T value; }
final class Err<T> extends Result<T> { const Err(this.error); final AppException error; }

/// Bọc lỗi dự kiến thành Result; KHÔNG bắt Error (lỗi lập trình) → nổi lên handler toàn cục.
Future<Result<T>> guard<T>(Future<T> Function() body) async {
  try {
    return Ok(await body());
  } on AppException catch (e) {
    return Err(e);
  } on Exception catch (e) {
    return Err(UnknownException(e));
  }
}
```

## Dịch lỗi thô ở tầng data (ví dụ)
```dart
AppException toAppException(Object e) => switch (e) {
      AppException() => e,
      SocketException() || TimeoutException() => const NetworkException(),
      // DioException/FirebaseException/PlatformException: map theo .type/.code ở đây, chỉ ở đây
      _ => UnknownException(e),
    };
```

## Bootstrap bắt lỗi toàn cục
```dart
typedef ErrorReporter = void Function(Object error, StackTrace? stack, {bool fatal});

Future<void> bootstrap(Widget Function() app, ErrorReporter report) async {
  await runZonedGuarded(() async {
    WidgetsFlutterBinding.ensureInitialized();           // CÙNG zone với runApp
    FlutterError.onError = (d) {
      FlutterError.presentError(d);                      // vẫn in ra console khi debug
      report(d.exception, d.stack, fatal: false);
    };
    PlatformDispatcher.instance.onError = (e, s) {       // lỗi async ngoài framework
      report(e, s, fatal: true);
      return true;
    };
    runApp(app());
  }, (e, s) => report(e, s, fatal: true));
}
```
Crashlytics: `FirebaseCrashlytics.instance.recordFlutterFatalError` / `recordError(e, s, fatal: true)` làm nội dung `report` (skill `flutter-crash-analytics` nếu dự án có).

## Widget lỗi thân thiện (release)
```dart
ErrorWidget.builder = (details) => kReleaseMode ? const _FriendlyError() : ErrorWidget(details);
```

## Test
```dart
test('guard dịch lỗi dự kiến, giữ Error', () async {
  final r = await guard<int>(() async => throw const UnauthorizedException());
  expect(r.when(ok: (_) => 'ok', err: (e) => e.message), 'unauthorized');
  expect(() => guard<int>(() async => throw StateError('bug')), throwsStateError);   // không bị nuốt
});
```
