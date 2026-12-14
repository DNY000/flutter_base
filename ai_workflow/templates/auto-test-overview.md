# Auto test Flutter – tổng quan (đọc file này trước)

Một file cho người và AI: **đặt tên · thư mục · lệnh chạy · cách các tầng phối hợp · cách viết một test case · gate/CI · bản đồ skill**.
Phần "tầng nào kiểm gì" và cây quyết định KHÔNG nhắc lại ở đây – nguồn duy nhất là skill `flutter-testing` (SKILL.md + `references/`).

Ký hiệu độ tin cậy (giống trong kit): **✔** đã chạy thật · **📖** lấy từ tài liệu chính thức/cộng đồng, chưa chạy · **◻** chưa kiểm chứng · **(đề xuất)** quy ước do tài liệu này đặt ra vì kit chưa quy định.
Skill/agent thuộc module tuỳ chọn (`e2e-test`, `e2e-test-plan`, `e2e-tester`, `e2e-automation-testing`, `flutter-ci-gate`, `flutter-fvm`, `flutter-monorepo`) chỉ có khi dự án bật module tương ứng.

---

## 1. Sáu tầng trong một dòng
**Unit** (`test/`) → **Widget** (`*_widget_test.dart`) → **Golden** (`*_golden_test.dart`) → **Integration** (`integration_test/`, app thật, API dev/máy chủ thử) → **Patrol** (`patrol_test/`, tuỳ chọn, thao tác OS) → **Maestro** (`.maestro/flows/`, app thường đã cài, backend thật). Mỗi tầng kiểm gì, không kiểm gì, cây quyết định "test này ở tầng nào", ví dụ "Đăng nhập"/"Đặt hàng": skill `flutter-testing` và `references/rule-layers.md`.
**Hai luật vàng:** (1) mỗi hành vi chỉ test ở MỘT tầng – tầng thấp nhất kiểm được nó; (2) mỗi bug fix kèm một test đỏ-trước-xanh-sau ở tầng thấp nhất.

---

## 2. Quy tắc đặt tên

### 2.1 Tên file và thư mục
| Loại | Quy tắc | Ví dụ |
|---|---|---|
| File Dart | `snake_case.dart`, hậu tố `_test.dart` (bắt buộc để runner tìm thấy) | `cart_cubit_test.dart` |
| Unit | phản chiếu `lib/`: `lib/features/cart/cart_cubit.dart` → `test/features/cart/cart_cubit_test.dart` ✔ | |
| Widget | `<tên>_widget_test.dart` ✔ | `cart_screen_widget_test.dart` |
| Golden | `<tên>_golden_test.dart`, ảnh CI ở `goldens/ci/` ✔ | `cart_screen_golden_test.dart` |
| Máy chủ thử | `test/helpers/test_api_server.dart`, lớp `TestApiServer` (`start`, `baseUrl`, `respond`, `close`) – HTTP thật trên localhost để tạo loading/empty/error. **Cấm** `Fake<X>`/`Mock<X>` thay lớp `lib/` (`flutter-testing` → `references/rule-real-stack.md`) | `server.respond('GET', '/items', json: [])` |
| Builder | `test/builders/<entity>_builder.dart`, hàm `a<Entity>(...)` ✔ | `aOrder({int id = 1})` |
| Helper | `test/helpers/pump_app.dart` – hàm **`pumpApp`** là tên DUY NHẤT (test kit chặn tên khác) ✔ | |
| Integration | `integration_test/<luồng>_flow_test.dart` (đề xuất; kit chỉ yêu cầu `*_test.dart`) | `checkout_flow_test.dart` |
| Patrol | `patrol_test/<tính_năng>_test.dart` – một file một nhóm case cùng phiên (G-025) | `login_test.dart` |
| Flow Maestro | `.maestro/flows/<tag>_<luồng>.yaml`, mẫu kit: `smoke_app_launch.yaml` ✔ | `smoke_login.yaml` |
| Subflow Maestro | `.maestro/subflows/<hành_động>.yaml` (không nằm trong `flows/` nên không chạy độc lập) ✔ | `login.yaml`, `go_to_tab.yaml` |
| Mã test case E2E | `<TIỀN_TỐ>-NNN` trong `.maestro/TEST_CASES.md`, cột 1 mã – cột 2 đường dẫn flow ✔ | `E2E-001` |

### 2.2 Tên hàm, group, test
- **`group('<Class/Widget>')`** ngoài cùng = đối tượng được test. **`test('khi <điều kiện> thì <kết quả>')`** – đọc như câu, một hành vi một test ✔. Ví dụ: `test('khi API trả 401 thì state là failure.unauthorized')`.
- `patrolTest('<mô tả hành vi>', tags: [...])` (không phải `patrol(...)`) ✔. `testWidgets('<mô tả>')` tương tự.
- Hàm/biến trong test theo Effective Dart: `lowerCamelCase`; class `UpperCamelCase`; hằng `lowerCamelCase`.
- Test chạy code THẬT của app, chỉ giả dữ liệu; không Mock/Fake lớp `lib/` (`dev test lint` luật TS009). `mocktail` chỉ cho package ngoài ở ranh giới I/O, ghi lý do tại chỗ.
- Tên test **mô tả hành vi quan sát được**, không mô tả cài đặt ("gọi `emit` hai lần" ✗ → "hiện loading rồi hiện danh sách" ✓). `skip:` luôn kèm lý do: `skip: 'chờ sửa API #123'` ✔.

### 2.3 Tên định danh (`Semantics(identifier)`) – hợp đồng chung khi dự án có Maestro (hoặc muốn một nguồn id cho mọi tầng) ✔
`<màn_hình>_<phần_tử>[_<khoá_động>]`, `snake_case`, ASCII, không phụ thuộc ngôn ngữ, không chứa dữ liệu người dùng, duy nhất trên một màn: `home_screen` (gốc màn, để assert "đã tới") · `login_submit` · `login_email` · `nav_tab_orders` · `home_item_${item.id}` (khoá ổn định, **không dùng chỉ số**) · `login_error`.
Maestro **không thấy `Key`** – chỉ thấy Semantics. Đổi tên id = đổi hợp đồng → sửa flow cùng lúc (`dev e2e lint` bắt id lệch). Test Dart thuần (widget/integration/Patrol) dùng `Key` được, không bắt buộc ép Semantics.

### 2.4 Tag
| Hệ | Tag | Ý nghĩa |
|---|---|---|
| `dart_test.yaml` | `golden`, `slow`, `quarantine`, `network` | khai báo một lần; dùng **chuỗi literal** trong `@Tags(['slow'])` (hằng số lỗi biên dịch) ✔ |
| Maestro | `smoke` (≤ 5 phút tổng, luồng chính), `regression` (còn lại; flow smoke cũng gắn), `quarantine` (tạm bỏ) | |
| Patrol | `native`, `smoke`, `slow` ✔ | `patrol test --tags smoke` |

---

## 3. Cấu trúc thư mục
```
dart_test.yaml                       # tag + timeout theo tag (KHÔNG đặt retry)
test/
  flutter_test_config.dart           # cấu hình chung (Alchemist, leak_tracker)
  helpers/pump_app.dart              # pumpApp – dựng app chung; tham số gắn scope Riverpod/Bloc/Provider
  helpers/   builders/               # test_api_server.dart, pump_app.dart, dữ liệu mẫu – dùng chung unit + widget (+ integration)
  QUARANTINE.md                      # test cách ly: lý do + người sửa + ngày
  _examples/<lib>/                   # (tạm) ví dụ từ `dev test init --state`, đổi đuôi .dart.example để thử rồi xoá
  <phản chiếu lib/>/  x_test.dart · x_widget_test.dart · x_golden_test.dart
integration_test/                    # luồng nhiều màn, app thật + API dev/máy chủ thử
patrol_test/                         # (tuỳ chọn) thao tác native
.maestro/  config.yaml · flows/ · subflows/ · scripts/ · TEST_CASES.md
coverage-baseline.json               # ratchet coverage tổng (commit)
```
Dự án có sẵn cấu trúc khác → **giữ**, chỉ thêm `helpers/`, `builders/`, `dart_test.yaml`. Monorepo: test nằm trong từng package (skill `flutter-monorepo` nếu có).
Tạo khung: `dev test init [--state bloc|riverpod|provider] [--patrol] [--alchemist] [--leak]`, `dev e2e init`. Chi tiết: `flutter-testing/references/rule-organization.md`.

---

## 4. Cách chạy lệnh

| Việc | Lệnh | Ghi chú |
|---|---|---|
| Vòng lặp khi đang code | `dev test run` · một file: `dev test run test/x_test.dart` | bỏ golden/slow/quarantine, không coverage |
| Chỉ chạy test như MR | `dev test run --mode mr` | coverage lcov + thứ tự ngẫu nhiên + loại quarantine (CHỈ test; không lint, không gate) |
| Như MR/CI (đầy đủ) | `dev check` | analyze + gate "sửa bug có test" + test (như `--mode mr`) + diff coverage ≥ `MIN_COVERAGE` (85) + ratchet + test-lint + ui-lint + l10n |
| Lint test riêng (trước khi commit) | `dev test lint` · cả `test/`: `dev test lint --all` | TS001–TS009, chỉ dòng mới thêm so với merge-base; FAIL (TS003: `skip` không lý do, `solo: true`) thoát 1, WARN chỉ báo |
| Như nightly | `dev test run --mode nightly` | thêm `CI=true`, `LEAK_TRACKING` |
| Test cách ly | `dev test run --mode quarantine` · `dev test quarantine` | chỉ báo |
| Tái hiện lỗi thứ tự | `flutter test --test-randomize-ordering-seed=<N>` | báo cáo đã in sẵn seed |
| Chia shard | `flutter test --total-shards N --shard-index i` ✔ | suite > ~10 phút |
| Golden | `flutter test --tags golden` · bỏ: `-x golden` · xem ảnh font thật: `GOLDEN_PLATFORM=true` | `flutter-testing/references/tool-golden-alchemist.md` |
| Integration (tay) | `flutter test integration_test -d <id máy ảo>` ✔ | **gỡ app khỏi máy ảo** khi xong |
| Maestro | `dev e2e doctor` → `boot` → `build` → `lint` → `ids --live` → `run [flow] [--tags smoke]` | kết quả `.devtools/e2e/<thời điểm>/` |
| Patrol | `patrol test [--tags …]` (hoặc để nightly chạy) | cần `patrol_cli`; dùng `dart` của Flutter đầu PATH |
| Tất cả hằng đêm (Mac) | `dev e2e nightly [--platform ios,android]` | unit → Maestro (lỗi chạy lại 1 lần → FLAKY) → integration → Patrol (cuối cùng) |
| Lịch sử flaky | `dev e2e history` | |
| Đo hiệu năng | `dev perf test FILE --label before\|after` | skill `flutter-performance` |

Dự án ghim `.fvmrc`: `dev test` tự dùng fvm; chạy tay thì gõ `fvm flutter …` (skill `flutter-fvm` nếu có). Kết quả máy đọc: `.devtools/test/<mode>.json`.
Cấu hình: `.devtools.env` (`E2E_APP_ID_*`, `E2E_FLAVOR`, `E2E_DART_DEFINES`, `E2E_NIGHTLY_*`…); mẫu `config/project.env.example` nằm trong dev-tools.

---

## 5. Các tầng kết hợp với nhau thế nào
Một tính năng cần nhiều tầng, mỗi tầng một phần RIÊNG (ví dụ đủ 6 tầng: `flutter-testing/references/rule-layers.md`); không viết cùng kịch bản ở hai tầng cao. Quy trình lên kế hoạch, bảng "dùng chung" (id Semantics, `helpers/`+`builders/`, `buildApp(baseUrl)`, `subflows/`) và thứ tự chạy: `flutter-testing/references/rule-combine.md`. Điều dễ vấp nhất (✔ đã gặp thật):
1. **Maestro cần app THƯỜNG đã cài** (`dev e2e build`); **Patrol tự build bản kiểm thử** (màn trắng khi không có test) và gỡ app khi xong; **`flutter test integration_test` cũng gỡ app**.
2. ⇒ Thứ tự nightly: unit/widget → **Maestro** → build lại → integration → **Patrol cuối cùng**. Chạy tay Maestro ngay sau Patrol/integration mà không cài lại = "Element not found"/"Unknown error".
3. Một thiết bị – một lần chạy: hai tiến trình dùng chung máy ảo làm test dừng giữa chừng.
Không kéo lên tầng cao: flow Maestro 30 bước kiểm chữ chi tiết → hạ xuống widget; Patrol không có bước native → integration; E2E chập chờn do dữ liệu backend → máy chủ thử/tài khoản + dữ liệu test riêng (không thêm retry).

---

## 6. Viết một test case auto test – điều phải chú ý

Đóng vai **auto tester nhiều năm kinh nghiệm**: quy tắc ở trên là *mặc định tốt đã được kiểm chứng*, không phải giới hạn của tư duy.
Trước khi gõ code, trả lời 10 câu (chi tiết và kỹ thuật thiết kế case: skill `flutter-test-case-design`):

1. **Rủi ro nào test này chặn?** Không nêu được rủi ro/bug cụ thể thì đừng viết.
2. **Kỳ vọng lấy từ đâu?** Từ AC/SRS/Figma/sheet của tester – **không** từ hành vi hiện tại của app (test chụp lại bug chỉ phát hiện thay đổi, không phát hiện sai).
3. **Tầng thấp nhất kiểm được nó là gì?** (cây quyết định ở skill `flutter-testing`).
4. **Dữ liệu nào làm nó vỡ?** Rỗng, một phần tử, rất nhiều, rất dài, ký tự đặc biệt/emoji, biên (0/1/max/max+1), null, trùng, thời gian/múi giờ, locale, chữ lớn, màn nhỏ, dark mode.
5. **Môi trường nào làm nó vỡ?** Mất mạng/chậm/timeout/401/500, bấm hai lần, xoay màn, xuống nền rồi mở lại, quyền bị từ chối, bộ nhớ/bàn phím.
6. **Nó có tất định không?** Không phụ thuộc giờ máy, thứ tự chạy, state static, backend thật đổi dữ liệu, animation vô hạn. Chạy ngẫu nhiên thứ tự + chạy lặp.
7. **Nó có thể PASS sai không?** Cố tình làm sai code để thấy test đỏ (kiểm phủ định dễ pass oan – "không hiện thành công" pass dù app lưu thành công, G-027). Hiệu ứng thoáng qua (toast ~1,5 s): quan sát ngay sau hành động rồi mới assert.
8. **Khi FAIL, người đọc biết ngay vì sao?** Tên test là câu hành vi; thông báo lỗi kèm trạng thái đang hiện; nhiều hệ quả độc lập thì chạy hết rồi báo gộp.
9. **Nó dọn dẹp chưa?** Dữ liệu tạo ra, state static, controller/stream (dispose), user đăng nhập, quyền đã cấp, dữ liệu thật đã sửa (`tearDown` trả lại).
10. **Chi phí bảo trì có xứng không?** Test phá mỗi khi đổi copy/layout nhỏ thì sai tầng hoặc sai selector (dùng id, l10n, không hardcode chữ).

**Mở, không gò bò:** khi quy tắc cản trở một mục tiêu kiểm thử hợp lý → **được phép lệch, nhưng phải ghi lý do** (comment một dòng trong test, `TEST_CASES.md`/MR), chỉ lệch ở mức nhỏ nhất. Không được: bỏ/skip test đỏ cho xanh, thêm `retry`, nới assert cho qua, đánh dấu ✔ cho thứ chưa chạy.

### Checklist nhanh trước khi commit test
- [ ] Đúng tầng; không trùng kịch bản ở tầng khác. · [ ] Tên là câu hành vi; id theo quy ước (nếu dùng id). · [ ] Kỳ vọng có nguồn (AC/Figma/sheet).
- [ ] Có ít nhất một case xấu (dữ liệu hoặc lỗi), không chỉ happy path. · [ ] Tất định: chạy 2–3 lần + `--test-randomize-ordering-seed=random`.
- [ ] Đã thử làm test đỏ để chắc nó bắt được lỗi. · [ ] Dispose/dọn dẹp; không `sleep`, không `retry`, `skip` có lý do.
- [ ] `dev test run` xanh; bug fix có test đỏ-trước-xanh-sau; chưa chạy được thì ghi "chưa chạy" chứ không ghi "đã kiểm chứng".

---

## 7. Gate, CI và theo dõi
- **MR:** `dev check` = analyze + gate sửa-bug-có-test + test + diff coverage + ratchet (`coverage-baseline.json`, tụt > 0,5 điểm bị chặn) + ui-lint + test-lint (TS001–TS009) + l10n. CI chạy cùng bước (`dev workflow ci-init`; skill `flutter-ci-gate` nếu có).
- **Hằng đêm:** CI Linux (toàn bộ + leak tracking) và Mac (`dev e2e nightly`). Trên máy (`dev test run`, `dev check`, `dev e2e nightly`) test lỗi được chạy lại 1 lần cùng seed: lỗi lại = **FAIL**, qua = **FLAKY** (vẫn là lỗi cần sửa; `TEST_FLAKY_POLICY=warn` mặc định chỉ báo). Job CI do `ci-init` sinh chạy `flutter test` MỘT lần, không chạy lại → test chập chờn làm CI đỏ ngay.
- **Flaky:** sửa gốc; chưa kịp → quarantine (`@Tags(['quarantine'])` + một dòng ở `test/QUARANTINE.md`: lý do, người sửa, ngày; quá ~2 tuần phải quyết). Không `retry`, không `skip` trần. Chi tiết: `flutter-testing/references/rule-regression.md`.
- **Bug fix:** diff phải đổi `test/`, `integration_test/`, `patrol_test/` hoặc `.maestro/flows/`; cố ý không có thì `[no-test: <lý do ≥ 5 ký tự>]`.
- **Case manual thiếu bước:** AI tự bổ sung có nhãn nguồn → nháp `.maestro/CASE_DRAFTS/<Mã>.md` → test tag `wip` → người xác nhận (cột `Xác nhận` của `TEST_CASES.md`) → `smoke`/`regression` vào nightly; chưa xác nhận thì KHÔNG vào nightly. Kỳ vọng chỉ từ case/spec/AC, không từ hành vi app (`[giả định]` thì không assert). FAIL/FLAKY của bước AI chưa xác nhận được nightly gắn "[bước AI bổ sung – chưa xác nhận]". Quy trình: skill `flutter-test-from-cases` (tài liệu `complete-steps.md` kèm skill).
- **Tuần một lần:** `dev e2e history`, `dev e2e cases --gaps` (case AI bổ sung chưa xác nhận, thiếu nháp, còn `[giả định]`, danh sách manual-only), danh sách quarantine, test chậm.

### Chưa kiểm chứng / còn thiếu (đừng khẳng định chạy được)
Maestro trên một app thật hai lần liên tiếp hai nền tảng · template CI e2e · CI GitLab trên runner thật · Patrol với SPM iOS/máy thật/CI Linux · `E2E_HEADLESS_GPU`, `clearKeychain`, deep link scheme riêng · `ProviderException` bọc lỗi (Riverpod) · Flutter 3.27/3.38 · chạy trên Python 3.9 · quy trình AI tự bổ sung bước thiếu (`flutter-test-from-cases`) trên dự án thật.
Danh sách đầy đủ và cập nhật: tài liệu "khoảng trống và việc còn lại" trong repo dev-tools (không cài vào dự án).

---

## 8. Bản đồ skill – chọn theo việc đang làm

| Bạn đang… | Dùng | Nó có gì |
|---|---|---|
| Không biết đặt test ở tầng nào / bắt đầu một tính năng | `flutter-testing` | bảng tầng, cây quyết định, việc → đọc reference nào |
| Viết unit / widget / golden / integration / Patrol / Maestro | `flutter-testing` → `references/layer-unit.md` · `layer-widget.md` · `layer-integration.md` · `layer-patrol.md` · `layer-maestro.md` | cách viết, bẫy, checklist từng tầng; trỏ tới reference sâu |
| Test theo thư viện state | `flutter-testing` → `references/state-{bloc,riverpod,provider}.md`, `tool-bloc-test.md`, `rule-real-stack.md` (chạy code thật, chỉ giả dữ liệu) | mẫu theo quy tắc code thật |
| Phối hợp các tầng, thứ tự chạy, nightly | `flutter-testing` → `references/rule-combine.md`, `rule-regression.md` | dùng chung, hai bản build, lịch chạy, flaky |
| Thiếu `Semantics(identifier)` trong `lib/` | `flutter-testing` → `references/tool-maestro-selectors.md` mục "Quy trình thêm Semantics(identifier)" | giao thức sửa an toàn có duyệt |
| Thiết kế case, đọc test case sheet, "test thế nào cho đủ" | `flutter-test-case-design` | tư duy tester, kỹ thuật, oracle, bẫy pass oan, khi nào lệch quy tắc |
| Nhận test case sheet từ tester, làm theo lô | `flutter-test-from-cases` | hỏi key ≤ 10, cổng Đạt/Cần làm rõ, tự bổ sung bước thiếu có nhãn nguồn rồi mới hỏi người (kỳ vọng chỉ từ case/spec; nháp → `wip` → xác nhận → nightly), ngắt mạch sau 3 lần sửa, ghi nhận trạng thái |
| Review test trước khi bàn giao | `flutter-test-review` | lệnh + grep + đối chiếu nguồn + scorecard |
| Lập plan rồi chạy flow Maestro trên máy ảo (nếu dự án có module e2e-maestro) | `e2e-test-plan` → `e2e-test` | plan từ code, chạy, khôi phục theo bậc, lưu hồi quy |
| Dựng/duy trì cả bộ auto test của một tính năng (agent, nếu dự án có module e2e-agent) | `e2e-automation-testing` | khác `e2e-tester` = kiểm độc lập trong `/verify-task`; unit/widget giao `unit-tester` / `widget-tester` |
| Gate chặn merge, CI (nếu dự án có module ci) | `flutter-ci-gate` | |
| Hiệu năng | `flutter-performance` | |

Kiến thức đã giải quyết (bẫy thật, thuộc knowledge của dev-tools): `G-015, G-021, G-023…G-027`, `R-004` (chẩn đoán Patrol fail), `R-005` (test case sheet → auto test). Tìm: `dev memory search "<lỗi>"`.
