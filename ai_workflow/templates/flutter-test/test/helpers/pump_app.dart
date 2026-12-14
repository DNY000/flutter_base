import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Tên chuẩn DUY NHẤT của kit cho helper dựng widget trong test (không tạo helper thứ hai – agent widget-tester tìm đúng tên này).
///
/// [wrap] gắn scope của thư viện state NGOÀI MaterialApp:
/// Bọc đúng provider/bloc/router THẬT của app (cùng đồ thị phụ thuộc như bản chạy thật; chỉ base URL/thư mục tạm khác):
///   Riverpod: `wrap: (app) => ProviderScope(retry: (_, _) => null, overrides: [baseUrlProvider.overrideWithValue(resolveApiBaseUrl())], child: app)`
///             (chỉ override CẤU HÌNH ranh giới I/O như base URL – không override provider logic của app.
///             Riverpod 3.x: LUÔN `retry: (_, _) => null` – mặc định provider lỗi `Exception` bị thử lại tới 10 lần nên test nhánh lỗi treo; 2.x: bỏ `retry`)
///   Bloc:     `wrap: (app) => BlocProvider<FooCubit>(create: (_) => FooCubit(FooRepository(baseUrl: resolveApiBaseUrl())), child: app)`
///   Provider: `wrap: (app) => MultiProvider(providers: [...], child: app)`  (không dùng khi list rỗng)
/// Dữ liệu loading/empty/error/data do nguồn dữ liệu quyết định (API dev hoặc `TestApiServer` – test/helpers/test_api_server.dart).
/// HTTP thật trong testWidgets: `setUpAll(allowRealHttp)` + chờ bằng `pumpUntil` (test/helpers/wait_until.dart).
/// [localizationsDelegates]/[supportedLocales]: truyền delegate l10n của dự án để test đọc chữ thật thay vì hardcode.
/// [size]: màn hình nhỏ để bắt overflow, vd. `const Size(320, 640)` (tự reset sau test).
Future<void> pumpApp(
  WidgetTester tester,
  Widget child, {
  Widget Function(Widget app)? wrap,
  ThemeData? theme,
  Locale? locale,
  Iterable<LocalizationsDelegate<dynamic>>? localizationsDelegates,
  Iterable<Locale> supportedLocales = const <Locale>[Locale('en')],
  Size? size,
}) async {
  if (size != null) {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }
  final app = MaterialApp(
    theme: theme,
    locale: locale,
    localizationsDelegates: localizationsDelegates,
    supportedLocales: supportedLocales,
    home: child,
  );
  await tester.pumpWidget(wrap == null ? app : wrap(app));
  await tester.pump(); // một khung đầu; animation vô hạn thì KHÔNG dùng pumpAndSettle
}
