---
name: flutter-error-handling
description: Xử lý lỗi Flutter xuyên các lớp – exception có kiểu (AppException), Result/sealed thay cho try-catch rải rác, ánh xạ lỗi data→domain→UI, thông báo theo l10n, bắt lỗi toàn cục (FlutterError.onError, PlatformDispatcher, runZonedGuarded), không nuốt lỗi lập trình. Dùng khi thêm repository/use case/state có thể lỗi, "catch (e) {}", màn trắng/đỏ khi lỗi, lỗi không lên Crashlytics/Sentry.
---

# Flutter error handling

Nguồn: dart.dev/language/error-handling, docs.flutter.dev/testing/errors, kinh nghiệm team; ví dụ ✔ chạy thật Flutter 3.47.8 (2026-11-11).
**Quy tắc số 1: theo kiểu lỗi/Result dự án ĐANG dùng** – đọc dòng `- Xử lý lỗi:` ở `CLAUDE.md` mục "Kiến trúc dự án" (khoá `errors`: result | exception); chưa có thì dò (grep `sealed class .*Exception|Result<|Either<|Failure`) – không thêm cơ chế thứ hai.

## 1. Phân loại (quyết định cách xử lý)
| Loại | Ví dụ | Xử lý |
|---|---|---|
| **Lỗi dự kiến** (môi trường/nghiệp vụ) | mất mạng, 401, 422, hết hàng | Là **giá trị**: `Result.err`/exception có kiểu → UI hiện thông báo + hướng xử lý |
| **Lỗi lập trình** (`Error`) | `StateError`, null check, `RangeError`, assert | **Không bắt để nuốt**; để nổi lên handler toàn cục → báo crash (skill `flutter-crash-analytics` nếu dự án có) |
| **Lỗi framework** | overflow, build exception | `FlutterError.onError`; release: widget lỗi thay `ErrorWidget.builder` thân thiện |

## 2. Quy tắc bắt buộc
| Chủ đề | Quy tắc |
|---|---|
| Kiểu lỗi | Một cây `sealed class AppException` (network, unauthorized, validation(fields), notFound, server, unknown…) – compiler ép xử lý đủ nhánh |
| Ranh giới | Lỗi thô (`SocketException`, `DioException`, `FirebaseException`, `PlatformException`) được **dịch tại tầng data**; domain/UI không import kiểu lỗi của thư viện |
| `Result` | Repository trả `Future<Result<T>>` cho lỗi dự kiến; hoặc ném `AppException` – **chọn một** theo dự án, không trộn trong cùng module |
| `catch` | Bắt theo kiểu (`on AppException`, `on Exception`), **không `catch (e) {}` rỗng**, không bắt `Error`/`Object` trừ ở handler toàn cục (G-014). Bắt lại thì `rethrow`/`Error.throwWithStackTrace` để giữ stack |
| Thông báo | State giữ **kiểu lỗi**, widget map sang chuỗi l10n; không đẩy `e.toString()`/message server thô ra UI (lộ chi tiết, sai ngôn ngữ) |
| Async | `await` trong `try`; `unawaited(...)` chỉ khi có `.catchError`/guard bên trong – future không await mà ném lỗi sẽ chạy tới zone toàn cục |
| Retry | Chỉ lỗi tạm thời + idempotent (skill `flutter-networking`); nút "Thử lại" gọi lại đúng use case |
| Log/báo | Lỗi dự kiến: log mức thấp + breadcrumb; bất ngờ: non-fatal kèm ngữ cảnh. Không log token/PII |
| Đăng xuất | `unauthorized` sau refresh thất bại → luồng logout thống nhất ở một chỗ (không mỗi màn tự xử lý) |
| UI | Mỗi màn tải dữ liệu có đủ 4 trạng thái: loading / lỗi (có retry) / rỗng / dữ liệu |

## 3. Bắt lỗi toàn cục (đặt trong `main()`/bootstrap một lần)
`FlutterError.onError` + `PlatformDispatcher.instance.onError` + `runZonedGuarded`, đều đổ về một `ErrorReporter`
(Crashlytics/Sentry nếu có; chưa có → log). Khởi tạo binding **trong cùng zone** với `runApp` (tránh "Zone mismatch").
Mẫu → [references/patterns.md](references/patterns.md).

## 4. Test
- Mỗi `AppException` có ca ánh xạ từ lỗi thô (dịch ở tầng data) và ca UI hiển thị đúng thông báo.
- Ca bắt buộc: lỗi → state lỗi (không crash); retry thành công; `Error` lập trình **không** bị nuốt (`throwsStateError`).
- Handler toàn cục: inject `ErrorReporter` giả, kích hoạt lỗi, assert `report` được gọi (skill `flutter-testing`).

Liên quan: lỗi HTTP → `flutter-networking`; `FirebaseException` → `flutter-firebase`, `PlatformException` → `flutter-platform-channel` (nếu dự án có các skill đó).

## Xong khi
- [ ] Không còn `catch (e) {}` rỗng/`catch (_)` trong code mới; lỗi thô được dịch ở tầng data.
- [ ] Mỗi màn có đủ loading / lỗi (retry) / rỗng / dữ liệu; thông báo qua l10n, không `e.toString()`.
- [ ] Test: lỗi → state lỗi, retry, và `Error` lập trình không bị nuốt.
