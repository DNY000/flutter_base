# go_router – mẫu chi tiết

Nguồn: pub.dev `go_router` (example/, topics: redirection, shell routes, type-safe routes), CHANGELOG theo bản trong `pubspec.lock`.
Kiểm lại tên API với bản dự án đang dùng trước khi chép.

## Router tạo một lần + redirect theo đăng nhập
```dart
enum AuthStatus { unknown, authenticated, unauthenticated }

/// Hàm thuần → unit test được mọi tổ hợp.
String? authRedirect({required AuthStatus status, required Uri location}) {
  final path = location.path;
  const publicPaths = {'/login', '/register', '/forgot-password'};
  if (status == AuthStatus.unknown) return path == '/splash' ? null : '/splash';
  if (status == AuthStatus.unauthenticated) {
    if (publicPaths.contains(path)) return null;
    return Uri(path: '/login', queryParameters: {'from': location.toString()}).toString();
  }
  // đã đăng nhập
  if (publicPaths.contains(path) || path == '/splash') {
    final from = location.queryParameters['from'];
    return (from != null && from.startsWith('/') && !from.startsWith('//')) ? from : '/';
  }
  return null;
}

GoRouter createRouter(AuthNotifier auth) => GoRouter(   // gọi một lần (main / provider), không trong build()
      initialLocation: '/splash',
      refreshListenable: auth,                          // AuthNotifier extends ChangeNotifier
      redirect: (context, state) => authRedirect(status: auth.status, location: state.uri),
      errorBuilder: (context, state) => const NotFoundScreen(),
      routes: [ /* … */ ],
    );
```
- Redirect đọc `auth.status` đã có sẵn – không `await` API ở đây.
- Logout: auth đổi status → `refreshListenable` kích hoạt redirect → về `/login` (không cần `go` tay ở nhiều nơi).
- Redirect cấp route (`GoRoute(redirect: …)`) cho điều kiện riêng của một nhánh (vd. vai trò admin).

## StatefulShellRoute – bottom tab giữ state
```dart
final rootNavigatorKey = GlobalKey<NavigatorState>();

StatefulShellRoute.indexedStack(
  builder: (context, state, navigationShell) => HomeShell(navigationShell: navigationShell),
  branches: [
    StatefulShellBranch(routes: [
      GoRoute(path: '/orders', builder: (_, __) => const OrderListScreen(), routes: [
        GoRoute(path: ':id', builder: (_, state) => OrderDetailScreen.fromState(state)),
      ]),
    ]),
    StatefulShellBranch(routes: [
      GoRoute(path: '/products', builder: (_, __) => const ProductListScreen()),
    ]),
    StatefulShellBranch(routes: [
      GoRoute(path: '/profile', builder: (_, __) => const ProfileScreen()),
    ]),
  ],
),
// Màn toàn màn hình (che bottom bar) đặt ngoài shell, hoặc:
GoRoute(path: '/checkout', parentNavigatorKey: rootNavigatorKey, builder: (_, __) => const CheckoutScreen()),
```
```dart
class HomeShell extends StatelessWidget {
  const HomeShell({super.key, required this.navigationShell});
  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context) => Scaffold(
        body: navigationShell,
        bottomNavigationBar: NavigationBar(
          selectedIndex: navigationShell.currentIndex,
          onDestinationSelected: (i) => navigationShell.goBranch(i, initialLocation: i == navigationShell.currentIndex),
          destinations: const [ /* … label qua l10n */ ],
        ),
      );
}
```

## Nhận kết quả
```dart
// Màn cha
final product = await context.push<Product>('/products/pick');
if (!context.mounted || product == null) return;
cubit.addItem(product);

// Màn con
onTap: () => context.pop(product),
```

## PopScope với form chưa lưu
```dart
PopScope(
  canPop: !hasUnsavedChanges,
  onPopInvokedWithResult: (didPop, result) async {
    if (didPop) return;
    final leave = await showDiscardDialog(context);   // dialog của dự án
    if (leave == true && context.mounted) Navigator.of(context).pop();
  },
  child: form,
)
```

## Test điều hướng ✔ (chạy thật go_router 18.1.4 + `AuthNotifier` thật + `TestApiServer`, Flutter 3.47.8, app tạm 2026-11-12; `AuthNotifier`, `AuthRepository`, `login` là tên ví dụ – theo dự án)
Router + `AuthNotifier` THẬT; trạng thái "đã đăng nhập" đạt được bằng cách đăng nhập qua máy chủ thử (`TestApiServer`), không `Fake`/`Mock` (TS009; `flutter-testing` → `references/rule-real-stack.md`). Cần `setUpAll(allowRealHttp)`.
```dart
// main(): setUpAll(allowRealHttp); · group: server = await TestApiServer.start() ở setUp, server.close() ở tearDown
testWidgets('khi mở /orders/42 thì hiện chi tiết đơn 42', (tester) async {
  server.respond('POST', '/login', json: {'token': 't'});
  server.respond('GET', '/orders/42', json: {'id': 42});
  final auth = AuthNotifier(AuthRepository(resolveApiBaseUrl()));   // THẬT
  addTearDown(auth.dispose);
  await tester.runAsync(() => auth.login('a@b.c', 'pw'));           // HTTP thật chạy trong vùng thời gian thật
  final router = createRouter(auth);
  await tester.pumpWidget(MaterialApp.router(routerConfig: router));  // + l10n/provider như pumpApp của dự án
  router.go('/orders/42');
  await tester.runAsync(() => tester.pump());                       // màn chi tiết gọi API khi dựng → khởi động request trong vùng thời gian thật
  await pumpUntil(tester, () => find.byType(OrderDetailScreen).evaluate().isNotEmpty);   // test/helpers/wait_until.dart
  expect(find.byType(OrderDetailScreen), findsOneWidget);
});

test('khi chưa đăng nhập vào /orders thì về /login kèm from', () {
  expect(authRedirect(status: AuthStatus.unauthenticated, location: Uri.parse('/orders')), '/login?from=%2Forders');
});
```
Giả lập back hệ thống trong widget test: `await tester.binding.handlePopRoute(); await tester.pumpAndSettle();`.

## Navigator 1.0 / auto_route (dự án đang dùng)
- Navigator 1.0: thêm case trong `onGenerateRoute` (hoặc map `routes`), tham số qua `RouteSettings.arguments` có kiểu rõ (class args), validate khi cast.
- auto_route: thêm `@RoutePage()` cho màn hình, khai báo `AutoRoute(page: OrderDetailRoute.page, path: '/orders/:id')` theo file router hiện có,
  chạy build_runner; guard dùng `AutoRouteGuard` như các guard đang có.

## Thêm route: path param + validate ✔ (chạy thật: go_router trên Flutter 3.47.8, `router.go('/orders/42')` hiện đúng màn, `/orders/x` hiện NotFoundScreen)
```dart
// ✅ Path param + validate; điều hướng bằng tên
GoRoute(
  path: '/orders/:id',
  name: AppRoutes.orderDetail,
  builder: (context, state) {
    final id = int.tryParse(state.pathParameters['id'] ?? '');
    return id == null ? const NotFoundScreen() : OrderDetailScreen(orderId: id);
  },
),
context.pushNamed(AppRoutes.orderDetail, pathParameters: {'id': '${order.id}'});
```
```dart
// ❌ Object qua extra – deep link /orders/42 sẽ có extra = null → crash
builder: (context, state) => OrderDetailScreen(order: state.extra! as Order),
```

## Typed route (`go_router_builder`) ◻ chưa chạy
Chỉ khi dự án đã dùng: khai báo `@TypedGoRoute<OrderRoute>(path: '/orders/:id')` theo đúng mẫu
class đang có (cú pháp extension/mixin sinh ra đổi giữa các bản generator), gọi `OrderRoute(id: 42).push(context)`, chạy
`dart run build_runner build --delete-conflicting-outputs`.


## Lỗi kinh điển
- `context.go` thay vì `push` → mất stack, back thoát app. Ngược lại `push` khi đổi tab → chồng màn hình.
- Tạo `GoRouter` trong `build()` → mất state điều hướng mỗi rebuild (tạo một lần, giữ ở field/provider).
- Redirect async gọi API mỗi lần điều hướng → chậm, loop; đọc state đã cache.
- Dùng `context` của màn đã pop sau `await` → lỗi "deactivated widget's ancestor".
- Gọi điều hướng trong `build()` → "setState() or markNeedsBuild() called during build"; điều hướng trong listener/side effect (skill `flutter-state-management`).
- Hai cơ chế cùng xử lý deep link → mở màn hình 2 lần.

