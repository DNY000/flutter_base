# Riverpod (flutter_riverpod / hooks_riverpod, có hoặc không riverpod_generator)

Nguồn: riverpod.dev (docs 2.x và 3.x, migration guide). **Xem version trong `pubspec.lock` trước** – 2.x và 3.x khác nhau
ở vài điểm (cuối file). Dự án có `riverpod_annotation` + `build_runner` → viết theo codegen (`@riverpod`), không trộn kiểu tay.

## Chọn loại provider
| Nhu cầu | Codegen | Viết tay |
|---|---|---|
| Giá trị/phụ thuộc không đổi (repository, client) | `@riverpod Repo repo(Ref ref) => Repo(ref.watch(dioProvider));` | `Provider((ref) => ...)` |
| Dữ liệu async chỉ đọc (fetch theo tham số) | `@riverpod Future<T> x(Ref ref, int id)` (family tự động) | `FutureProvider.autoDispose.family` |
| Stream | `@riverpod Stream<T> x(Ref ref)` | `StreamProvider` |
| State có hành động (load, submit, sửa) | `@riverpod class X extends _$X { build() ... }` | `NotifierProvider` / `AsyncNotifierProvider` |
| **Không dùng cho code mới** | — | `StateProvider`, `StateNotifierProvider`, `ChangeNotifierProvider` (legacy) |

Codegen mặc định **autoDispose**; cần giữ cache sống → `@Riverpod(keepAlive: true)` hoặc `ref.keepAlive()` có điều kiện.
Sau khi sửa: `fvm dart run build_runner build --delete-conflicting-outputs`.

## Mẫu AsyncNotifier
```dart
@riverpod
class OrderList extends _$OrderList {
  @override
  Future<List<Order>> build() => ref.watch(orderRepositoryProvider).fetchOrders();   // watch trong build: phụ thuộc

  Future<void> refresh() async {
    ref.invalidateSelf();          // build() chạy lại, giữ data cũ (isRefreshing) – đúng cả 2.x và 3.x
    await future;                  // chờ build() mới xong (lỗi nằm trong state)
  }

  Future<void> cancel(int id) async {
    await ref.read(orderRepositoryProvider).cancel(id);
    ref.invalidateSelf();     // hoặc cập nhật state cục bộ: state = AsyncData([...])
  }
}
```
- Trong `build()` của provider: `ref.watch` (khai báo phụ thuộc). Trong method: `ref.read`.
- **Không** gọi `ref.watch` trong method/callback; không sửa provider khác trong `build()` của provider
  ("Providers are not allowed to modify other providers during their initialization").

## Trong widget
```dart
class OrderListScreen extends ConsumerWidget {
  const OrderListScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen(orderListProvider, (prev, next) {          // side effect: snackbar khi lỗi
      if (next case AsyncError(:final error)) showError(context, error);
    });
    final orders = ref.watch(orderListProvider);
    return switch (orders) {
      AsyncData(:final value) when value.isEmpty => const EmptyView(),
      AsyncData(:final value) => OrderListView(items: value),
      AsyncError(:final error) => ErrorView(error: error, onRetry: () => ref.invalidate(orderListProvider)),
      _ => const LoadingView(),
    };
  }
}
```
- Chỉ 1 field: `ref.watch(userProvider.select((u) => u.name))`.
- Callback: `onPressed: () => ref.read(orderListProvider.notifier).cancel(id)`.
- `StatefulWidget` → `ConsumerStatefulWidget`; hooks → `HookConsumerWidget`.
- `ref.invalidate(p)` = huỷ và tính lại khi có người đọc; `ref.refresh(p)` = invalidate + đọc ngay (trả giá trị).

## Async & vòng đời
- Sau `await` trong Notifier: provider có thể đã bị dispose (autoDispose khi rời màn hình).
  3.x: kiểm tra `if (!ref.mounted) return;` trước khi gán `state`. 2.x: dùng `ref.onDispose` đặt cờ hoặc huỷ request.
- Huỷ tài nguyên: `ref.onDispose(() => sub.cancel())`; huỷ request HTTP khi rời màn hình: `CancelToken` + `ref.onDispose(token.cancel)`.
- Debounce search: trong provider `await Future.delayed(300ms)` rồi kiểm tra đã bị dispose chưa (cách trong docs riverpod "debouncing").

## Lỗi
- **`Bad state: No ProviderScope found`**: bọc `runApp(const ProviderScope(child: App()))`; widget test cũng phải bọc `ProviderScope`.
- **`ProviderNotFoundException`** là lỗi của package `provider`, không phải Riverpod. Riverpod với scoped provider thiếu `dependencies` báo assertion "...was not listed in dependencies" → khai báo `dependencies: [...]`.
- **Provider bị tạo lại liên tục / mất state**: autoDispose + không ai watch giữa 2 màn hình → `keepAlive` hoặc watch ở nơi sống lâu hơn.
- **Gọi notifier trong `build`/`initState` đồng bộ** → lỗi sửa state khi đang build: dời sang `Future.microtask`/post frame,
  hoặc tốt hơn để `build()` của provider tự load.
- **`ref` dùng sau khi widget dispose** (`ConsumerStatefulWidget` + `await`) → kiểm tra `mounted` trước `ref.read`.

## Test
Code THẬT, chỉ giả dữ liệu (`flutter-testing` → `references/state-riverpod.md`). Không `overrideWith` provider logic của app, không fake repository; chỉ cấu hình ranh giới I/O (base URL, thư mục tạm). Ví dụ ◻ (tên lớp là ví dụ, chưa chạy lại; mẫu đã chạy ✔: `flutter-testing` → `references/state-riverpod.md`):
```dart
test('cancel làm mới danh sách', () async {
  final container = ProviderContainer.test(                   // 3.x: tự dispose; đồ thị provider thật
    // real-stack: ignore cấu hình ranh giới I/O: chỉ đổi base URL, không thay lớp logic
    overrides: [apiBaseUrlProvider.overrideWithValue(resolveApiBaseUrl())],   // base URL = TestApiServer / API dev
    retry: (_, _) => null,                                    // 3.x: BẮT BUỘC tắt retry trong test, nếu không nhánh lỗi treo tới timeout
  );
  await container.read(orderListProvider.future);
  await container.read(orderListProvider.notifier).cancel(seededOrderId);   // dữ liệu mẫu đã seed ở nguồn dữ liệu
  expect(await container.read(orderListProvider.future), isEmpty);
});
// Widget test: ProviderScope(child: MaterialApp(home: OrderListScreen())) – provider thật, trạng thái đến từ nguồn dữ liệu
```
2.x: `ProviderContainer()` + `addTearDown(container.dispose)`.

## 2.x → 3.x (chỉ ghi chú nhận diện – không migrate trong task feature)
- 3.x: `StateProvider`, `StateNotifierProvider`, `ChangeNotifierProvider` chuyển vào `package:flutter_riverpod/legacy.dart`.
- Từ 2.6: codegen dùng `Ref ref` (kiểu `XxxRef` deprecated, 3.0 xoá hẳn); dự án < 2.6 vẫn phải dùng `XxxRef`. 3.x: `AutoDisposeNotifier`… gộp vào `Notifier`.
- 3.x: có `ref.mounted`; provider lỗi `Exception` được tự retry mặc định (tối đa 10 lần, 200 ms → 6,4 s; `Error`/`ProviderException` không bị retry) → test nhánh LỖI treo tới timeout nếu không đặt `retry: (_, _) => null` ở `ProviderContainer.test`/`ProviderScope` ✔ (đã chạy với flutter_riverpod 3.5.0; chi tiết `flutter-testing` → `references/state-riverpod.md`); provider ngừng lắng nghe khi widget không hiển thị (TickerMode).
- 3.x: mọi provider lọc thông báo bằng `==` → state phải có `==` đúng (hoặc dùng `updateShouldNotify`).
Gặp code khác mẫu trên → đọc migration guide trên riverpod.dev theo đúng version trong `pubspec.lock`.
