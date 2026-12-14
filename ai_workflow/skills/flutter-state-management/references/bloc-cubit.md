# Bloc / Cubit (flutter_bloc)

Nguồn: bloclibrary.dev (core concepts, flutter bloc concepts, testing, naming conventions), package bloc_concurrency, bloc_test.

## Cubit hay Bloc?
| Cubit | Bloc |
|---|---|
| Hàm public → `emit(state)`; đơn giản, ít boilerplate | Event → handler `on<Event>`; truy vết được event, kiểm soát concurrency (debounce, drop, restart) |
| Form, toggle, load/refresh đơn giản | Search gõ liên tục, sự kiện từ nhiều nguồn (socket, push), luồng phức tạp cần log event |
Theo cái dự án đang dùng cho feature tương tự. Đặt tên theo convention: event quá khứ (`OrderSubmitted`), state danh từ (`OrderState`).

## Thiết kế state
Hai kiểu – theo convention dự án:
```dart
// (a) Một class + status enum: dễ giữ data cũ khi loading/refresh/lỗi
enum OrderStatus { initial, loading, success, empty, failure }
final class OrderState extends Equatable {
  const OrderState({this.status = OrderStatus.initial, this.items = const [], this.failure});
  final OrderStatus status;
  final List<Order> items;
  final AppFailure? failure;
  OrderState copyWith({OrderStatus? status, List<Order>? items, AppFailure? failure}) =>
      OrderState(status: status ?? this.status, items: items ?? this.items, failure: failure);
  @override
  List<Object?> get props => [status, items, failure];      // THIẾU field ở đây → emit không rebuild
}

// (b) sealed class (Dart 3): trạng thái loại trừ nhau, switch đầy đủ ở UI
sealed class ProfileState {}
final class ProfileLoading extends ProfileState {}
final class ProfileLoaded extends ProfileState { ProfileLoaded(this.user); final User user; }
final class ProfileError extends ProfileState { ProfileError(this.failure); final AppFailure failure; }
```
- Bloc **không emit** state `==` state hiện tại → thiếu field trong `props` hoặc mutate list tại chỗ (`state.items.add(x); emit(state)`)
  = UI không cập nhật. Luôn tạo list mới: `emit(state.copyWith(items: [...state.items, x]))`.

## Cubit mẫu
```dart
class OrderCubit extends Cubit<OrderState> {
  OrderCubit(this._repository) : super(const OrderState());
  final OrderRepository _repository;

  Future<void> load() async {
    if (state.status == OrderStatus.loading) return;
    emit(state.copyWith(status: OrderStatus.loading));
    try {
      final items = await _repository.fetchOrders();
      if (isClosed) return;                                  // màn hình đã đóng trong lúc chờ
      emit(state.copyWith(status: items.isEmpty ? OrderStatus.empty : OrderStatus.success, items: items));
    } on AppFailure catch (e) {
      if (isClosed) return;
      emit(state.copyWith(status: OrderStatus.failure, failure: e));
    }
  }
}
```

## Bloc + concurrency
```dart
class SearchBloc extends Bloc<SearchEvent, SearchState> {
  SearchBloc(this._repo) : super(const SearchState()) {
    on<SearchQueryChanged>(_onQuery, transformer: _debounceRestartable(const Duration(milliseconds: 300)));
    on<SearchSubmitted>(_onSubmit, transformer: droppable());   // bỏ submit trùng khi đang xử lý
  }
  Future<void> _onQuery(SearchQueryChanged e, Emitter<SearchState> emit) async {
    emit(state.copyWith(status: SearchStatus.loading));
    final result = await _repo.search(e.query);
    emit(state.copyWith(status: SearchStatus.success, items: result));   // restartable: kết quả cũ tự bị huỷ
  }
}
EventTransformer<E> _debounceRestartable<E>(Duration d) => (events, mapper) => restartable<E>().call(events.debounce(d), mapper);
```
(`droppable`/`restartable`/`sequential` từ `bloc_concurrency`; `debounce` cần `stream_transform` hoặc rxdart – dùng thứ dự án đã có.)
- Lắng nghe stream: `await emit.forEach(stream, onData: (d) => state.copyWith(...))` – tự huỷ khi bloc đóng.
- Trong handler: chỉ `emit` khi handler còn chạy (`emit.isDone`); không `emit` trong callback `listen` thủ công.

## Trong widget
| Việc | Dùng |
|---|---|
| Tạo theo màn hình | `BlocProvider(create: (ctx) => OrderCubit(ctx.read<OrderRepository>())..load(), child: ...)` tại route |
| Truyền instance có sẵn sang dialog/route | `BlocProvider.value(value: context.read<OrderCubit>(), child: ...)` |
| Rebuild | `BlocBuilder<C, S>(buildWhen: (p, n) => p.items != n.items, ...)` hoặc `context.watch` |
| 1 field | `BlocSelector<C, S, T>(selector: (s) => s.status, ...)` / `context.select((C c) => c.state.status)` |
| Side effect (navigate, snackbar) | `BlocListener<C, S>(listenWhen: (p, n) => p.status != n.status && n.status == OrderStatus.failure, listener: ...)` |
| Cả hai | `BlocConsumer` |
| Gửi event / gọi hàm | `context.read<SearchBloc>().add(SearchQueryChanged(q))` / `context.read<OrderCubit>().load()` |
| DI | `RepositoryProvider` / `MultiRepositoryProvider` trên app |

- Bloc **không gọi trực tiếp bloc khác**. Cần phối hợp: cùng lắng nghe stream của repository, hoặc UI dùng `BlocListener` của A để `add` event vào B.
- Không đặt `BlocProvider(create:)` trong widget rebuild thường xuyên (tạo lại bloc).

## Lỗi
- **`BlocProvider.of() called with a context that does not contain a XCubit`**: context ở trên provider (cùng `build` tạo provider)
  → tách widget con/`Builder`; dialog/route mới → `BlocProvider.value`.
- **`Bad state: Cannot emit new states after calling close`**: async xong sau khi màn hình đóng → `if (isClosed) return;` (Cubit);
  Bloc: dùng `emit` trong handler (tự kiểm soát), không emit từ callback ngoài.
- **UI không cập nhật**: `props` thiếu field, mutate list/map tại chỗ, `buildWhen` lọc sai.
- **Snackbar/navigate lặp lại khi rebuild**: đặt side effect trong `BlocBuilder` → chuyển sang `BlocListener` + `listenWhen`.

## Test (bloc_test = khung chạy; code THẬT, chỉ giả dữ liệu – `flutter-testing` → `references/state-bloc.md`)
Không `MockCubit`/`whenListen`/mock repository. `blocTest` dựng Cubit/Bloc + repository THẬT; muốn trạng thái nào thì để nguồn dữ liệu ở ranh giới I/O (API dev hoặc `HttpServer` cục bộ trả JSON mẫu) trả tình huống đó. Ví dụ (tên lớp là ví dụ; cấu trúc `blocTest` + `TestApiServer` đã chạy ✔ ở `state-bloc.md`, đoạn này chưa chạy lại ◻):
```dart
blocTest<OrderCubit, OrderState>(
  'load khi nguồn dữ liệu trả danh sách rỗng → [loading, empty]',
  setUp: () => server.respond('GET', '/orders', json: <Object>[]),            // TestApiServer (test/helpers/test_api_server.dart)
  build: () => OrderCubit(OrderRepository(ApiClient(baseUrl: resolveApiBaseUrl()))),   // đồ thị thật; = server.baseUrl, hoặc API dev khi có API_BASE_URL
  act: (c) => c.load(),                                                       // PHẢI trả Future (Bloc: chờ state cuối trong act, không `wait:` đoán ms)
  expect: () => [const OrderState(status: OrderStatus.loading), const OrderState(status: OrderStatus.empty)],
);
```
Debounce không chạm HTTP: tua nhanh bằng `fakeAsync` + `elapse` (`flutter-testing` → `references/rule-real-stack.md`, mục "Đồng hồ" ✔); có HTTP thật: `wait:` ≥ debounce hoặc chờ state cuối trong `act` (không đếm lời gọi `verify`). Widget test: bọc màn hình bằng `BlocProvider(create: …)` thật, khẳng định trên UI.
