# Test Provider (provider + ChangeNotifier, code THẬT)

Nguồn: [Flutter – Provider](https://docs.flutter.dev/data-and-backend/state-mgmt/simple), [pub.dev/provider](https://pub.dev/packages/provider), [Flutter case study – testing](https://docs.flutter.dev/app-architecture/case-study/testing). Quy tắc chung: `rule-real-stack.md` (ChangeNotifier + repository THẬT; chỉ giả dữ liệu ở ranh giới I/O).
✔ = đã chạy · 📖 = từ tài liệu · ◻ = chưa chạy. Ghi chú ✔ về provider 6.1.5 chạy trên Flutter 3.47.8; đoạn dùng `TestApiServer` (mẫu `dev test init --state provider`) chạy lại trên dự án của bạn trước khi tin. Không cần package test riêng (`ChangeNotifier` ở `foundation` → test thuần Dart).
Vị trí: `test/<giống lib>/xxx_notifier_test.dart` (unit) · `xxx_screen_widget_test.dart` (widget).

## Unit – ChangeNotifier thật ✔ (chạy thật provider 6.1.5, Flutter 3.47.8, app tạm 2026-11-12; file KHÔNG chứa `testWidgets` – nếu có, HttpClient của cả file trả 400)
```dart
group(ItemsNotifier, () {
  late TestApiServer server;
  late ItemsNotifier notifier;
  setUp(() async {
    server = await TestApiServer.start();
    notifier = ItemsNotifier(ItemRepository(resolveApiBaseUrl()));   // THẬT
    addTearDown(notifier.dispose);
    addTearDown(server.close);
  });

  test('load thành công: notify 2 lần (loading, success)', () async {
    server.respond('GET', '/items', json: ['a']);
    final seen = <LoadStatus>[];
    notifier.addListener(() => seen.add(notifier.status));
    await notifier.load();
    expect(seen, [LoadStatus.loading, LoadStatus.success]);
  });
});
```
Lỗi: `server.respond('GET', '/items', status: 500, json: {...})` → `status == failure`. Rỗng: `json: []`.

## Widget
Mẫu đầy đủ đã chạy ✔ (provider 6.1.5, Flutter 3.47.8): `test/_examples/provider/items_screen_widget_test.dart` (`dev test init --state provider`). Bản rút gọn dưới đây cũng đã chạy ✔ nguyên văn (app tạm, 2026-11-12):
```dart
setUpAll(allowRealHttp);   // testWidgets CHẶN HttpClient mặc định (mọi request trả 400) – test/helpers/test_api_server.dart
// … trong group: server + notifier tạo ở bước chuẩn bị theo từng test (như mục Unit), addTearDown(notifier.dispose)
server.respond('GET', '/items', json: ['a']);
await pumpApp(tester, const ItemsScreen(),
  wrap: (app) => ChangeNotifierProvider<ItemsNotifier>.value(value: notifier, child: app));   // notifier THẬT
// HTTP thật phải chạy trong vùng thời gian thật: bọc thao tác gây gọi mạng bằng runAsync
await tester.runAsync(() => tester.tap(find.byType(ElevatedButton)));
await tester.pump();                                                          // loading
await pumpUntil(tester, () => find.text('a').evaluate().isNotEmpty);        // success – poll có timeout (test/helpers/wait_until.dart)
```
Chờ HTTP thật bằng `pumpUntil` (không `Future.delayed` đoán số ms); thiếu `setUpAll(allowRealHttp)` thì mọi request trả 400. Loading: `respond(..., delay:)`.
Thiếu provider trong cây → `ProviderNotFoundException`, bắt bằng `tester.takeException()` ✔ (test "màn này cần provider X").
Nhiều provider: `MultiProvider` chỉ bọc khi list không rỗng – `providers: []` ném `AssertionError` ✔. Provider thượng nguồn của `ProxyProvider` là đồ thị thật của app (`Provider<AuthRepository>`…): dựng đúng như `main`, chỉ đổi `baseUrl`. `ProxyProvider` ✔ chạy thật: `ProxyProvider<int, String>(update: (_, n, _) => 'n=$n')`.
Trùng tên với Riverpod (`Provider`, `FutureProvider`) → `import 'package:provider/provider.dart' as pv;` ✔.

## Lưu ý
- `.value` để cấp đối tượng **đã có** (test); `create:` để provider tự tạo + tự dispose. `create: (_) => variable` có thể dispose đối tượng test còn dùng 📖 → test luôn `.value` + `addTearDown(dispose)`.
- `context.read` không gọi trong `build`; trong `initState` dùng `read`, không `watch` 📖.
- Không gọi `notifyListeners` đồng bộ khi cây đang build (vd. `load()` trong `initState`) → code dùng `Future.microtask`; test thêm `await tester.pump()` 📖.
- Đếm notify: `addListener`. Đếm rebuild của `context.select` ✔: widget tăng biến đếm trong `build`, notifier có 2 trường; đổi trường KHÔNG chọn → đếm giữ nguyên, đổi trường được chọn → +1.
- Không `ChangeNotifierProvider.value` bọc đối tượng `Fake`/`Mock` của notifier app, không gán `status` từ test để ép màn (lint TS009).
