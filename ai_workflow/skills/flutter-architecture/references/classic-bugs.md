# Lỗi kinh điển Flutter: vòng đời, rò rỉ bộ nhớ, state, hiệu năng

Dùng khi: viết code (tự rà trước commit), review (agent code-reviewer), sửa bug. Cột **Bắt bằng** cho biết lỗi nào máy tự bắt –
phần còn lại phải đọc code.

## 1. Vòng đời & rò rỉ bộ nhớ
| Lỗi | Hậu quả | Sửa | Bắt bằng |
|---|---|---|---|
| `TextEditingController`/`AnimationController`/`ScrollController`/`FocusNode`/`StreamController`/`ValueNotifier` không `dispose()`/`close()` | Rò rỉ, listener chạy sau khi màn đóng | Tạo ở field/`initState`, giải phóng trong `dispose()` trước `super.dispose()` | ui-lint LC001, `close_sinks`, leak_tracker |
| Tạo controller / `GlobalKey` / `Future` trong `build()` | Mỗi rebuild tạo mới: mất text, vị trí cuộn, focus, form reset, gọi API lặp | Tạo trong `initState`/state; StatelessWidget cần controller → chuyển StatefulWidget | LC005, PF001 |
| `stream.listen` / `Timer` không `cancel()` | Callback chạy sau dispose → `setState() called after dispose()` | Giữ `StreamSubscription`/`Timer`, `cancel()` trong `dispose()`/`close()` | LC002, LC003, `cancel_subscriptions` |
| `addListener` không `removeListener` | Listener giữ widget đã chết | Gỡ trong `dispose()`; `didUpdateWidget` khi object đổi | LC004 |
| Dùng `context` / `setState` sau `await` | Crash/điều hướng sai khi màn đã đóng | `if (!context.mounted) return;` (State: `if (!mounted) return;`) | `use_build_context_synchronously` |
| `notifyListeners`/`emit` sau khi đã dispose/close | Exception "used after being disposed" / "Cannot emit new states after calling close" | Kiểm tra cờ `_disposed` / `isClosed` sau await | đọc code |
| Closure giữ `BuildContext`/State trong singleton, cache tĩnh, stream toàn cục | Cả cây widget không được GC | Không lưu context/State ra ngoài widget; dùng callback/stream của state | leak_tracker (notGCed), đọc code |
| Ảnh lớn không resize | RAM tăng vọt, OOM trên máy yếu | `cacheWidth`/`memCacheWidth` theo kích thước hiển thị × DPR | PF005 |

## 2. State
| Lỗi | Hậu quả | Sửa | Bắt bằng |
|---|---|---|---|
| Mutate list/map của state rồi `notifyListeners`/`emit` cùng instance | UI không rebuild (Equatable/`==` thấy bằng nhau) hoặc rebuild sai | State bất biến: `copyWith(items: [...items, x])` | đọc code, unit test |
| Request cũ trả về sau request mới (search, đổi tab, pull-to-refresh) | Hiển thị dữ liệu cũ | Bỏ kết quả của request không còn mới nhất (token/id), Bloc `restartable()` | unit test có delay |
| Bấm nút 2 lần | Gửi đơn/thanh toán 2 lần | Bỏ qua khi đang loading, disable nút | widget test tap 2 lần |
| Thiếu trạng thái empty/error/retry | Màn trắng / spinner mãi | 4 trạng thái: loading / data / empty / error (+ retry) | widget test từng trạng thái |
| State không reset khi logout/đổi tài khoản | Lộ dữ liệu người trước | Scope state theo phiên; xoá cache/singleton khi logout | đọc code |
| Side effect trong `build()` (gọi API, navigate, showDialog) | Gọi lặp mỗi rebuild | `BlocListener`/`ref.listen`/`addPostFrameCallback` một lần | đọc code |
| `context.watch`/`ref.watch` trong callback (`onPressed`) | Lỗi hoặc đăng ký lắng nghe sai chỗ | Callback dùng `read` | analyzer của thư viện, đọc code |
| Lắng nghe cả state lớn ở widget gốc màn hình | Cả màn rebuild khi 1 field đổi | `select`/`BlocSelector`/`buildWhen`/`Consumer` thấp nhất | DevTools rebuild count |

## 3. Hiệu năng
| Lỗi | Sửa | Bắt bằng |
|---|---|---|
| `ListView(children: list.map…)` với list động/dài | `ListView.builder`/`separated`, `itemExtent` khi cao cố định | PF004 |
| `shrinkWrap: true` / `ListView` lồng trong `Column`+`SingleChildScrollView` | `CustomScrollView` + `SliverList`/`SliverToBoxAdapter` | PF003 |
| `MediaQuery.of(context).size` | `MediaQuery.sizeOf(context)` (paddingOf, viewInsetsOf…) | PF002 |
| Thiếu `const` constructor | Thêm `const` – widget không dựng lại | `prefer_const_constructors` |
| Parse JSON lớn / mã hoá / xử lý ảnh trên UI isolate | `compute()` / `Isolate.run()` | DevTools (UI thread jank) |
| `Opacity`/`ClipRRect`/`BackdropFilter`/shadow trong animation, list dài | `FadeTransition`/`AnimatedOpacity`, màu có alpha, `RepaintBoundary` quanh vùng động | PF007 (Opacity), PF008 (ShaderMask/BackdropFilter/ColorFiltered), DevTools raster |
| `SvgPicture.asset/network/string` với icon có `<mask>`/`clip-path`, lặp trong list | Biên dịch lúc build: `vector_graphics_compiler` + `SvgPicture(AssetBytesLoader(...))`; icon nhỏ dùng PNG/WebP (skill `flutter-performance`, G-018) | PF006 |
| `DecorationImage(colorFilter: …)`, nhất là kèm `ImageRepeat.repeat` | Bake màu vào asset, không áp filter lúc chạy (G-020) | PF009 |
| `ThemeData` không có `pageTransitionsTheme` (Android mặc định fade cả hai trang full-screen) | `PageTransitionsTheme(builders: {TargetPlatform.android: CupertinoPageTransitionsBuilder()})` (G-019) | PF010 (báo, không chặn) |
| `Key` sai trong list có thể đổi thứ tự | `ValueKey(item.id)` | đọc code |
| `FutureBuilder(future: api())` | Tạo Future 1 lần ở `initState`/state | PF001 |
Đo và sửa có số liệu: skill `flutter-performance` (playbook theo triệu chứng).

## 4. analysis_options.yaml khuyến nghị
`flutter_lints` (mặc định khi tạo dự án Flutter) **không** bật các luật bắt rò rỉ/async dưới đây; `very_good_analysis` có đủ.
Doctor của dev-tools và `dev check` báo khi thiếu.
```yaml
include: package:flutter_lints/flutter.yaml
analyzer:
  errors:                           # mặc định là info → `flutter analyze --no-fatal-infos` (gate) KHÔNG chặn
    cancel_subscriptions: warning
    close_sinks: warning
linter:
  rules:
    - cancel_subscriptions          # StreamSubscription không cancel
    - close_sinks                   # StreamController/Sink không close
    - unawaited_futures             # Future bị bỏ quên → lỗi bị nuốt (dùng unawaited() khi cố ý)
    - use_build_context_synchronously
    - prefer_const_constructors
    - avoid_print
```
Đã thử: không có `analyzer.errors`, subscription/stream quên đóng chỉ là `info` và gate vẫn xanh; có thì gate đỏ.
Bật luật mới trên dự án cũ có thể ra nhiều cảnh báo cũ: bật `linter.rules` trước (info), nâng lên warning khi đã sửa
hết chỗ cũ – không tắt luật.
