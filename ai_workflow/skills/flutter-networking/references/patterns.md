# Mẫu networking

Chỉ dùng khi dự án CHƯA có cơ chế tương ứng; có rồi thì theo code dự án.

## Lỗi có kiểu
```dart
sealed class ApiException implements Exception {
  const ApiException(this.message, {this.statusCode});
  final String message;
  final int? statusCode;
}
final class NetworkException extends ApiException { const NetworkException() : super('network'); }
final class TimeoutApiException extends ApiException { const TimeoutApiException() : super('timeout'); }
final class UnauthorizedException extends ApiException { const UnauthorizedException() : super('unauthorized', statusCode: 401); }
final class ForbiddenException extends ApiException { const ForbiddenException() : super('forbidden', statusCode: 403); }
final class NotFoundException extends ApiException { const NotFoundException() : super('not_found', statusCode: 404); }
final class ValidationException extends ApiException {
  // statusCode giữ mã thật của server (422 hoặc 400) – không cố định 422, để log/telemetry không mất thông tin.
  const ValidationException(super.message, this.fieldErrors, {super.statusCode = 422});
  final Map<String, String> fieldErrors;
}
final class ServerException extends ApiException { const ServerException(super.message, {super.statusCode}); }
final class ParseException extends ApiException { const ParseException(super.message); }

ApiException mapStatus(int code, String body) => switch (code) {
      401 => const UnauthorizedException(),
      403 => const ForbiddenException(),
      404 => const NotFoundException(),
      422 || 400 => ValidationException(_message(body), _fieldErrors(body), statusCode: code),
      _ => ServerException(_message(body), statusCode: code),
    };
```
UI/State: map exception sang chuỗi bằng cơ chế l10n của dự án (không hardcode text trong lớp dữ liệu), ví dụ
`switch (e) { NetworkException() => l10n.noInternet, TimeoutApiException() => l10n.requestTimeout, ... }`
(`l10n` = đối tượng dịch của dự án: `AppLocalizations.of(context)`, `context.tr`, `.tr()`… tuỳ thư viện đang dùng).

## Refresh token single-flight – dio
`QueuedInterceptor` xử lý tuần tự: request 401 đầu tiên refresh, các request sau chờ rồi dùng token mới.
Hai điểm bắt buộc (dio gọi callback không await – xem `QueuedInterceptor` trong dio 5.x):
- **Replay bằng Dio riêng KHÔNG có AuthInterceptor** – replay qua chính interceptor này sẽ deadlock nếu request replay lỗi.
- **Mọi nhánh phải gọi `h.next/h.resolve`** (bọc try/catch) – ném lỗi trong `onError` async làm request treo và kẹt hàng đợi.
- Chỉ **logout khi refresh lỗi**; replay lỗi (500, timeout) trả lỗi bình thường.
```dart
class AuthInterceptor extends QueuedInterceptor {
  AuthInterceptor(this._tokens, this._onLogout, {required Dio retryDio, required Dio refreshDio})
      : _retryDio = retryDio, _refreshDio = refreshDio;
  final TokenStore _tokens;                     // secure storage
  final Future<void> Function() _onLogout;
  // Cả hai tạo với cùng BaseOptions (baseUrl, timeout) + interceptor log…, KHÔNG gắn AuthInterceptor.
  final Dio _retryDio;
  final Dio _refreshDio;

  @override
  Future<void> onRequest(RequestOptions o, RequestInterceptorHandler h) async {
    final token = await _tokens.access();
    if (token != null) o.headers['Authorization'] = 'Bearer $token';
    h.next(o);
  }

  @override
  Future<void> onError(DioException err, ErrorInterceptorHandler h) async {
    final o = err.requestOptions;
    if (err.response?.statusCode != 401 || o.extra['retried'] == true) return h.next(err);
    final current = await _tokens.access();
    String token;
    if (current != null && o.headers['Authorization'] != 'Bearer $current') {
      token = current;                                   // request khác đã refresh xong trong lúc chờ
    } else {
      try {
        token = await _refresh();
      } catch (_) {
        await _onLogout();                               // CHỈ logout khi refresh lỗi
        return h.next(err);
      }
    }
    try {
      h.resolve(await _retryDio.fetch(o
        ..headers['Authorization'] = 'Bearer $token'
        ..extra['retried'] = true));
    } on DioException catch (e) {
      h.next(e);                                         // lỗi replay ≠ lỗi refresh → không logout
    }
  }

  Future<String> _refresh() async { /* gọi _refreshDio, lưu token mới, trả access token */ throw UnimplementedError(); }
}
```

## Refresh token single-flight – http
```dart
Future<String>? _refreshing;

Future<String> refreshOnce() {
  return _refreshing ??= _doRefresh().whenComplete(() => _refreshing = null);
}

Future<http.Response> send(Future<http.Response> Function(String token) call) async {
  final sent = await tokens.access() ?? '';
  final res = await call(sent);
  if (res.statusCode != 401) return res;
  final current = await tokens.access();
  final fresh = (current != null && current != sent)
      ? current                                  // request khác đã refresh xong → không refresh lần 2 (token rotation)
      : await refreshOnce();                     // mọi 401 đồng thời dùng chung 1 Future; ném lỗi → caller logout sạch
  return call(fresh);
}
```

## Huỷ request khi rời màn hình (dio)
```dart
class OrderNotifier extends ChangeNotifier {
  final _cancel = CancelToken();
  Future<void> load() async {
    try {
      final res = await dio.get('/orders', cancelToken: _cancel);
      ...
    } on DioException catch (e) {
      if (CancelToken.isCancel(e)) return;      // không phải lỗi
      rethrow;
    }
  }
  @override
  void dispose() { _cancel.cancel('disposed'); super.dispose(); }
}
```

## Retry có backoff (chỉ idempotent)
Chỉ dùng SAU khi client đã dịch `DioException`/`SocketException` sang `ApiException` – gọi thẳng dio thì `DioException` lọt qua `on ApiException` và không retry.
```dart
Future<T> retry<T>(Future<T> Function() run, {int times = 3}) async {
  for (var i = 0;; i++) {
    try {
      return await run();
    } on ApiException catch (e) {
      final transient = e is NetworkException || e is TimeoutApiException || (e.statusCode ?? 0) >= 502;
      if (!transient || i >= times - 1) rethrow;
      await Future.delayed(Duration(milliseconds: 300 * (1 << i)));
    }
  }
}
```

## Phân trang
- State: `items`, `page`/`cursor`, `hasMore`, `isLoadingMore`; chặn gọi trùng khi đang load-more.
- Load-more khi còn ~3–5 item tới cuối (ScrollController / `NotificationListener<ScrollEndNotification>`).
- Pull-to-refresh: reset page, **thay** danh sách (không nối), giữ item cũ hiển thị đến khi có dữ liệu mới.
- Item trùng giữa các trang (dữ liệu thay đổi khi đang cuộn) → khử trùng theo id.

## Upload có tiến trình (dio)
```dart
final form = FormData.fromMap({
  'file': await MultipartFile.fromFile(path, filename: basename(path)),
  'type': 'IMAGE',
});
await dio.post('/media', data: form, cancelToken: token,
    onSendProgress: (sent, total) => progress.value = total > 0 ? sent / total : 0);
```
Video/ảnh lớn: nén trước (package dự án đang dùng), kiểm tra giới hạn kích thước phía client theo hợp đồng backend.

## Test với máy chủ thử cục bộ (http/dio) ✔ (chạy thật với http, Flutter 3.47.8, app tạm 2026-11-12; `OrderService` là tên ví dụ; dio 5.11.1 cũng chạy ✔: body, JSON, 500 → `DioException`, `receiveTimeout` với `delay:`)
Client + parse THẬT, máy chủ HTTP thật trên localhost (`flutter-testing` → `references/rule-real-stack.md`). Không `MockClient`.
```dart
final server = await TestApiServer.start();                  // test/helpers/test_api_server.dart
addTearDown(server.close);
server.respond('POST', '/api/orders/7/items', json: {'id': 7, 'totalSeconds': 1800});
final service = OrderService(baseUrl: resolveApiBaseUrl());   // THẬT
await service.addItems(7, items);
final req = server.requests.single;                           // kiểm cả request đã gửi
expect(req.path, '/api/orders/7/items');
final body = jsonDecode(req.body) as Map<String, dynamic>;
expect(body['items'], isNotEmpty);
expect(DateTime.parse(body['createdAt'] as String).isUtc, isTrue);
```
