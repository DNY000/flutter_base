# State, dữ liệu, lỗi, networking

## State management
- Dùng đúng thư viện dự án đang dùng (xem CLAUDE.md). Không thêm thư viện state mới trong task feature.
- **ChangeNotifier/Provider** (phổ biến trong dự án cũ):
  - Mỗi màn hình/feature 1 notifier nhỏ; tránh thêm field vào "god state" (AppState) trừ khi thật sự global (user, settings, session).
  - Widget đọc bằng `context.select((S s) => s.field)` hoặc `Selector` để giảm rebuild; `context.read` trong callback; không `watch` trong callback/initState.
  - Khởi tạo dữ liệu: gọi từ `initState` qua `WidgetsBinding.instance.addPostFrameCallback` hoặc từ constructor notifier, không gọi trong `build`.
- **Bloc/Cubit/Riverpod**: theo convention dự án tương ứng; state là class bất biến, so sánh bằng `==`.
- Chi tiết từng thư viện (mẫu code, lỗi hay gặp, test) → skill `flutter-state-management`.

Mẫu state màn hình tối thiểu:
```dart
enum LoadStatus { initial, loading, success, empty, failure }

class OrderListNotifier extends ChangeNotifier {
  OrderListNotifier({required OrderRepository repository}) : _repository = repository;
  final OrderRepository _repository;

  LoadStatus _status = LoadStatus.initial;
  LoadStatus get status => _status;
  List<Order> _items = const [];
  List<Order> get items => _items;
  AppFailure? _failure;
  AppFailure? get failure => _failure;
  bool _disposed = false;

  Future<void> load() async {
    if (_status == LoadStatus.loading) return; // chống gọi trùng
    _set(LoadStatus.loading);
    try {
      _items = List.unmodifiable(await _repository.fetchOrders());
      _failure = null;
      _set(_items.isEmpty ? LoadStatus.empty : LoadStatus.success);
    } on AppFailure catch (e) {
      _failure = e;
      _set(LoadStatus.failure);
    }
  }

  void _set(LoadStatus s) {
    _status = s;
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
```

## Lỗi
- Phân loại lỗi tại service: `NetworkFailure` (không mạng/timeout), `UnauthorizedFailure` (401 → refresh token hoặc logout 1 lần, không lặp vô hạn), `ServerFailure(code, message)`, `ParseFailure`.
- UI chỉ thấy message đã l10n; chi tiết kỹ thuật vào logger/Crashlytics (không kèm token/PII).
- Không `catch (_) {}` rỗng. Bắt lỗi cụ thể; lỗi không lường trước → ghi Crashlytics `recordError` rồi hiển thị lỗi chung.

## Networking
- Dùng HTTP client dùng chung của dự án (base URL theo flavor, header auth, timeout, interceptor). Không tạo `Dio()`/`http.Client()` mới rải rác.
- Retry chỉ cho request idempotent, có backoff.
- Chi tiết (lỗi có kiểu, refresh token, huỷ request, phân trang, upload, cache/offline, kiểm tra payload, test) → skill `flutter-networking`.

## Dữ liệu cục bộ
- SharedPreferences/Hive: chỉ dữ liệu không nhạy cảm (setting, cache hiển thị). Token/credential → secure storage (xem skill flutter-security).
- Cache có thời hạn và được xoá khi logout/đổi user.
- Migration: đổi schema Hive/prefs phải xử lý dữ liệu cũ (đọc lỗi → xoá cache, không crash).

## DI
- Phụ thuộc truyền qua constructor; nơi lắp ráp (Provider tree/get_it) ở 1 chỗ. Test dùng đồ thị thật, chỉ đổi cấu hình ranh giới I/O (không fake lớp trong lib/).

## Ngày giờ & số
- Lưu/so sánh UTC, hiển thị local; parse ngày từ API có timezone. Định dạng qua `intl` theo locale hiện tại.
- Tiền/số đo: tránh `double` cho tiền; làm tròn khi hiển thị, không khi tính.
