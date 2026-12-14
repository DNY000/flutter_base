# Tổ chức test Flutter – unit / widget / golden / integration

Nguồn: [Flutter – Testing overview](https://docs.flutter.dev/testing/overview), [Flutter architecture case study – Testing](https://docs.flutter.dev/app-architecture/case-study/testing),
[Flutter – Integration tests](https://docs.flutter.dev/testing/integration-tests), [Very Good Ventures – Testing best practices](https://engineering.verygood.ventures/development/testing/testing_best_practices.md),
[package:test – configuration](https://github.com/dart-lang/test/blob/master/pkgs/test/doc/configuration.md), Google Testing Blog (hình kim tự tháp). Dòng ✔ = kit đã chạy kiểm chứng (Flutter 3.47).
Chạy hằng ngày thế nào: [rule-regression.md](rule-regression.md). Tạo khung thư mục: `dev test init` (thêm `--state bloc|riverpod|provider` để có ví dụ unit + widget đã chạy được trong `test/_examples/<lib>/`, đuôi `.dart.example`).

## Nguyên tắc
- **Nhiều → ít:** nhiều unit + widget (nhanh, rẻ, ổn định), ít golden, rất ít integration/E2E (chậm, tốn bảo trì, hay chập chờn). Không ghi tỷ lệ phần trăm cứng – các nguồn cộng đồng mâu thuẫn nhau.
- **Kiến trúc tốt thì dễ test:** view model/state và repository có đầu vào–đầu ra rõ → chỉ cần nguồn dữ liệu thử ở ranh giới I/O (`rule-real-stack.md`). Test khó viết = tín hiệu thiết kế (skill `flutter-architecture`).
- **Không đẩy lên tầng cao thứ tầng thấp kiểm được.** Chọn tầng cho từng AC: bảng trong `../SKILL.md`.
- **Mỗi bug fix kèm một test hồi quy** (đỏ trước khi sửa, xanh sau khi sửa). Gate tự động: `dev check`/CI chặn bản sửa lỗi không đụng `test/`.

## Cấu trúc thư mục
```
dart_test.yaml                       # khai báo tag (golden, slow, quarantine, network) + timeout theo tag
test/
  flutter_test_config.dart           # cấu hình chung (Alchemist, leak_tracker) – Flutter tự tìm file này
  helpers/pump_app.dart              # pumpApp: tên chuẩn DUY NHẤT; tham số wrap gắn scope Riverpod/Bloc/Provider
  helpers/                           # pump_app.dart, test_api_server.dart (máy chủ thử HTTP thật, dùng chung unit + widget)
  builders/                          # dữ liệu test dựng bằng builder (mặc định hợp lệ + biến thể "xấu")
  QUARANTINE.md                      # test cách ly: lý do + người sửa + ngày
  <phản chiếu lib/>/x_test.dart              # unit
  <phản chiếu lib/>/x_widget_test.dart       # widget
  <phản chiếu lib/>/x_golden_test.dart       # Alchemist (ảnh CI trong goldens/ci/)
integration_test/                    # luồng nhiều màn, máy chủ thử; id Semantics dùng chung với Maestro
patrol_test/                         # (tuỳ chọn) test cần thao tác NATIVE – references/tool-patrol.md; `dev test init --patrol`
.maestro/                            # E2E máy ảo (skill e2e-test)
```
Phản chiếu `lib/`: `lib/features/cart/cart_cubit.dart` → `test/features/cart/cart_cubit_test.dart`. Dự án có sẵn kiểu khác → giữ, chỉ thêm `helpers/`, `builders/`, `dart_test.yaml`.

## Theo từng tầng – cách dựng (QUY ĐỊNH tầng nào kiểm gì: `../SKILL.md` mục "Phân tầng test"; ví dụ và ca khó: `rule-layers.md`)
| Tầng | Kiểm cái gì | Dựng bằng | Không làm |
|---|---|---|---|
| **Unit – view model / state** | trạng thái sau mỗi hành động, lỗi, trạng thái loading/empty/error | `flutter_test` thuần Dart + **Cubit/Notifier + repository THẬT**, dữ liệu từ `TestApiServer`; Bloc: `bloc_test`; Riverpod: `ProviderContainer` (chỉ override cấu hình I/O) | import Flutter UI; Fake/Mock lớp `lib/` |
| **Unit – repository / service** | map JSON ↔ model, xử lý lỗi, retry, cache | repository/service THẬT + `TestApiServer`/API dev (`@Tags(['network'])`) | gọi mạng/Firebase/platform channel thật |
| **Unit – model/util** | `fromJson`/`toJson`, tính toán, validate, định dạng | dữ liệu từ builder; thêm dữ liệu xấu (`rule-hostile-data.md`) | assert yếu (`isNotNull`) |
| **Widget** | một màn/component: các trạng thái, hành động chính, overflow màn nhỏ, a11y | `pumpApp` + state/repository THẬT + nguồn dữ liệu thử; `find.byType`/`find.bySemanticsIdentifier`/l10n; `tester.view` cho màn 320×640 | hardcode chữ hiển thị; `pumpAndSettle` khi có animation vô hạn |
| **Golden** | giao diện không đổi ngoài ý muốn (component dùng chung, màn chính) | Alchemist – `tool-golden-alchemist.md` | golden cho mọi màn; `diffThreshold` > 0 |
| **Integration** | luồng nhiều màn phụ thuộc nhau, điều hướng + truyền kết quả, state sống qua màn, lưu rồi mở lại | `integration_test` + máy chủ thử – `layer-integration.md` | dựa backend thật; tự gọi `ensureSemantics()` mà không `dispose()` trong thân test (thường không cần: `testWidgets` đã bật sẵn Semantics) |
| **Patrol** (tuỳ chọn) | thao tác OS trong test Dart: quyền (cho phép/từ chối), thông báo, về Home rồi mở lại app, WebView, bật/tắt mạng | Patrol – `tool-patrol.md`; `patrol_test/` | kịch bản Flutter thuần (→ integration); trùng với flow Maestro |
| **E2E (Maestro)** | app thường đã cài: smoke/hồi quy luồng chính, backend dev/stage thật, bản build thật | Maestro – `tool-maestro-selectors.md`, `tool-maestro-yaml.md` | test cái unit/widget kiểm được; case biên, kiểm chữ chi tiết |
Mẫu: view model test dựng repository thật trỏ `baseUrl` của máy chủ thử; widget test dùng lại helper dựng app chung (`pumpApp`) + cùng nguồn dữ liệu.

## Quy tắc viết (đọc như câu, độc lập, tất định)
1. `group` ngoài cùng = class/entity; `test('khi <điều kiện> thì <kết quả>')`; mỗi test một hành vi, Arrange–Act–Assert.
2. **`setUp`/`setUpAll` đặt TRONG `group`** (VGV: top-level setUp gây side effect khi gộp file). Đối tượng dùng chung khởi tạo **theo từng test** (`setUp` trong group hoặc biến cục bộ) – không `static`, không biến global đổi giá trị.
3. **Mọi test phải qua khi chạy thứ tự ngẫu nhiên** (`--test-randomize-ordering-seed=random`). ✔ Kiểm chứng: test `b` dựa vào `a` đặt biến chung → lộ lỗi khi shuffle, in seed, chạy lại cùng seed tái hiện **đúng** lỗi.
4. Thời gian: tua bằng `fakeAsync`/`package:clock`/`pump(Duration)` khi test debounce/timeout/retry/hết hạn (`rule-real-stack.md`), còn lại assert theo quan hệ; dữ liệu ngày mẫu dùng `DateTime.utc(...)`; không `Future.delayed`/`sleep` cố định.
5. Code thật, chỉ giả dữ liệu (`rule-real-stack.md`): cấm Fake/Mock/stub lớp `lib/`; `mocktail`/`mockito` chỉ cho package ngoài ở ranh giới I/O khi không có cách chạy thật (ghi lý do tại chỗ); không trộn hai thư viện.
6. Không hardcode chữ hiển thị trong widget test – đọc từ l10n (đổi copy không vỡ test). Tìm widget theo type / `find.bySemanticsIdentifier` (cùng id với Maestro; không cần `ensureSemantics()` vì `testWidgets` đã bật sẵn Semantics) / `Key` cho phần tử trong danh sách.
7. `skip:` luôn kèm **lý do** (`skip: 'chờ sửa API #123'`) – `dev test`/lint báo `skip` không lý do. Không xoá hay `skip` test đỏ để cho xanh: sửa gốc hoặc cách ly (quarantine).
8. Assert cụ thể (`hasLength(3)`, `findsOneWidget`, giá trị chính xác); không logic `if/for` phức tạp trong test.
9. Test chậm/cần máy ảo KHÔNG để trong `test/` mà để `integration_test/`; test chậm nhưng chạy trên VM gắn tag `slow`.

## Tag, timeout, retry (`dart_test.yaml`)
- Khai báo tag một lần ở `dart_test.yaml` (`golden`, `slow`, `quarantine`, `network` – đúng như `templates/flutter-test/dart_test.yaml`) – không khai báo thì runner cảnh báo "tag not declared".
- **Dùng chuỗi literal trong `@Tags(['slow'])`**: ✔ kiểm chứng `@Tags([TestTag.slow])` với hằng số **lỗi biên dịch** ("Expected a String literal") vì runner đọc annotation tĩnh – khác khuyến nghị "hằng số" của VGV. Tag theo từng test: `test('…', fn, tags: 'slow')` (biểu thức runtime được phép).
- `timeout:` theo tag (vd. `slow: {timeout: 2x}`). **Cấm mọi dạng retry**: `retry:` theo tag trong `dart_test.yaml`, `test(…, retry: n)`, `testWidgets(…, retry: n)` – retry che bug thật (riêng file cấu hình toàn cục `~/.dart_test.yaml` không hỗ trợ `retry`); chập chờn → quarantine + sửa gốc.
- Lọc: `flutter test -x golden,slow` (vòng lặp nhanh) · `--tags quarantine` (chỉ test cách ly) ✔.
- Lệnh: `flutter test` (tất cả) · `flutter test --exclude-tags golden` (bỏ golden, lặp nhanh) · `flutter test --tags golden` (chỉ golden). Test chậm/cần máy ảo KHÔNG để trong `test/` – để `integration_test/` (nightly chạy).
- Dự án có `.fvmrc`: chạy bằng SDK ghim (`dev test run` tự dùng fvm; chạy tay thì gõ thêm `fvm` ở đầu). `flutter` trần là SDK toàn máy, có thể khác bản dự án ghim (cùng bộ test xanh ở bản này, đỏ ở bản kia) → skill `flutter-fvm` nếu dự án có.

## Dữ liệu thử
- `test/helpers/test_api_server.dart`: máy chủ thử HTTP thật (`respond` trả 200/rỗng/lỗi/chậm) để tạo trạng thái loading/empty/error cho code thật. Một nơi duy nhất (unit-tester ghi, widget-tester dùng lại). KHÔNG có `test/fakes/` chứa lớp thay `lib/`.
- `test/builders/`: `aOrder({int id = 1, String name = 'Đơn hàng thử'})` – mặc định hợp lệ, đổi từng trường; biến thể xấu từ `rule-hostile-data.md`. Không `DateTime.now()`, không dữ liệu thật/secret.
- Không test thứ không phải của mình (framework, package) và không test chi tiết cài đặt (tên hàm private, thứ tự gọi nội bộ) – skill `tdd`.
