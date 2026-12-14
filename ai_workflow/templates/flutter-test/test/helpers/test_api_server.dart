import 'dart:async';
import 'dart:convert';
import 'dart:io';

/// Máy chủ HTTP CỤC BỘ THẬT (dart:io HttpServer, cổng ngẫu nhiên trên loopback) cho test.
///
/// Đây là một máy chủ thật nói giao thức HTTP thật – KHÔNG phải client giả/Mock. Code app (repository, cubit, widget…) chạy
/// nguyên bản, gọi qua mạng loopback; test chỉ quyết định NGUỒN DỮ LIỆU trả về (loading/empty/error/data) bằng [respond].
///
/// Khi nào dùng:
///  - Mẫu/test chạy được mà không cần API dev, và để tạo tình huống mà API dev khó tạo: 500, timeout (delay), JSON hỏng, danh sách rỗng.
///  - Dự án thật: đặt `API_BASE_URL` (dart-define, `--dart-define-from-file=config/test.env.json`) để test gọi API môi trường dev;
///    [resolveApiBaseUrl] ưu tiên giá trị đó. Test cần mạng gắn `@Tags(['network'])`.
///
/// Quy ước [respond]: `json` là Map/List/num/bool… → mã hoá JSON; là `String` → gửi NGUYÊN VĂN (dùng để tạo JSON hỏng).
/// Đường dẫn chưa cấu hình → 404. Cấu hình lại cùng (method, path) → ghi đè.
class TestApiServer {
  TestApiServer._(this._server) {
    _sub = _server.listen(_handle);
  }

  final HttpServer _server;
  late final StreamSubscription<HttpRequest> _sub;
  final Map<String, _Route> _routes = {};
  final List<RecordedRequest> _requests = [];

  /// Máy chủ vừa được [start] gần nhất (cho [resolveApiBaseUrl]); null sau khi [close].
  static TestApiServer? _current;

  /// Khởi động máy chủ ở `127.0.0.1:<cổng trống>`. Nhớ `addTearDown(server.close)` hoặc `tearDown`/`tearDownAll`.
  static Future<TestApiServer> start() async {
    final server = TestApiServer._(await HttpServer.bind(InternetAddress.loopbackIPv4, 0));
    _current = server;
    return server;
  }

  /// `http://127.0.0.1:<cổng>` (không có dấu `/` cuối).
  String get baseUrl => 'http://${_server.address.host}:${_server.port}';

  /// Cấu hình phản hồi của (method, path). [delay] > 0 để mô phỏng chậm/timeout (máy chủ chờ rồi mới trả lời).
  void respond(String method, String path, {int status = 200, Object? json, Duration delay = Duration.zero}) {
    _routes['${method.toUpperCase()} $path'] = _Route(status, json, delay);
  }

  /// Mọi request đã nhận (theo thứ tự) – để assert "đã gọi đúng URL/tham số/body".
  List<RecordedRequest> get requests => List.unmodifiable(_requests);

  Future<void> close() async {
    if (identical(_current, this)) _current = null;
    await _sub.cancel();
    await _server.close(force: true);
  }

  Future<void> _handle(HttpRequest req) async {
    final body = await utf8.decoder.bind(req).join();
    _requests.add(RecordedRequest(req.method, req.uri.path, req.uri.queryParameters, body, req.headers));
    final route = _routes['${req.method} ${req.uri.path}'];
    try {
      if (route == null) {
        req.response.statusCode = HttpStatus.notFound;
        await req.response.close();
        return;
      }
      // test-lint: ignore TS002 độ trễ là tình huống do test chủ động cấu hình (mô phỏng server chậm)
      if (route.delay > Duration.zero) await Future<void>.delayed(route.delay);
      req.response.statusCode = route.status;
      final json = route.json;
      if (json != null) {
        req.response.headers.contentType = ContentType.json;
        req.response.write(json is String ? json : jsonEncode(json));
      }
      await req.response.close();
    } catch (_) {
      // client đã ngắt (timeout phía app) – bỏ qua
    }
  }
}

class _Route {
  const _Route(this.status, this.json, this.delay);
  final int status;
  final Object? json;
  final Duration delay;
}

/// Một request máy chủ thử đã nhận.
class RecordedRequest {
  const RecordedRequest(this.method, this.path, this.query, this.body, this.headers);
  final String method;
  final String path;
  final Map<String, String> query;
  final String body;
  final HttpHeaders headers;
}

/// Base URL cho test: `API_BASE_URL` (dart-define → API môi trường dev) nếu có, không thì [TestApiServer.baseUrl] của máy chủ đã start.
/// Code app đọc base URL qua đúng đường như bản chạy thật; hàm này chỉ cấp giá trị cho chỗ dựng repository/service trong test.
String resolveApiBaseUrl() {
  const fromEnv = String.fromEnvironment('API_BASE_URL');
  if (fromEnv.isNotEmpty) return fromEnv;
  final server = TestApiServer._current;
  if (server == null) {
    throw StateError('Chưa có API_BASE_URL (dart-define) và chưa gọi TestApiServer.start().');
  }
  return server.baseUrl;
}

/// true khi test đang trỏ tới API thật (API_BASE_URL có giá trị) → test dựa vào [TestApiServer.respond] nên bỏ qua/đổi sang dữ liệu của API dev.
bool get usesRealApi => const String.fromEnvironment('API_BASE_URL').isNotEmpty;

/// `testWidgets` mặc định chặn HttpClient (mọi request trả 400). Gọi trong `setUpAll` của file widget test cần HTTP thật.
void allowRealHttp() => HttpOverrides.global = null;
