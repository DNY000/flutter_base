---
name: flutter-forms
description: Form nhập liệu Flutter đúng chuẩn – Form/TextFormField + validate, vòng đời controller/FocusNode, focus và bàn phím, input formatter, số/ngày theo locale, trạng thái submit (chống bấm 2 lần), đưa lỗi server (422, theo field) về đúng ô, a11y cho lỗi. Dùng khi tạo/sửa màn có ô nhập (đăng nhập, hồ sơ, địa chỉ, tạo đơn), bàn phím che ô, submit gửi 2 request, form mất dữ liệu khi back. (Viết test cho form → flutter-testing)
---

# Flutter forms

Nguồn: docs.flutter.dev/cookbook/forms (validation, focus, text field changes), API docs `Form`, `TextFormField`,
`TextInputFormatter`, `AutofillGroup`, `PopScope`; pub.dev `intl`.
**Quy tắc số 1: theo cách dự án ĐANG làm form** – widget ô nhập dùng chung (vd. `AppTextField`), validator dùng chung,
thư viện form nếu có (`reactive_forms`, `flutter_form_builder`, form state trong Bloc/Riverpod). Không thêm thư viện form thứ hai.

## 1. Nhận diện trước
```bash
grep -nE "^\s+(reactive_forms|flutter_form_builder|formz|form_builder_validators|mask_text_input_formatter):" pubspec.yaml
grep -rlnE "class \w*(TextField|Input|FormField)\w* extends" lib | head          # ô nhập dùng chung
grep -rnE "class \w*Validators?\b|String\? validate\w*\(" lib | head               # validator dùng chung
grep -rnE "422|fieldErrors|ValidationException" lib | head                          # lỗi validate từ server
```
Đọc một form mới nhất của dự án (ô nhập, validator, nơi giữ giá trị, cách submit, cách hiện lỗi server) rồi làm giống hệt.

## 2. Quy trình một form
1. **Liệt kê field**: tên, kiểu, bắt buộc?, ràng buộc (độ dài, định dạng, phạm vi), bàn phím, autofill, field nào gửi API (đối chiếu hợp đồng – skill `flutter-networking` §3).
2. **Nơi giữ giá trị**: controller trong `State` của widget form (hoặc state management theo dự án); validator là hàm thuần ở lớp logic → unit test được.
3. **Dựng UI**: `Form` + `GlobalKey<FormState>`, ô nhập dùng chung của dự án, `textInputAction`/focus (§4), label qua l10n.
4. **Submit**: validate → nếu sai, focus ô lỗi đầu tiên → nếu đúng, gọi state; chống double submit (§5).
5. **Lỗi server**: map 422 về field (§6); lỗi chung → snackbar/banner.
6. **Rời màn hình khi có thay đổi chưa lưu**: `PopScope` hỏi xác nhận (skill `flutter-navigation` §6).
7. **Test** (§9).

## 3. Validate
| Khi nào hiện lỗi | Dùng |
|---|---|
| Sau lần submit đầu (mặc định an toàn) | `autovalidateMode: AutovalidateMode.disabled` rồi gọi `validate()` khi submit; sau đó chuyển sang `onUserInteraction` |
| Ngay khi người dùng sửa ô | `AutovalidateMode.onUserInteraction` trên `Form`/ô |
| Không bao giờ | `AutovalidateMode.always` từ đầu – form trống đã đỏ lòm |
❌ Chuỗi lỗi hardcode · ❌ validate chỉ ở UI mà server không kiểm · ❌ regex email quá chặt. Validator thuần mẫu ✔ → references.

## 4. Controller, focus, bàn phím
- `TextEditingController`/`FocusNode` tạo trong `initState` (hoặc field `late final`), **dispose trong `dispose()`** – leak_tracker và ui-lint LC bắt.
  Không tạo controller trong `build()`.
- Ô giữa form: `textInputAction: TextInputAction.next` + `onFieldSubmitted: (_) => _passwordFocus.requestFocus()`; ô cuối: `TextInputAction.done` → submit.
- Ẩn bàn phím khi chạm ra ngoài: `onTapOutside: (_) => FocusScope.of(context).unfocus()` (hoặc cách dự án đang dùng).
- Bàn phím đúng loại: `TextInputType.emailAddress`, `.phone`, `.numberWithOptions(decimal: true)`; mật khẩu `obscureText: true`, `enableSuggestions: false`, `autocorrect: false`.
- Autofill: bọc `AutofillGroup`, `autofillHints: const [AutofillHints.email]`, `[AutofillHints.password]` / `newPassword`.
- Bàn phím che ô: `Scaffold` để `resizeToAvoidBottomInset` mặc định + nội dung trong `SingleChildScrollView`/`ListView`.

## 5. Submit: chống bấm 2 lần, loading
Nút: `onPressed: state.isSubmitting ? null : _submit`; `_submit` = unfocus → `validate()` → gọi state. Trong state `if (state.isSubmitting) return;` ở đầu `submit()`; thành công → điều hướng/snackbar trong listener; không xoá dữ liệu khi lỗi. Mẫu code → references.

## 6. Lỗi validate từ server (422)
Client ném `ValidationException` có `fieldErrors: Map<String, String>` (skill `flutter-networking`). State giữ map đó; ô hiện lỗi server
cho tới khi người dùng sửa ô. Mẫu đầy đủ (map tên field API → field UI, xoá lỗi khi sửa, lỗi không thuộc field nào) →
[references/form-patterns.md](references/form-patterns.md).
- Tên field API (`phone_number`) ≠ tên field UI → bảng map rõ ràng một chỗ; field lạ → hiện ở lỗi chung, không nuốt.
- Thông báo từ server: chỉ hiện nguyên văn khi backend trả theo locale; không thì map mã lỗi → l10n.

## 7. Số, ngày theo locale & formatter
- Parse số bằng `NumberFormat.decimalPattern(locale).parse(text)` trong `try` (`double.tryParse('1,5')` trả `null` ở locale dấu phẩy); ngày chọn bằng `showDatePicker`, gửi API theo hợp đồng (ISO-8601).
- Formatter chỉ hỗ trợ nhập – vẫn validate. Ô OTP/PIN, mask, dropdown tìm kiếm → skill `flutter-widget-packages`; không tự dựng OTP bằng nhiều `TextField`. Chi tiết → references.

## 8. Accessibility
- Mỗi ô có `labelText` (không chỉ `hintText` – hint biến mất khi gõ, screen reader đọc kém).
- Lỗi hiện qua `errorText`/validator của `InputDecoration` → screen reader đọc kèm ô. Sau submit lỗi: focus ô lỗi đầu tiên.
- Không chỉ dùng màu đỏ để báo lỗi; vùng chạm nút ≥ 48dp; chữ lớn 200% không vỡ form. Skill `flutter-accessibility`.

## 9. Kiểm chứng
- Unit: từng validator (rỗng, khoảng trắng, sai định dạng, biên độ dài); state submit (đang gửi bỏ qua lần 2, 422 → fieldErrors, lỗi mạng).
- Widget (repository THẬT + `TestApiServer`, `flutter-testing` → `references/rule-real-stack.md`): nhập sai → submit → thấy lỗi đúng ô, `server.requests` rỗng; nhập đúng → server nhận đúng body (`server.requests`); bấm 2 lần nhanh → chỉ 1 request;
  422 (`respond(..., status: 422, json: {…})`) → lỗi dưới đúng ô, sửa ô → lỗi mất; `TextInputAction.next` chuyển focus (`tester.testTextInput.receiveAction(TextInputAction.next)`).
- Mẫu test → references. Lệnh: `flutter test`, `flutter analyze`.

## 10. Lỗi kinh điển
Controller trong `build()`, `GlobalKey` dùng chung, quên `trim()`, gửi số theo locale, lỗi server không biến mất khi sửa ô, `context` sau `await` không kiểm `mounted` → danh sách đầy đủ trong references.

## 11. Trong dev auto (không có người)
Quy tắc validate không có trong AC/spec/Figma (độ dài, định dạng số điện thoại) → lấy theo backend (DTO/Swagger) nếu đọc được, ghi RULINGS.md;
không có nguồn nào và quy tắc ảnh hưởng dữ liệu → BLOCKED `requirements`. Không biết định dạng lỗi 422 của API → BLOCKED `api`.

## Việc → đọc file nào
| Việc | Đọc |
|---|---|
| State form + map lỗi 422, ô kết hợp lỗi client/server | [references/form-patterns.md](references/form-patterns.md) |
| Validator mẫu ✔, nút submit, controller lifecycle, parse số locale, widget test | cùng file |
| Số/ngày/formatter chi tiết, lỗi kinh điển | cùng file, cuối trang |

## Xong khi
- [ ] Dùng ô nhập/validator dùng chung của dự án; mọi text qua l10n
- [ ] Controller/FocusNode tạo một lần và dispose
- [ ] textInputAction, bàn phím, autofill, ẩn bàn phím đúng
- [ ] Validate client + map lỗi 422 về đúng ô; lỗi chung có chỗ hiện
- [ ] Nút submit disable khi đang gửi; state chặn lần gửi thứ 2
- [ ] Số/ngày parse và hiển thị theo locale, gửi API theo hợp đồng
- [ ] Label + lỗi đọc được bằng screen reader; focus ô lỗi đầu tiên
- [ ] Unit test validator + widget test các nhánh trên
