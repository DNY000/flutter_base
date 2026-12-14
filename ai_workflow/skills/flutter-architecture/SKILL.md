---
name: flutter-architecture
description: Chuẩn system design Flutter của team – phân lớp UI/logic/data, cấu trúc thư mục và luật phụ thuộc, chọn thư viện, state, lỗi, DI, lỗi kinh điển (rò rỉ bộ nhớ, vòng đời). Dùng khi thêm feature/màn hình/service/state/dependency, đặt file vào thư mục nào, refactor hoặc review kiến trúc. Cửa vào mọi việc code Flutter; việc chuyên sâu → bản đồ docs/ai/SKILLS.md.
---

# Flutter architecture (team standard)

Nguồn: Flutter official app-architecture recommendations + plugin `dart-flutter` chính thức + kinh nghiệm team.
**Quy tắc số 1: code mới theo pattern ĐANG CÓ của dự án** (CLAUDE.md). Chuẩn dưới đây áp dụng cho code mới
trong phạm vi task, không tự migrate code cũ.

## Bước 0 – Cổng tương thích SDK (áp dụng cho MỌI skill trong kit)
Trước khi viết code mới, đọc `environment: sdk:` trong `pubspec.yaml` và `.fvmrc` (nếu có – bản Flutter dự án ghim; nếu dự án có skill `flutter-fvm` thì theo skill đó).
- Ví dụ code trong kit viết cho **Dart 3** (sealed class, switch expression, pattern matching, records, class modifier như `final class`).
- **Dart < 3** (ràng buộc `sdk` cho phép dưới 3.0.0): KHÔNG dùng các cú pháp Dart 3 trong code mới; dùng cách Dart 2 tương đương –
  `sealed class` → abstract class + các lớp con và xử lý đủ nhánh bằng `is`; switch expression → `switch` statement hoặc `if`/`else`/toán tử `?:`;
  pattern/destructuring → đọc field trực tiếp và ép kiểu sau `is`; record → class `final` nhỏ.
- Không chắc một cú pháp/API có từ phiên bản nào → tra changelog của Dart/Flutter hoặc thử `analyze` trên SDK của dự án; không đoán.
- Cũ hơn nữa (không có null safety) hoặc state/router khác chuẩn dưới đây → vẫn theo quy tắc số 1: code mới theo pattern đang có của dự án.

## Phân lớp (bắt buộc)
| Lớp | Trách nhiệm | Không được |
|---|---|---|
| **View** (widget/screen) | Render state, chuyển sự kiện người dùng lên state | gọi API, parse JSON, logic nghiệp vụ, đọc storage |
| **State** (ChangeNotifier/ViewModel/Cubit…) | State màn hình, xử lý sự kiện, gọi repository/service | import `package:flutter/material.dart` cho logic (trừ ChangeNotifier), giữ `BuildContext` |
| **Repository** | Nguồn sự thật, cache, map API model → domain model, retry | biết về UI |
| **Service** | Bọc 1 nguồn ngoài (HTTP, Hive, SharedPreferences, plugin) – stateless | logic nghiệp vụ |
| **Domain/use case** (tuỳ chọn) | Logic phức tạp dùng chung nhiều màn hình | — |

Luồng dữ liệu một chiều: View → event → State → Repository/Service → State mới → View rebuild.

## Quy tắc cốt lõi
- Model **bất biến**: `final` field + `copyWith`; `fromJson` chịu được field thiếu/null/sai kiểu (không crash cả màn hình vì 1 field).
- State phơi ra dạng chỉ đọc (getter, `List.unmodifiable`); không để widget mutate list của state.
- Mọi thao tác async trong state có 3 trạng thái rõ ràng: loading / data / error (+ empty). Không nuốt lỗi.
- Lỗi: service ném exception có kiểu (network, timeout, unauthorized, server, parse) → state chuyển thành thông báo l10n cho người dùng; log kỹ thuật qua logger của dự án (không `print`).
- Phụ thuộc **inject qua constructor** (hoặc Provider/DI của dự án) để test chạy được đồ thị thật với cấu hình I/O khác (base URL, thư mục tạm). Tránh singleton/static mới.
- Chống double-submit: bỏ qua sự kiện khi đang loading; disable nút.
- Sau `await` trong widget: kiểm tra `if (!context.mounted) return;` trước khi dùng `context`.
- Dispose mọi controller/subscription/timer/listener; state không gọi `notifyListeners` sau dispose. Máy tự bắt phần lớn:
  `dev workflow ui-lint` (LC/PF/AR trên dòng mới – FAIL chặn gate) + leak_tracker trong nightly.
- Không hardcode màu/text style/string: dùng theme/token và l10n của dự án.

## Chi tiết theo chủ đề (đọc khi cần)
- **Đặt file ở đâu, lớp nào được import lớp nào** (feature-first, khi nào cần domain/use case) → [references/folder-structure.md](references/folder-structure.md)
- **Chọn thư viện** (state, DI, mạng, model, router, lưu trữ, ảnh, log, test, lint – dùng khi nào, tránh khi nào) → [references/libraries.md](references/libraries.md)
- **Lỗi kinh điển**: rò rỉ bộ nhớ, vòng đời, state, hiệu năng + luật analyzer nên bật → [references/classic-bugs.md](references/classic-bugs.md)
- State, dữ liệu, lỗi, networking, cache, DI → [references/state-and-data.md](references/state-and-data.md)
- UI, layout, hiệu năng, accessibility, điều hướng → [references/ui-and-performance.md](references/ui-and-performance.md)
- Chuyên sâu: sinh mã (freezed/json/build_runner) → `flutter-codegen` · lỗi xuyên lớp + Result + bắt lỗi toàn cục → `flutter-error-handling` · DI (get_it/injectable/Riverpod), scope phiên → `flutter-di` · bố cục tablet/web → `flutter-adaptive`
- Checklist thiết kế feature mới (dùng cho /analyze-task và plan) → [references/feature-design-checklist.md](references/feature-design-checklist.md)

## Skill chuyên sâu
Bản đồ đầy đủ skill ĐANG cài, nhóm theo việc: `docs/ai/SKILLS.md` (sinh tự động theo module đã bật – mở khi không chắc dùng skill nào).
Hay gặp nhất (skill lõi, luôn có):
- State theo thư viện → `flutter-state-management` · gọi API, lỗi có kiểu, cache → `flutter-networking`
- Chiến lược test, chọn tầng → `flutter-testing` · bảo mật (token, deep link, WebView) → `flutter-security`
- Giật/lag, rebuild, RAM → `flutter-performance` · accessibility → `flutter-accessibility`
- Skill của module tuỳ chọn (Firebase, thanh toán, push/deep link, lưu trữ cục bộ, đa ngôn ngữ, flavor, release, CI…): chỉ dùng nếu dự án có skill đó
  trong danh sách của phiên hoặc trong `docs/ai/SKILLS.md`; không có → module kit đó chưa bật (bảng cuối `docs/ai/SKILLS.md` nói bật thế nào), đừng tự viết lại kiến thức đó.

## Skill chính thức nên dùng kèm (plugin `dart-flutter` – NGOÀI kit)
Chỉ dùng khi tên skill có trong danh sách skill khả dụng của phiên; không có thì các skill trong kit ở trên đã đủ, không đi tìm.
`flutter-apply-architecture-best-practices`, `flutter-build-responsive-layout`, `flutter-fix-layout-issues`,
`flutter-implement-json-serialization`, `flutter-setup-localization`, `flutter-use-http-package`, `dart-fix-runtime-errors`.
