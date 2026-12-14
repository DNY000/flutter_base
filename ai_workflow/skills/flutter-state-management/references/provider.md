# Provider / ChangeNotifier

Package `provider` (6.x). Nguồn: pub.dev/packages/provider, docs.flutter.dev (simple app state management).

## Cấu trúc
- Mỗi màn hình/feature: một `ChangeNotifier` nhỏ, đặt `ChangeNotifierProvider(create: ...)` ngay tại route của màn hình
  → tự dispose khi pop. Chỉ state global (user, session, settings, theme) ở `MultiProvider` trên `MaterialApp`.
- **Không phình "god state"** (`AppState` chứa mọi thứ): thêm field vào state global chỉ khi nhiều màn hình độc lập cần.
  State đang lớn sẵn → feature mới tạo notifier riêng, không tách lại code cũ trong task feature.
- Phụ thuộc giữa provider: `ProxyProvider`/`ChangeNotifierProxyProvider`, hoặc truyền repository qua constructor từ `context.read` trong `create`.

```dart
// Đặt tại route: state sống theo màn hình
MaterialPageRoute(
  builder: (_) => ChangeNotifierProvider(
    create: (ctx) => OrderListNotifier(repository: ctx.read<OrderRepository>())..load(),
    child: const OrderListScreen(),
  ),
);
```

## `create` vs `.value`
- `create:` – provider **tạo và sở hữu** object → tự `dispose`. Dùng khi tạo mới.
- `.value(value: x)` – object **đã có sẵn** (truyền sang dialog/route con, item trong list) → KHÔNG dispose.
- Sai: `ChangeNotifierProvider.value(value: MyNotifier())` (tạo mới trong `.value` → rò rỉ, tạo lại mỗi rebuild);
  `ChangeNotifierProvider(create: (_) => existing)` (dispose object người khác còn dùng).

## Đọc state
| Chỗ | Dùng | Không dùng |
|---|---|---|
| Trong `build` cần rebuild | `context.watch<T>()` hoặc tốt hơn `context.select((T s) => s.field)` | `context.read` (không rebuild) |
| Callback (onPressed, onChanged), `initState`, sau `await` | `context.read<T>()` | `watch`/`select` (assert lỗi ngoài build) |
| Cây con lớn chỉ 1 phần đổi | `Consumer<T>(builder: (_, s, child) => ..., child: const Static())` / `Selector<T, R>` | `watch` ở widget gốc màn hình |

`select`/`Selector` so sánh bằng `==`: trả giá trị nguyên thuỷ hoặc object bất biến. Trả `List` bị mutate tại chỗ → không rebuild;
trả list mới mỗi lần (`s.items.where(...).toList()`) → luôn rebuild. Cần collection: dùng `shouldRebuild` hoặc select `length`/`version`.

## Ghi state
```dart
class OrderListNotifier extends ChangeNotifier {
  OrderListNotifier({required OrderRepository repository}) : _repository = repository;
  final OrderRepository _repository;

  OrderListState _state = const OrderListState();
  OrderListState get state => _state;
  bool _disposed = false;
  int _requestId = 0;

  Future<void> load() async {
    if (_state.status == LoadStatus.loading) return;          // chống gọi trùng
    final id = ++_requestId;
    _emit(_state.copyWith(status: LoadStatus.loading));
    try {
      final items = await _repository.fetchOrders();
      if (id != _requestId) return;                           // request cũ → bỏ
      _emit(_state.copyWith(status: items.isEmpty ? LoadStatus.empty : LoadStatus.success, items: List.unmodifiable(items)));
    } on AppFailure catch (e) {
      if (id != _requestId) return;
      _emit(_state.copyWith(status: LoadStatus.failure, failure: e));
    }
  }

  void _emit(OrderListState s) {
    if (_disposed) return;                                    // async xong sau khi màn hình đóng
    _state = s;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
```
- Gom nhiều thay đổi rồi `notifyListeners()` **một lần**.
- Giá trị đổi liên tục (đồng hồ, progress upload) → `ValueNotifier<Duration>` riêng + `ValueListenableBuilder` quanh đúng Text,
  không `notifyListeners()` cả state lớn mỗi tick.

## Side effect (navigate, snackbar, dialog)
- Kết quả của hành động người dùng: `final ok = await context.read<T>().submit(); if (!context.mounted) return; if (ok) Navigator.pop(context);`
- Sự kiện do state tự phát (push, socket): `addListener` trong `initState` của State widget, so sánh giá trị trước/sau, `removeListener` trong `dispose`.

## Async
- Gọi load lần đầu: trong `create: (_) => N()..load()`, hoặc `initState` + `WidgetsBinding.instance.addPostFrameCallback((_) => context.read<N>().load())`.
  KHÔNG gọi trong `build`.
- `notifyListeners()` đồng bộ trong `initState`/`build` → "setState() or markNeedsBuild() called during build" → dời sang post frame/microtask.

## Lỗi
- **`Could not find the correct Provider<T>`**:
  - `context` dùng là context của chính widget tạo provider (cùng `build`) → tách widget con hoặc dùng `Builder`.
  - `showDialog`/`showModalBottomSheet`/`Navigator.push` tạo route mới ở Navigator gốc → provider đặt trong route cũ không thấy.
    Truyền lại: `ChangeNotifierProvider.value(value: context.read<T>(), child: Dialog(...))`.
  - Kiểu generic lệch (khai báo `ChangeNotifierProvider<BaseNotifier>` hoặc để suy ra kiểu cha, nhưng đọc `context.read<MyNotifier>()`), hoặc import trùng tên từ 2 đường dẫn.
- **`A MyNotifier was used after being disposed`**: async hoàn thành sau khi pop → cờ `_disposed` như mẫu trên.
- **Không rebuild**: dùng `read` trong build; mutate list rồi notify nhưng Selector so cùng instance.

## Test
Code THẬT, chỉ giả dữ liệu (`flutter-testing` → `references/state-provider.md`): `OrderListNotifier` + repository thật, nguồn dữ liệu (API dev / `HttpServer` cục bộ) trả tình huống cần thử (rỗng/lỗi/có dữ liệu); khẳng định `n.state` hoặc UI. Widget test bọc `ChangeNotifierProvider(create: …)` thật. Không fake repository. Ví dụ chi tiết ◻ ở reference trên.
