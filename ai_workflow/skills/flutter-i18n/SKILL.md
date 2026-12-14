---
name: flutter-i18n
description: Đa ngôn ngữ (i18n/l10n) cho Flutter theo cơ chế dự án đang dùng (gen-l10n ARB, easy_localization, flutter_translate, GetX) – placeholder, số nhiều, định dạng ngày/số/tiền theo locale, RTL, text dài; kèm script kiểm key thiếu/thừa/lệch placeholder. Dùng khi thêm/sửa text hiển thị, thêm ngôn ngữ, app hiện nguyên key thay vì text, đổi ngôn ngữ mà màn không đổi, review string hardcode trong diff.
allowed-tools: Read, Grep, Glob, Edit, Write, Bash(python3 .claude/skills/flutter-i18n/scripts/check_l10n_keys.py *), Bash(fvm flutter gen-l10n *), Bash(flutter gen-l10n *), Bash(git diff *)
---

# Flutter i18n / l10n

Nguồn: docs.flutter.dev/ui/accessibility-and-internationalization/internationalization, package intl, tài liệu từng package.
**Quy tắc số 1: dùng đúng cơ chế dự án ĐANG dùng** – không thêm package l10n thứ hai. Recipe riêng của dự án (nếu có) trong
memory: `dev memory search "thêm string đa ngôn ngữ"`.

## 1. Nhận diện cơ chế (làm trước tiên)
```bash
grep -nE "flutter_localizations|easy_localization|flutter_translate|^\s+get:|intl:|generate: true" pubspec.yaml
ls l10n.yaml lib/l10n assets/langs assets/translations assets/i18n 2>/dev/null
```
| Dấu hiệu | Cơ chế | Dùng trong code | Thêm key |
|---|---|---|---|
| `l10n.yaml`, `generate: true`, `*.arb` | gen-l10n (chính thức) | `AppLocalizations.of(context)!.keyName` (hoặc extension `context.l10n.keyName`) | thêm vào **template ARB** + mọi ARB khác, rồi `fvm flutter gen-l10n` (hoặc build) |
| `easy_localization` | JSON/YAML trong `assets/translations` | `'key'.tr()`, `tr('key', args: [...])`, `namedArgs: {...}`, `'key'.plural(n)` | thêm vào **mọi** file locale; key lồng `a.b.c` được |
| `flutter_translate` | JSON trong `assets/i18n` | `translate('key', args: {...})`, `translatePlural('key', n)` | mọi file locale |
| `get` (GetX) | Map `Translations` trong code | `'key'.tr`, `'key'.trParams({...})`, `'key'.trPlural(...)` | mọi map locale |

Dự án có extension riêng (vd. `lib/common/extensions/*locali*`) → dùng extension đó, đọc nó trước.

## 2. Quy tắc bắt buộc
- **Không hardcode** text hiển thị cho người dùng (Text, hint, label, title, snackbar, dialog, Semantics label, thông báo lỗi).
  Ngoại lệ: log kỹ thuật, key analytics, giá trị gửi API.
- Thêm key vào **TẤT CẢ** file ngôn ngữ trong cùng commit. Chưa có bản dịch → ghi bản tiếng Anh + báo trong báo cáo
  ("cần dịch sv: keyA, keyB"), không để thiếu key (thiếu → hiện nguyên key hoặc fallback sai).
- Tên key: theo convention đang có (camelCase hoặc `screen.section.item`); có nghĩa, không `text1`, `label2`.
  Không tái dùng 1 key cho 2 ngữ cảnh khác nghĩa chỉ vì tiếng Anh trùng chữ.
- **Không nối chuỗi** để tạo câu (`'hello'.tr() + name`) – trật tự từ khác nhau giữa ngôn ngữ. Dùng placeholder.
- **Số nhiều** dùng cơ chế plural (ICU `{count, plural, =0{...} =1{...} other{...}}` / `.plural()`), không `n == 1 ? a : b`.
- Gọi hàm dịch **trong `build()`** (hoặc nơi có context đang theo dõi locale). Chuỗi dịch lưu vào field/`static final`/
  biến toàn cục sẽ KHÔNG đổi khi người dùng đổi ngôn ngữ.
- Chuỗi từ server (thông báo lỗi) → map theo mã lỗi sang key l10n; chỉ hiển thị message server khi backend đã trả theo locale.

## 3. Ngày, giờ, số, tiền, bố cục
Luôn truyền **locale** cho `DateFormat`/`NumberFormat` (không locale → tên thứ/tháng không dịch); ngoài cây widget phải `initializeDateFormatting`
(intl 0.20 ném lỗi nếu chưa nạp). Bản dịch dài hơn 30–40% → không cố định width; RTL dùng `start/end`. Chi tiết + ví dụ ✔ → [references/patterns.md](references/patterns.md) §2–3.

## 4. Kiểm tra (bắt buộc trước khi báo xong)
```bash
python3 .claude/skills/flutter-i18n/scripts/check_l10n_keys.py            # tự tìm thư mục file dịch
python3 .claude/skills/flutter-i18n/scripts/check_l10n_keys.py --dir assets/langs --base en
```
Script báo: key thiếu ở ngôn ngữ nào, key thừa, giá trị rỗng, placeholder lệch, key dùng trong `lib/` nhưng không có trong
file gốc. Thoát mã 1 nếu có lỗi. Key động (`'status_$x'.tr()`) script không thấy → tự kiểm tra tay.
gen-l10n: chạy `flutter gen-l10n` (hoặc `fvm flutter gen-l10n`) sau khi sửa ARB, rồi `flutter analyze`.

## 5. Việc → đọc file nào
| Việc | Đọc |
|---|---|
| ARB mẫu có placeholder/số nhiều, cấu hình `l10n.yaml`, getter nullable | [references/patterns.md](references/patterns.md) §1 |
| Ngày/số/tiền theo locale, `initializeDateFormatting` | [references/patterns.md](references/patterns.md) §2 |
| Bản dịch dài, RTL | [references/patterns.md](references/patterns.md) §3 |
| Quét hardcode trong diff, test có locale | [references/patterns.md](references/patterns.md) §4–5 |

## Xong khi
- [ ] Không còn text hiển thị hardcode trong diff; key mới có ở TẤT CẢ file ngôn ngữ (thiếu bản dịch → ghi "cần dịch").
- [ ] `check_l10n_keys.py` thoát mã 0 (hoặc gen-l10n + `flutter analyze` sạch); không nối chuỗi, số nhiều dùng ICU.
- [ ] Ngày/số/tiền có locale; đổi ngôn ngữ thì màn đã sửa đổi theo (không lưu chuỗi dịch vào field/static).
