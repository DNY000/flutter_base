# Form – mẫu chi tiết

Nguồn: docs.flutter.dev/cookbook/forms, API docs `FormField`, `TextFormField`, `InputDecoration`. Mẫu dưới dùng Cubit cho gọn –
dự án dùng Provider/Riverpod thì giữ cùng ý (state bất biến, side effect trong listener) theo skill `flutter-state-management`.

## State form + lỗi server
```dart
@immutable
class ProfileFormState {
  const ProfileFormState({this.isSubmitting = false, this.fieldErrors = const {}, this.generalError});
  final bool isSubmitting;
  final Map<ProfileField, String> fieldErrors;   // lỗi server theo field UI
  final String? generalError;                    // lỗi không gắn được field nào
  // copyWith …
}

enum ProfileField { name, phone, email }

/// Bảng map tên field API → field UI: MỘT chỗ.
const _apiFieldMap = {'full_name': ProfileField.name, 'phone_number': ProfileField.phone, 'email': ProfileField.email};

class ProfileFormCubit extends Cubit<ProfileFormState> {
  ProfileFormCubit(this._repo) : super(const ProfileFormState());
  final ProfileRepository _repo;

  Future<void> submit({required String name, required String phone, required String email}) async {
    if (state.isSubmitting) return;                                   // chặn lần 2
    emit(state.copyWith(isSubmitting: true, fieldErrors: const {}, generalError: null));
    try {
      await _repo.updateProfile(name: name, phone: phone, email: email);
      emit(state.copyWith(isSubmitting: false));
      // báo thành công qua state/event để listener điều hướng
    } on ValidationException catch (e) {
      final mapped = <ProfileField, String>{};
      final unknown = <String>[];
      e.fieldErrors.forEach((apiField, message) {
        final f = _apiFieldMap[apiField];
        f == null ? unknown.add(message) : mapped[f] = message;
      });
      emit(state.copyWith(isSubmitting: false, fieldErrors: mapped, generalError: unknown.isEmpty ? null : unknown.join('\n')));
    } on AppException catch (e) {
      emit(state.copyWith(isSubmitting: false, generalError: e.userMessageKey));   // map sang l10n ở UI
    }
  }

  void fieldEdited(ProfileField f) {                                   // người dùng sửa ô → bỏ lỗi server của ô đó
    if (!state.fieldErrors.containsKey(f)) return;
    emit(state.copyWith(fieldErrors: Map.of(state.fieldErrors)..remove(f)));
  }
}
```

## Ô nhập kết hợp lỗi client + lỗi server
```dart
TextFormField(
  controller: _phone,
  focusNode: _phoneFocus,
  keyboardType: TextInputType.phone,
  textInputAction: TextInputAction.next,
  autofillHints: const [AutofillHints.telephoneNumber],
  decoration: InputDecoration(labelText: l10n.phoneLabel),
  onChanged: (_) => cubit.fieldEdited(ProfileField.phone),
  // lỗi server ưu tiên; không có thì validate client
  validator: (v) => state.fieldErrors[ProfileField.phone] ?? validatePhone(v, l10n),
  onFieldSubmitted: (_) => _emailFocus.requestFocus(),
)
```
Sau khi state có `fieldErrors` mới (trong listener): gọi `_formKey.currentState!.validate()` để ô hiện lỗi server, rồi focus ô lỗi đầu tiên.
Cách thay thế khi dự án không dùng `Form`: `InputDecoration(errorText: state.fieldErrors[ProfileField.phone])` trên `TextField`.

## Controller lifecycle
```dart
class _ProfileFormState extends State<ProfileForm> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.initial.name);
  late final _phone = TextEditingController(text: widget.initial.phone);
  late final _email = TextEditingController(text: widget.initial.email);
  final _phoneFocus = FocusNode();
  final _emailFocus = FocusNode();

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _email.dispose();
    _phoneFocus.dispose();
    _emailFocus.dispose();
    super.dispose();
  }
  // build …
}
```

## Parse số theo locale
```dart
double? parseDecimal(String text, String locale) {
  final t = text.trim();
  if (t.isEmpty) return null;
  try {
    return NumberFormat.decimalPattern(locale).parse(t).toDouble();
  } on FormatException {
    return null;
  }
}
```
Test với ít nhất 2 locale (một dùng dấu chấm, một dùng dấu phẩy thập phân).

## Widget test ✔ (chạy thật Flutter 3.47.8, flutter_bloc + scaffold `flutter-testing`, app tạm: 3/3 xanh; `ProfileRepository`/`ProfileFormScreen` là tên ví dụ, dòng l10n thay bằng cách lấy l10n của dự án)
Màn + repository THẬT, `TestApiServer` quyết định phản hồi (không `Mock`/`when`/`verify` – TS009; `flutter-testing` → `references/rule-real-stack.md`).
```dart
void main() {
  setUpAll(allowRealHttp);   // testWidgets CHẶN HttpClient mặc định (mọi request trả 400) – test/helpers/test_api_server.dart
  group(ProfileFormScreen, () {
    late TestApiServer server;
    setUp(() async => server = await TestApiServer.start());
    tearDown(() => server.close());

    // HTTP thật phải chạy trong vùng thời gian thật (runAsync) – cùng cách với mẫu scaffold `flutter-testing`
    Future<void> pumpForm(WidgetTester tester) async => tester.runAsync(
        () => pumpApp(tester, ProfileFormScreen(repository: ProfileRepository(resolveApiBaseUrl()))));   // helper chuẩn của kit

    testWidgets('khi submit với email sai thì hiện lỗi dưới ô email và không gọi API', (tester) async {
      await pumpForm(tester);
      await tester.enterText(find.byKey(const Key('profile_email')), 'abc');
      await tester.tap(find.byKey(const Key('profile_submit')));
      await tester.pump();
      final l10n = await AppLocalizations.delegate.load(const Locale('en'));   // gen-l10n; dự án khác → cách lấy l10n trong test hiện có
      expect(find.text(l10n.errorInvalidEmail), findsOneWidget);
      expect(server.requests, isEmpty);                                          // không có request nào tới server
    });

    testWidgets('khi bấm submit 2 lần nhanh thì chỉ gọi API 1 lần', (tester) async {
      server.respond('PUT', '/profile', json: {'ok': true}, delay: const Duration(milliseconds: 300));   // đang gửi → nút phải chặn lần 2
      await pumpForm(tester);
      // nhập hợp lệ …
      await tester.runAsync(() => tester.tap(find.byKey(const Key('profile_submit'))));
      await tester.runAsync(() => tester.tap(find.byKey(const Key('profile_submit'))));
      await pumpUntil(tester, () => find.byKey(const Key('profile_saved')).evaluate().isNotEmpty);   // chờ tới khi xong (poll có timeout)
      expect(server.requests.where((r) => r.method == 'PUT'), hasLength(1));
    });

    testWidgets('khi server trả 422 phone_number thì hiện lỗi dưới ô điện thoại', (tester) async {
      server.respond('PUT', '/profile', status: 422, json: {'errors': {'phone_number': 'Số điện thoại đã được dùng'}});
      await pumpForm(tester);
      // nhập hợp lệ, rồi bấm submit bằng `await tester.runAsync(() => tester.tap(...))` (khởi động request trong vùng thời gian thật) …
      await pumpUntil(tester, () => find.text('Số điện thoại đã được dùng').evaluate().isNotEmpty);
      expect(find.text('Số điện thoại đã được dùng'), findsOneWidget);
    });
  });
}
```
Chuyển ô bằng bàn phím: `await tester.showKeyboard(find.byKey(const Key('profile_name'))); await tester.testTextInput.receiveAction(TextInputAction.next); await tester.pump();`
rồi kiểm `FocusNode` của ô kế có `hasFocus`.

## Validator thuần ✔ (chạy thật trong app tạm Flutter 3.47.8: rỗng/khoảng trắng → required, sai định dạng → invalid, có khoảng trắng hai đầu → hợp lệ)
```dart
// ✅ Validator thuần, trả key/thông báo l10n, trim trước khi kiểm
String? validateEmail(String? value, AppLocalizations l10n) {
  final v = value?.trim() ?? '';
  if (v.isEmpty) return l10n.errorRequired;
  if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(v)) return l10n.errorInvalidEmail;
  return null;
}
```
❌ Chuỗi lỗi hardcode · ❌ validate chỉ ở UI mà server không kiểm (server là nguồn sự thật) · ❌ regex email quá chặt chặn email hợp lệ.


## Nút submit + chống bấm 2 lần ◻ (chưa chạy; cần Cubit/repository của dự án)
```dart
// ✅ State quyết định; nút disable khi đang gửi
FilledButton(
  onPressed: state.isSubmitting ? null : _submit,
  child: state.isSubmitting ? const SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2)) : Text(l10n.save),
)

Future<void> _submit() async {
  FocusScope.of(context).unfocus();
  if (!_formKey.currentState!.validate()) return;
  await context.read<ProfileFormCubit>().submit(name: _name.text.trim(), phone: _phone.text.trim(), email: _email.text.trim());
}
```
Trong state: `if (state.isSubmitting) return;` ở đầu `submit()` (bấm nhanh trước khi rebuild vẫn lọt). Thành công → điều hướng/snackbar trong listener (side effect), không trong `build()`. Không xoá dữ liệu form khi lỗi.

## Số, ngày theo locale & formatter (chi tiết) ◻
- Số thập phân: hiển thị `NumberFormat.decimalPattern(locale).format(x)`; parse bằng `NumberFormat.decimalPattern(locale).parse(text)`
  trong `try` (ném `FormatException`) – `double.tryParse('1,5')` trả `null` ở locale dùng dấu phẩy.
- Ngày: chọn bằng `showDatePicker` (không gõ tay), hiển thị `DateFormat.yMd(locale)`, gửi API theo định dạng hợp đồng (ISO-8601). Chi tiết: skill `flutter-i18n` §3 nếu dự án có.
- Formatter: `FilteringTextInputFormatter.digitsOnly`, `FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))`, `LengthLimitingTextInputFormatter(n)` (hoặc `maxLength`).
  Formatter chỉ hỗ trợ nhập – vẫn validate (dán chuỗi lạ, giới hạn phạm vi).
- Ô OTP/PIN, số điện thoại có mã quốc gia, input mask, dropdown có tìm kiếm/multi-select, chữ ký → skill `flutter-widget-packages` (nhiều trường hợp built-in đủ: `Autocomplete`, `DropdownMenu`, `TextInputFormatter`); đừng tự dựng ô OTP bằng nhiều `TextField` (lỗi xoá lùi/dán cả mã).


## Lỗi kinh điển
- Controller tạo trong `build()` → mất chữ khi rebuild, leak.
- `_formKey` là field static/dùng chung giữa 2 form → "Multiple widgets used the same GlobalKey".
- Không `trim()` → "a@b.c " sai định dạng, tên có khoảng trắng thừa lên server.
- Gửi số theo locale (`"1,5"`) lên API thay vì số chuẩn.
- Lỗi server hiện một lần rồi mất khi rebuild, hoặc không bao giờ mất sau khi sửa.
- `setState`/dùng `context` sau `await` mà không kiểm `mounted`.

