import 'package:flutter_test/flutter_test.dart';

/// Chờ điều kiện bằng poll (giờ THẬT, có timeout) – thay cho `Future.delayed` cố định. Dùng trong `test()`/`blocTest`/`setUp`.
Future<void> waitUntil(
  bool Function() condition, {
  Duration timeout = const Duration(seconds: 5),
  Duration interval = const Duration(milliseconds: 10),
  String? reason,
}) async {
  final end = DateTime.now().add(timeout);
  while (!condition()) {
    if (DateTime.now().isAfter(end)) {
      throw TestFailure('Quá ${timeout.inMilliseconds}ms mà điều kiện chưa đạt${reason == null ? '' : ': $reason'}');
    }
    // test-lint: ignore TS002 nhịp poll ngắn bên trong vòng chờ điều kiện có timeout, không phải chờ cố định
    await Future<void>.delayed(interval);
  }
}

/// Bản cho `testWidgets`: I/O thật (HTTP) chỉ chạy trong `tester.runAsync`; mỗi vòng cho I/O chạy rồi `pump` một khung để UI cập nhật.
/// Ví dụ: `await pumpUntil(tester, () => find.text('a').evaluate().isNotEmpty);`
Future<void> pumpUntil(
  WidgetTester tester,
  bool Function() condition, {
  Duration timeout = const Duration(seconds: 5),
  String? reason,
}) async {
  final end = DateTime.now().add(timeout);
  while (!condition()) {
    if (DateTime.now().isAfter(end)) {
      throw TestFailure('Quá ${timeout.inMilliseconds}ms mà UI chưa đạt điều kiện${reason == null ? '' : ': $reason'}');
    }
    // test-lint: ignore TS002 nhịp poll ngắn bên trong vòng chờ điều kiện có timeout
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 10)));
    await tester.pump();
  }
}
