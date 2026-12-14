# Maestro nhận diện widget Flutter – hợp đồng định danh (Semantics identifier)

Nguồn: https://docs.maestro.dev/get-started/supported-platform/flutter (đường dẫn cũ `platform-support/flutter` chuyển hướng về đây) + **kiểm chứng thực tế** (Maestro 2.12.0, Flutter 3.47, iOS Simulator 26.5,
Android Emulator). Mục "Đã kiểm chứng" là kết quả `maestro hierarchy` trên app mẫu, không phải suy đoán.

## Nguyên tắc
Maestro chạy **ngoài app** (black-box), đọc **cây accessibility** do `Semantics` của Flutter xuất ra. Nó **không thấy `Key`**,
không biết widget class. Muốn một phần tử "định danh được" thì phải có trong cây Semantics với một trong hai thứ:
- **`identifier`** (Flutter ≥ 3.19) → hiện ra là `resource-id` trên **cả iOS và Android** → chọn bằng `id:`. Không đổi khi đổi ngôn ngữ/copy. **Ưu tiên số 1.**
- **Nhãn/text** (`Text`, `Semantics(label:)`, `Icon(semanticLabel:)`, `tooltip:`) → chọn bằng `text:`. Đổi theo ngôn ngữ.

## Quy ước đặt tên id (bắt buộc cho code mới)
`<màn_hình>_<phần_tử>[_<khoá_động>]` – `snake_case`, ASCII, **không phụ thuộc ngôn ngữ**, không chứa dữ liệu người dùng.
| Loại | Ví dụ |
|---|---|
| Gốc màn hình (để assert "đã tới màn") | `home_screen`, `order_form_screen` |
| Nút / ô nhập | `login_submit`, `login_email`, `order_note_input` |
| Tab / mục điều hướng | `nav_tab_orders`, `nav_tab_profile` |
| Phần tử trong danh sách | `home_item_${item.id}` (khoá ổn định – **không dùng chỉ số**) |
| Thông báo lỗi / trạng thái | `login_error`, `order_empty_state` |
Mỗi id **duy nhất trên một màn hình**. Đổi tên id = đổi hợp đồng với `.maestro/` → sửa flow cùng lúc (`dev e2e lint` bắt id lệch).

## Cách đặt trong code
```dart
// Nút / ô nhập: bọc ngoài widget chuẩn – widget con giữ nguyên nhãn a11y của nó
Semantics(identifier: 'login_submit', child: ElevatedButton(onPressed: _submit, child: Text(l10n.login)));
Semantics(identifier: 'login_email', child: TextField(controller: _email, decoration: InputDecoration(labelText: l10n.email)));

// Icon không có chữ: vẫn cần tooltip cho người dùng (flutter-accessibility); identifier là phần dành cho test
Semantics(identifier: 'home_add', child: IconButton(tooltip: l10n.add, icon: const Icon(Icons.add), onPressed: _add));

// Nút tự chế (GestureDetector/InkWell): identifier + button + label trong CÙNG một Semantics
Semantics(identifier: 'login_custom_tap', button: true, label: l10n.customAction, child: GestureDetector(onTap: _tap, child: box));

// Gốc màn hình: bọc phần thân Scaffold
Semantics(identifier: 'home_screen', child: body);

// Item danh sách: khoá ổn định
Semantics(identifier: 'home_item_${item.id}', child: ListTile(title: Text(item.title)));
```
**Hằng số (khuyến nghị cho dự án mới):** gom id vào `lib/core/testing/test_ids.dart` (`dev e2e lint`/`ids` đọc `static const`/`static final` chuỗi, `abstract final class`, enum có giá trị chuỗi (`identifier: Id.x.value`),
hàm static `=> 'item_$i'` và hằng cấp file, ở file nào cũng được – nhưng chỉ hằng thật sự dùng làm `identifier:` mới tính là id; file `*_ids.dart` thì mọi hằng chuỗi đều tính) và dùng `identifier: TestIds.loginSubmit`. Dự án đã dùng chuỗi trực tiếp → giữ nguyên, lint vẫn đọc được.
```dart
abstract final class TestIds {
  static const loginSubmit = 'login_submit';
  static String homeItem(Object id) => 'home_item_$id';
}
```
Không thêm `identifier` cho MỌI widget – chỉ phần tử mà flow cần chạm/assert (nút chính, ô nhập, gốc màn hình, kết quả cuối).

## Đã kiểm chứng (hierarchy thật, iOS và Android giống nhau trừ khi ghi chú)
| Tình huống | Kết quả | Hệ quả |
|---|---|---|
| `Semantics(identifier: 'x')` | node có `resource-id: x` | `tapOn: {id: x}` chạy trên cả hai nền tảng |
| Chỉ có `Key('x')` | KHÔNG có trong hierarchy (chỉ thấy text) | Key vô dụng với Maestro |
| `Semantics(identifier)` bọc `ElevatedButton`/`IconButton` | **hai node cùng bounds**: một node `resource-id`, một node nhãn (`accessibilityText`) | `tapOn: id` hoặc `tapOn: text` đều được; **`id:` + `text:` cùng lúc KHÔNG khớp** (assert fail) → chỉ dùng một trong hai |
| `Semantics(identifier, button: true, label: …)` bọc `GestureDetector` | MỘT node có cả `resource-id` và nhãn (gộp luôn text con: `"Nhãn\nNội dung"`) | `id:` + `text:` cùng lúc được; text gộp nhiều dòng |
| `TextField` bọc identifier | iOS: nhãn ở `accessibilityText`, chữ đã nhập ở `text`/`value`; Android: nhãn ở `hintText` | `tapOn: "Email"` khớp cả hai; kiểm giá trị đã nhập → `assertVisible` text đã nhập |
| `ExcludeSemantics` bọc text con, identifier + label ở cha | chỉ còn nhãn của cha | text con không còn match được |
| `GestureDetector` KHÔNG có Semantics | vẫn thấy theo text con, không có id, không có role | chọn được bằng text nhưng không ổn định – thêm identifier |
| `BottomNavigationBar` | tab là `"Tên\nTab n of m"` (kể cả không có identifier) | **text khớp NGUYÊN chuỗi**: `tapOn: "Hồ sơ"` FAIL; dùng `'Hồ sơ[\s\S]*'` hoặc đặt identifier cho tab |
| `ListView.builder` | chỉ node đã dựng (≈ phần nhìn thấy) có trong hierarchy | phần tử dưới màn hình phải `scrollUntilVisible` (chạy được với `id:`) |
| Bàn phím | iOS: mỗi phím là một node (nhiễu); Android: không | `dev e2e ids --live` lọc sẵn phím bàn phím + status bar |
| Status bar | iOS: giờ/pin nằm trong hierarchy & ảnh chụp; Android: `com.android.systemui:*` | ảnh chụp có giờ thật → không so ảnh pixel nếu chưa cố định status bar |
| `text`/`id` | **regex, khớp nguyên chuỗi** (chuỗi con KHÔNG khớp; `.` cũng khớp xuống dòng) | `assertVisible: "Màn hồ"` không khớp `"Màn hồ sơ"`; text gộp nhiều dòng → `'.*Từ khoá.*'` |
| 1 lần đầu `tapOn id` ngay sau `launchApp: {clearState: true}` | từng FAIL một lần trên Android (app chưa dựng xong) | sau `launchApp` luôn `extendedWaitUntil visible` phần tử đầu tiên |

## Thứ tự chọn selector
1. `id:` (Semantics identifier) – mặc định.
2. `text:` regex dùng ID ngôn ngữ-trung-tính hoặc luân phiên `'(Login|Đăng nhập)'` – chỉ khi chưa có id và đang trong task chỉ sửa flow.
3. Quan hệ: `below:`/`above:`/`leftOf:`/`rightOf:`/`childOf:` + `index:` – khi nhiều phần tử cùng nhãn (vd. nhiều nút "Xoá" trong danh sách).
4. `point:` (toạ độ) – **cuối cùng**, ghi lý do; vỡ khi đổi máy/ngôn ngữ.
Muốn thêm trạng thái: `enabled: true` / `checked:` / `selected:` / `focused:` (AND với selector còn lại).

## Khi không thấy phần tử
1. `dev e2e ids --live` (gọn) hoặc `maestro --device <id> hierarchy --compact` (CSV `element_num,depth,attributes,parent_num` – ngắn hơn nhiều cho AI đọc; ✔ cờ có trong Maestro 2.12.0) / `maestro --device <id> hierarchy` (JSON đầy đủ) – màn hình thật đang có gì, id/nhãn chính xác?
2. Có `id` trong hierarchy mà `tapOn` lỗi → màn hình đang tối (dialog/bàn phím che), hoặc phần tử ngoài vùng nhìn (`scrollUntilVisible`).
3. Không thấy `id` → widget chưa bọc `Semantics(identifier)`; bị `ExcludeSemantics`/`MergeSemantics` nuốt; hoặc ngoài cây (list chưa dựng). ✔ **Android: widget nằm dưới thanh trạng thái** (màn thiếu `SafeArea`, widget đầu tiên ở toạ độ y=0) KHÔNG có trong hierarchy → `dev e2e ids --live` và `extendedWaitUntil` không thấy id dù ảnh chụp có chữ; bọc màn bằng `SafeArea`/`Scaffold` + `AppBar`.
4. `dev e2e lint` – id trong flow có tồn tại trong `lib/` không.
5. Sửa code → hot reload (`dev perf reload`) → kiểm lại; không tap thử nhiều kiểu.

## Flutter Web (nếu có)
Web vẽ lên canvas, lớp semantics mặc định tắt → Maestro không thấy gì và `tapOn`/`assertVisible` **fail im lặng**. Bật trong `main()`:
```dart
WidgetsFlutterBinding.ensureInitialized();
SemanticsBinding.instance.ensureSemantics();
```
Flutter Desktop: Maestro chưa hỗ trợ. iOS thật: chưa hỗ trợ (chỉ Simulator); Android thật: có.

## Dùng chung id với widget test / integration_test
Cùng một `identifier` dùng được ở test Dart (Flutter test có `find.bySemanticsIdentifier`, đã kiểm chứng trong Flutter 3.47 –
"một cách thống nhất để widget test và e2e test cùng match"). **Dùng thẳng được:** `testWidgets` mặc định `semanticsEnabled: true` (tự bật và tự đóng handle) nên KHÔNG cần `tester.ensureSemantics()`:
```dart
testWidgets('có nút gửi', (tester) async {
  await tester.pumpWidget(app);
  expect(find.bySemanticsIdentifier('login_submit'), findsOneWidget);
});
```
✔ chạy `flutter test` 2026-11-17 (Flutter 3.47.8). Chỉ khi test đặt `semanticsEnabled: false` mới ném `StateError` – lúc đó gọi `tester.ensureSemantics()` và `handle.dispose()` TRONG thân test (`addTearDown(handle.dispose)` chạy quá muộn → "A SemanticsHandle was active at the end of the test").
Phiên bản Flutter cũ hơn không có finder này → `find.byWidgetPredicate((w) => w is Semantics && w.properties.identifier == 'login_submit')`.
Một nguồn id cho cả hai tầng.

## Dùng chung id với Patrol
(Chỉ khi dự án có Maestro hoặc muốn một nguồn id chung; Patrol tự nó dùng `$(#key)` được.) ✔ Cùng `Semantics(identifier)` dùng được trong Patrol: `$(find.bySemanticsIdentifier('increment_button')).tap()` (không cần `ensureSemantics()`: `patrolTest` mặc định `semanticsEnabled: true`; ✔ bản bỏ gọi chạy `patrolTest` 2/2 trên Android emulator Pixel_10 VÀ iOS Simulator iPhone 13, 2026-11-17), và Maestro `tapOn: id:` bấm đúng nút đó trên **app thường**. Lưu ý: bản build mà `patrol test` cài là **bản kiểm thử** (màn hình trắng khi không có test chạy) nên Maestro không thấy gì trên đó – cài lại app thường (`dev e2e build`) trước khi chạy flow. Chi tiết: `tool-patrol.md` mục "Dùng chung với Maestro".

## Quy trình thêm Semantics(identifier) vào lib/ (có duyệt)
Thêm id nghĩa là **sửa code app** nên cần giao thức riêng. Chỉ cần khi test dùng id: flow Maestro bắt buộc; test Dart (widget/integration/Patrol) dùng `Key` hoặc type là đủ – chỉ thêm/ép `Semantics(identifier)` khi dự án có Maestro hoặc muốn một nguồn id chung cho mọi tầng. Ai làm: Claude chính, khi người dùng cho phép; agent test (`e2e-tester`, `e2e-automation-testing`) **không** sửa `lib/`, chỉ lập bảng đề xuất.

**Ranh giới tuyệt đối**
- **Chỉ thêm/sửa/xoá định danh:** bọc widget bằng `Semantics(identifier: …, child: …)` (hoặc thêm `identifier`/`label`/`button` vào `Semantics` đã có; hoặc prop `testId` của component đã nhận prop này). **Không** đổi UI, style, logic, state, i18n – diff phải đọc được là "chỉ bọc thêm một lớp Semantics".
- **Bắt chước cách code đang đặt:** dùng hằng ở file `*_ids.dart` nếu có, cùng cấu trúc tên với phần tử anh em (`login_email` → `login_password`, `home_item_${id}` → `home_item_title_${id}`). Tìm id gần đó trước: `dev e2e ids --grep <màn>`.
- **Không đổi id đang được test dùng:** tìm giá trị cũ trong `.maestro/`, `patrol_test/`, `integration_test/`, `test/`; cần đổi thì đổi cả hai bên cùng lúc.

**Cổng kiểm định id (trước khi viết test)**
```text
Phần tử đã có Semantics(identifier)?
├── CÓ  → dùng đúng id đó (khai báo trong hằng nếu test Dart dùng chung)
└── CHƯA
    ├── Phần tử của dự án → DỪNG. Đề xuất diff, chờ duyệt, rồi mới viết test
    └── Hộp thoại/picker/WebView của HỆ ĐIỀU HÀNH hoặc plugin (không có widget Flutter để gắn)
          → không gắn được: dùng Patrol (`$.platform.mobile`) hoặc ghi "kiểm tra tay" – đừng bịa id
```
**Cấm lách** bằng text theo ngôn ngữ, toạ độ `point:` hay chỉ số trong danh sách khi phần tử của dự án thiếu id.

**Trình bày để duyệt (một tính năng = một diff gọn)**
1. Quét phần tử test case cần mà thiếu id; lập bảng: Màn/widget (`file:dòng`) · Phần tử · Id đề xuất · Loại (nút/ô nhập/gốc màn/item/kết quả) · Id anh em đã có.
2. Kèm đoạn diff mẫu (`Semantics(identifier: …, child: <widget cũ>)`, giữ nguyên widget con). Xin duyệt **một lần**.
3. Sau khi duyệt: áp dụng, rồi `dev e2e ids` (id đã vào `lib/`?), `flutter analyze`, chạy widget/golden test của màn đó để chắc cây giao diện không đổi ngoài ý muốn.
4. Thay đổi trong `lib/` chỉ có hiệu lực với flow Maestro sau khi **build lại app** (`dev e2e build`) – khác Patrol/integration (tự build).

**Tối thiểu cần thiết, theo từng tính năng**
- Chỉ gắn phần tử test đang cần: gốc màn, nút chính, ô nhập, hàng danh sách (khoá ổn định, **không dùng chỉ số**), vùng kết quả/lỗi. Không quét-gắn đại trà cả `lib/`. Mỗi lượt một tính năng.
- Tìm component thật bằng Grep từ tên màn/route → widget; file "page/route" thường chỉ là vỏ – đừng kết luận "thiếu id" chỉ vì vỏ không có. Theo dõi mức phủ: `dev e2e ids` liệt kê id theo `file:dòng`.

**Component dùng chung** (nút/ô nhập/thẻ dùng ở nhiều màn): gắn id cứng bên trong làm trùng id giữa các màn → cho component **nhận id từ cha** (`final String? testId` → `Semantics(identifier: testId, …)`); id con dẫn xuất từ id cha nếu cần. Tìm nơi dùng bằng Grep và **báo người dùng** id mới xuất hiện ở màn nào. Mỗi id **duy nhất trên một màn hình**.

**Bẫy của `Semantics`:** `identifier` không thay `tooltip`/`semanticLabel` và không được đổi nhãn a11y của widget con (skill `flutter-accessibility`); hai node khi bọc nút và `Key` vô hình với Maestro đã nêu ở bảng "Đã kiểm chứng" phía trên.

**Kiểm tra xong**
- [ ] Diff chỉ thêm Semantics/id; không đổi UI, logic, style, i18n. · [ ] Tên theo `<màn>_<phần_tử>` và khớp phần tử anh em; đã được người dùng duyệt bảng đề xuất.
- [ ] Không đổi id đang có trong `.maestro/`, `patrol_test/`, `integration_test/` (hoặc đã đổi cả hai bên). · [ ] Component dùng chung nhận id từ cha, đã báo các màn bị ảnh hưởng.
- [ ] `dev e2e ids` thấy id mới; `flutter analyze` sạch; test của màn vẫn xanh; đã build lại app trước khi chạy Maestro.
