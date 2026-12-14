---
name: flutter-codegen
description: Sinh mã Flutter với build_runner – freezed (class bất biến, union/sealed), json_serializable, injectable, riverpod_generator; chạy build/watch đúng cách, xử lý xung đột "part", file .g.dart/.freezed.dart có commit không, CI kiểm file sinh cập nhật. Dùng khi thêm/sửa model @freezed/@JsonSerializable, lỗi "_$X isn't defined", build_runner treo/xung đột, diff toàn file sinh.
---

# Flutter codegen (build_runner)

Nguồn: pub.dev `build_runner`, `freezed`, `json_serializable`; ví dụ ✔ chạy thật trên Flutter 3.47.8 + freezed 4.x, json_serializable 6.x (2026-11-11).
**Quy tắc số 1: dùng bộ sinh mã dự án ĐANG dùng** – không thêm freezed vào dự án viết tay, không trộn hai kiểu model.

## 1. Nhận diện (làm trước)
Đọc `CLAUDE.md` mục "Kiến trúc dự án" – dòng `- File sinh (codegen):` (dev init / `/project-context` ghi, khoá `codegen_files` trong `devtools.project.json`). Có rồi thì theo đó; chưa có mới dò:
```bash
grep -nE "^\s+(build_runner|freezed|freezed_annotation|json_serializable|json_annotation|injectable_generator|riverpod_generator|drift_dev|retrofit_generator):" pubspec.yaml
git ls-files | grep -cE "\.(g|freezed|config)\.dart$"      # > 0 → file sinh ĐƯỢC commit; = 0 → sinh lúc build/CI
grep -n "generated_code\|\.g\.dart" .gitignore analysis_options.yaml
cat build.yaml 2>/dev/null
```
Lệnh chuẩn của dự án nằm ở dòng `Codegen:` trong `CLAUDE.md`; nếu trống dùng bảng dưới.

## 2. Lệnh (dùng đúng Dart SDK của dự án)
| Việc | Lệnh |
|---|---|
| Sinh một lần | `dart run build_runner build --delete-conflicting-outputs` (dự án có `.fvmrc`: `fvm dart run build_runner build …`) |
| Vừa sửa vừa sinh | `dart run build_runner watch --delete-conflicting-outputs` |
| Sinh trong package con (monorepo) | chạy trong thư mục từng package có `build_runner` (skill `flutter-monorepo` nếu dự án có) |
| Làm sạch khi kẹt | `dart run build_runner clean` rồi build lại |
⚠️ `dart` trong PATH có thể là bản cũ của máy (gặp `Dart SDK 2.19` khi dự án cần `^3.x`, lỗi "version solving failed") → dùng `fvm dart run build_runner build --delete-conflicting-outputs`; không có fvm → báo người dùng chạy bằng Dart trong Flutter SDK (lệnh flutter pub run build_runner, đã chạy thật ✔) vì lệnh đó chưa nằm trong quyền của kit.

## 3. Quy tắc bắt buộc
| Chủ đề | Quy tắc |
|---|---|
| Phiên bản freezed | Hỏi `pubspec.yaml`. freezed ≥3: class thường phải `abstract class X with _$X`, union dùng `sealed class`; mẫu cũ `class X with _$X` lỗi "redirect_to_non_class" |
| `part` | Đúng 2 dòng theo tên file: `part 'x.freezed.dart';` + `part 'x.g.dart';` (chỉ khi có `fromJson`). Sai tên file = `_$X isn't defined` |
| JSON | `@JsonKey(name: 'snake_case')` cho field khác tên; `@Default(...)` thay cho null khi API có thể thiếu field; enum cần `@JsonValue`/`unknownEnumValue` để không crash khi server thêm giá trị mới |
| Union/sealed | Xử lý bằng `switch` biểu thức (Dart 3) – compiler báo thiếu nhánh; không dùng `.map/.when` cũ cho code mới |
| File sinh | Không sửa tay, không review dòng-từng-dòng. Commit hay không **theo dự án** (mục 1); đã commit thì MR phải kèm bản sinh mới |
| Ngày giờ/tiền | `DateTime` mặc định ISO-8601; số tiền dùng `int` đơn vị nhỏ nhất hoặc `Decimal` + converter, không `double` |
| Lớp | Model của tầng data (JSON) ≠ model domain/UI khi hai bên khác hình – ánh xạ rõ ràng (`toDomain()`), không để widget phụ thuộc DTO |
| Hiệu năng build | Giới hạn bằng `build.yaml` (`generate_for: [lib/**]`), tách package sinh mã nặng; `watch` khi dev, `build` khi CI |

## 4. CI và review
- File sinh **không commit**: CI chạy build_runner trước `analyze`/`test`. **Có commit**: thêm bước kiểm
  `build_runner build` rồi `git diff --exit-code` – bắt MR quên sinh lại (skill `flutter-ci-gate` nếu dự án có).
- Diff có hàng trăm dòng `*.g.dart` mà không đổi model → nghi sai phiên bản generator giữa các máy (ghim bản trong `pubspec.lock`, ghi vào fvm).
- Test: model có `fromJson/toJson` cần test round-trip + JSON thiếu field + enum lạ (skill `flutter-testing`).

## 5. Lỗi hay gặp
| Triệu chứng | Nguyên nhân/cách xử |
|---|---|
| `Conflicting outputs` | thêm `--delete-conflicting-outputs` |
| `_$User isn't defined`, `redirect_to_non_class` | chưa chạy build, sai `part`, hoặc cú pháp freezed cũ (mục 3) |
| build_runner chạy rất lâu / treo | file `.dart_tool` hỏng → `clean`; thu hẹp `generate_for` |
| `version solving failed` khi thêm generator | generator ghim `analyzer`/`source_gen` khác bản → nâng cả nhóm cùng lúc (skill `flutter-upgrade`) |
| Sinh ra mà IDE vẫn đỏ | khởi động lại Dart Analysis Server |

Mẫu code đầy đủ (freezed + json, sealed state, converter, enum an toàn, test round-trip, `build.yaml`) →
[references/patterns.md](references/patterns.md). DI sinh mã (injectable) → skill `flutter-di`.

## Xong khi
- [ ] `build_runner build` chạy sạch bằng lệnh dự án; `flutter analyze` không còn lỗi `_$…`/`part`.
- [ ] File sinh theo đúng quy ước commit của dự án (mục 1); không sửa tay file sinh.
- [ ] Model mới có test round-trip + JSON thiếu field (+ enum lạ nếu có enum).
