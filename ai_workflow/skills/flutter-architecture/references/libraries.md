# Chọn thư viện – dùng gì, khi nào

**Quy tắc số 1: dự án đã dùng thư viện nào cho việc đó → dùng đúng thư viện đó** (xem `CLAUDE.md` mục "Kiến trúc dự án" + bản đồ module `docs/ai/memory/modules/` (`dev memory search --type module`) và `pubspec.yaml`).
Không thêm thư viện thứ hai cùng việc (2 state management, 2 HTTP client, 2 thư viện mock). Bảng dưới dùng khi dự án CHƯA có
thư viện cho nhu cầu đó, hoặc khi dựng dự án mới.

Trước khi thêm package mới (kể cả trong bảng): mở pub.dev kiểm tra **lần phát hành gần nhất ≤ ~12 tháng, hỗ trợ Dart 3 /
null-safety, publisher, issue mở**, và hỏi người dùng nếu task không yêu cầu thêm dependency (dev auto: ghi vào RULINGS.md).
Package nhỏ làm được bằng ~30 dòng code → tự viết, không thêm dependency.

## State management
| Lựa chọn | Dùng khi | Tránh khi |
|---|---|---|
| `flutter_bloc` (Cubit) | Team lớn / nhiều người, muốn cấu trúc ép buộc, state rõ ràng, dễ review; Cubit cho đa số màn hình | Prototype rất nhỏ |
| `flutter_bloc` (Bloc + event) | Luồng có nhiều sự kiện, cần `transformer` (debounce, droppable, restartable), cần audit sự kiện | Màn hình CRUD đơn giản (Cubit đủ) |
| `riverpod` (+ `riverpod_generator`) | Dự án mới, muốn DI + cache async + không phụ thuộc `BuildContext`; nhiều state dẫn xuất | Team chưa quen, cần quy ước sự kiện chặt |
| `provider` + `ChangeNotifier` | Dự án cũ đang dùng, app nhỏ | Dự án mới cỡ vừa trở lên |
| `ValueNotifier` / `setState` | State cục bộ 1 widget (mở/đóng, tab đang chọn) | State dùng chung nhiều màn |
| ~~GetX~~ | Không dùng cho dự án mới (trộn router/DI/state, khó test, phụ thuộc toàn cục) | — |
Chi tiết từng thư viện: skill `flutter-state-management`.

## DI (inject phụ thuộc)
| Lựa chọn | Dùng khi |
|---|---|
| Constructor injection thuần | Luôn ưu tiên – cấu hình ranh giới I/O dễ nhất |
| Riverpod provider | Dự án dùng Riverpod (không cần thêm get_it) |
| `get_it` (+ `injectable` nếu > ~30 đăng ký) | Dự án Bloc/Provider cần service locator; chỉ gọi `getIt` ở composition root (main/router), không gọi rải rác trong widget |

## Mạng
| Lựa chọn | Dùng khi | Ghi chú |
|---|---|---|
| `dio` | Cần interceptor (token, refresh, log, retry), upload tiến độ, cancel token | Mặc định cho app gọi API thật |
| `retrofit` (+ dio) | Nhiều endpoint REST, muốn sinh client từ khai báo | Cần build_runner |
| `http` | Vài request đơn giản, package/thư viện nhỏ | Tự làm interceptor |
| `graphql_flutter` / `ferry` | Backend GraphQL | — |
| `web_socket_channel` | Realtime tự viết | Có reconnect + cancel khi dispose |
Chi tiết: skill `flutter-networking`.

## Model, JSON, bất biến
| Lựa chọn | Dùng khi |
|---|---|
| `freezed` + `json_serializable` | Model/state có `copyWith`, `==`, union (loading/data/error), JSON – dự án vừa/lớn |
| `json_serializable` + `equatable` | Chỉ cần JSON + so sánh, không cần union |
| Viết tay `fromJson`/`copyWith` | Ít model, không muốn build_runner |
Không dùng `dynamic` map đi xuyên các lớp – parse thành model ngay ở lớp data.

## Điều hướng
| Lựa chọn | Dùng khi |
|---|---|
| `go_router` | Mặc định: deep link, web URL, redirect theo đăng nhập, ShellRoute cho bottom nav (package của team Flutter) |
| `auto_route` | Dự án đang dùng / muốn route sinh code có kiểu |
| `Navigator` thuần | App vài màn, không deep link |

## Lưu trữ cục bộ
| Lựa chọn | Dùng khi | Tránh |
|---|---|---|
| `shared_preferences` (API `SharedPreferencesAsync` / `WithCache`) | Cờ, cài đặt nhỏ | Dữ liệu lớn, dữ liệu nhạy cảm |
| `flutter_secure_storage` | Token, khoá, dữ liệu nhạy cảm (Keychain/Keystore) | Dữ liệu lớn |
| `drift` | Dữ liệu quan hệ, truy vấn, migration, offline-first, stream query | — |
| `hive_ce` | Key-value/object nhanh, không cần truy vấn phức tạp | `hive` gốc (đã ngừng cập nhật từ 2022) |
| `isar_community` / `objectbox` | Object DB, truy vấn nhanh | `isar` gốc (ngừng phát hành) – chỉ giữ nếu dự án đang dùng |
Bảo mật lưu trữ: skill `flutter-security`.

## Ảnh, UI
| Lựa chọn | Dùng khi |
|---|---|
| `cached_network_image` | Ảnh mạng hiển thị lặp lại (list, avatar) – luôn đặt `memCacheWidth/Height` (ui-lint PF005) |
| `flutter_svg` | Icon/minh hoạ vector |
| `shimmer` / skeleton tự viết | Trạng thái loading của list/card |
| `lottie` / `rive` | Animation do designer làm – skill `flutter-animation` (nếu dự án có) |

## Log, lỗi, theo dõi
| Lựa chọn | Dùng khi |
|---|---|
| `logger` / `talker` | Log có mức, tắt ở release; không `print` (lint `avoid_print`) |
| `firebase_crashlytics` / `sentry_flutter` | Crash + lỗi không bắt được ở production – skill `flutter-crash-analytics` (nếu dự án có) |

## Xử lý lỗi kiểu hàm
| Lựa chọn | Dùng khi |
|---|---|
| Exception có kiểu + sealed class `Result` tự viết | Mặc định – đủ cho đa số dự án, không thêm dependency |
| `fpdart` (`Either`, `TaskEither`) | Team đã quen lập trình hàm, dự án đang dùng |

## Test
| Lựa chọn | Dùng khi |
|---|---|
| `mocktail` | KHÔNG còn mặc định; chỉ cho đối tượng package ngoài ở ranh giới I/O, ghi lý do (`flutter-testing`) – cấm cho lớp trong `lib/` |
| `bloc_test` | Khung chạy `blocTest` (không dùng `MockCubit`/`whenListen`) |
| `alchemist` | Golden test ổn định giữa macOS/Linux – `flutter-testing/references/tool-golden-alchemist.md` |
| `leak_tracker_flutter_testing` | Bắt controller/notifier không dispose trong widget test (nightly) |
| `integration_test` (SDK) | Luồng Flutter nhiều màn, app thật + API dev |
| Maestro / `patrol` | E2E có dialog native; Maestro đã tích hợp `dev e2e` |

## Lint
| Lựa chọn | Dùng khi |
|---|---|
| `very_good_analysis` | Dự án mới – đã gồm `cancel_subscriptions`, `close_sinks`, `unawaited_futures`, `prefer_const_constructors` |
| `flutter_lints` + luật bổ sung ở `classic-bugs.md` | Dự án đang dùng flutter_lints (mặc định khi tạo dự án Flutter) |
