# Flutter i18n – ARB mẫu, ngày/số/tiền, bố cục, test

Ví dụ ✔ = đã chạy `flutter gen-l10n` + `flutter analyze` + `flutter test` trên Flutter 3.47.8, intl 0.20 (2026-11-11). ◻ = chưa chạy.

## 1. gen-l10n: ARB mẫu có placeholder + số nhiều ✔
`l10n.yaml` (tối thiểu) – `arb-dir: lib/l10n`, `template-arb-file: app_en.arb`, `output-localization-file: app_localizations.dart`;
`pubspec.yaml` cần `flutter: generate: true`, dependency `flutter_localizations` (sdk: flutter) và `intl`.
```json
{
  "@@locale": "en",
  "addToCart": "Add to cart",
  "itemsCount": "{count, plural, =0{No items} =1{1 item} other{{count} items}}",
  "@itemsCount": { "placeholders": { "count": { "type": "int" } } },
  "greeting": "Hello, {name}",
  "@greeting": { "placeholders": { "name": { "type": "String" } } }
}
```
Bản `app_vi.arb` có cùng key và cùng placeholder (tiếng Việt không phân biệt số ít/nhiều: `=0{…} other{{count} mục}`).
Sau khi sửa ARB chạy `flutter gen-l10n` (hoặc `fvm flutter gen-l10n`).
Mặc định getter **nullable**: dùng `AppLocalizations.of(context)!` (hoặc `nullable-getter: false` trong `l10n.yaml`).
Dùng: `l10n.itemsCount(5)`, `l10n.greeting('An')`.

## 2. Ngày, giờ, số, tiền (intl) ✔
```dart
await initializeDateFormatting('vi');                       // import 'package:intl/date_symbol_data_local.dart'
DateFormat.yMMMd('vi').format(DateTime(2026, 11, 11));      // '11 thg 11, 2026'
NumberFormat.decimalPattern('de').format(1234567.5);        // '1.234.567,5'
NumberFormat.simpleCurrency(locale: 'en', name: 'EUR').format(12.5);   // '€12.50'
```
- Chưa gọi `initializeDateFormatting` mà dùng `DateFormat(..., 'vi')` ngoài cây widget → intl 0.20 **ném lỗi** (✔ đã thấy) – nhớ nạp trong `main()`/test.
- Không truyền locale → theo `Intl.defaultLocale` (thường en) → tên thứ/tháng không dịch. Ưu tiên skeleton (`yMMMd`, `MMMEd`) thay vì pattern cố định.
- Locale lấy từ cơ chế l10n (`Localizations.localeOf(context).toLanguageTag()`, `context.locale.toString()` với easy_localization).
- Đơn vị (kg/lb, km/mi) là cài đặt người dùng, không suy từ ngôn ngữ. Múi giờ: lưu/gửi UTC, đổi sang local khi hiển thị.

## 3. Bố cục chịu được bản dịch
- Bản dịch dài hơn tiếng Anh 30–40% (sv, de, fi…) → không cố định width cho Text; `Flexible`/`Expanded`, `maxLines` + ellipsis hoặc cho xuống dòng; nút có thể giãn.
- RTL (ar, he, fa) nếu dự án hỗ trợ: `EdgeInsetsDirectional`, `AlignmentDirectional`, `start/end` thay `left/right`, icon mũi tên dùng `Directionality`/`matchTextDirection: true`.
- Kiểm tra màn hình với ngôn ngữ dài nhất + text scale 1.5 (skill `flutter-accessibility` nếu dự án có).

## 4. Hardcode trong diff ◻
```bash
git diff "$(git merge-base HEAD origin/${TARGET_BRANCH:-develop})" -- 'lib/**.dart' | grep -nE "^\+.*(Text|hintText|labelText|title|tooltip|semanticLabel)\s*[:(]\s*['\"][A-Za-z]"
```
(`TARGET_BRANCH` trong `.devtools.env`.) Thủ công: đổi ngôn ngữ trong app → mở màn hình đã sửa, xem không còn key thô/text tiếng Anh sót.

## 5. Test
Widget test bọc đúng delegate của dự án. gen-l10n ✔:
```dart
MaterialApp(
  locale: const Locale('vi'),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: ...,
)
```
Lấy chuỗi đã dịch trong test ✔: `AppLocalizations.of(context)!` trong `Builder`, rồi `expect(l.itemsCount(0), 'Không có mục')`, `expect(l.itemsCount(5), '5 mục')`.
easy_localization ◻: `EasyLocalization` + `await EasyLocalization.ensureInitialized()` và asset loader test.
Assert theo key/kết quả đã dịch, không assert chuỗi tiếng Anh cứng nếu test chạy nhiều locale.
