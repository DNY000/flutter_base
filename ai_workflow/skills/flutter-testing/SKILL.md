---
name: flutter-testing
description: 'Chuẩn test Flutter của team – QUY ĐỊNH phân tầng (unit / widget / golden / integration / Patrol / Maestro), cây quyết định "test này ở tầng nào", test hồi quy cho bug, quy tắc chạy code THẬT chỉ giả dữ liệu (cấm fake/mock lớp lib/), tag, flaky, coverage. Dùng khi viết/sửa test, test đỏ/flaky, gate báo thiếu test. Thiết kế case → flutter-test-case-design; case sheet → flutter-test-from-cases.'
---

# Flutter testing – hub (chuẩn của team)

Đọc hub này trước, rồi Read đúng `references/layer-<tầng>.md` của tầng sắp viết (bảng "Việc → đọc gì" cuối file). Tổng quan (tên, thư mục, lệnh, gate): `docs/ai/auto-test-overview.md`.

## Phân tầng – QUY ĐỊNH (đọc trước khi viết test)
Sáu tầng, mỗi tầng một việc. **Mỗi hành vi chỉ test ở MỘT tầng – tầng thấp nhất kiểm được nó**; tầng cao chỉ kiểm phần "ghép nối" mà tầng thấp không với tới.

| Tầng | Kiểm CÁI GÌ | KHÔNG kiểm | Công cụ · thư mục · khi chạy |
|---|---|---|---|
| **1 Unit** | Logic không dính giao diện: state, repository/service (map JSON, lỗi, retry, cache), model, validator. Dart VM, code THẬT + dữ liệu thử | Render, điều hướng, plugin/native | `flutter_test` + `bloc_test` · `test/<như lib>/x_test.dart` · mọi MR |
| **2 Widget** | MỘT màn/component theo từng trạng thái (loading/empty/error/data), tap/nhập, validate, overflow, a11y, l10n; state/repo THẬT | Logic sâu, nhiều màn, pixel, native | `testWidgets` + `pumpApp` · `x_widget_test.dart` · mọi MR |
| **3 Golden** | Giao diện không đổi ngoài ý muốn: component dùng chung, màn chính, dark mode, chữ dài | Hành vi, logic | Alchemist · `x_golden_test.dart`, `goldens/ci/` · mọi MR |
| **4 Integration** | Luồng **nhiều màn** trong app: điều hướng, route guard, state sống qua nhiều màn, lưu storage rồi mở lại. Máy ảo, app thật + API dev/máy chủ thử | OS native, backend thật, chi tiết UI từng màn | `integration_test` · `integration_test/` · hằng đêm |
| **5 Patrol** *(tuỳ chọn)* | Flutter **cộng thao tác OS trong test Dart**: hộp thoại quyền, thông báo, về Home rồi mở lại, WebView, Wi-Fi. Bản build kiểm thử riêng | Flutter thuần, chi tiết UI, smoke app đã cài | Patrol · `patrol_test/` · hằng đêm, **sau** Maestro |
| **6 Maestro** (E2E) | App **thường đã cài** như người dùng: smoke/hồi quy luồng chính, **backend dev/stage thật** | Logic, case biên, chi tiết UI, native phức tạp | Maestro · `.maestro/flows/`, tag `smoke`/`regression` · `smoke` mỗi MR (tuỳ chọn), đủ bộ hằng đêm |

**Kim tự tháp:** unit ≫ widget > golden > integration > Patrol ≈ Maestro.

### Cây quyết định – "test này đặt ở tầng nào?" (dừng ở câu đầu tiên trả lời "có")
1. Chỉ logic/dữ liệu, không cần vẽ giao diện? → **Unit**.
2. Hiển thị/tương tác của MỘT màn hay component với state thật (dữ liệu thử)? → **Widget** (cần kiểm pixel thì thêm **Golden**).
3. Nhiều màn chạy cùng nhau trong app (API dev/máy chủ thử)? → **Integration**.
4. Cần điều khiển OS (quyền, thông báo, Home, WebView, Wi-Fi…) ngay trong test Dart? → **Patrol**.
5. Cần kiểm app đã cài như người dùng thật, backend thật hoặc bản build thật? → **Maestro**.
Một case có thể cần hai tầng, mỗi tầng kiểm phần RIÊNG. Ví dụ, bảng chọn tầng theo AC, ca khó: `references/rule-layers.md`.
Nếu dự án có skill `flutter-monorepo`: test nằm trong từng package; `flutter-firebase`: Firebase Emulator; `flutter-social-login`: hộp thoại đăng nhập nằm ngoài app → kiểm tay.

## Quy tắc: chạy code thật, chỉ giả dữ liệu (chủ dự án quyết 2026-11-11)
Test dùng Cubit/Bloc/Notifier, repository, router, widget THẬT, nối như trong app; chỉ DỮ LIỆU đầu vào là dữ liệu thử.
- **CẤM:** `Fake<X>`/`Mock<X>` thay lớp `lib/`, `MockCubit`/`whenListen`, `when(() => repo.x())`, bơm state (`emit`/`overrideWith`), widget thay thế. `dev test lint` TS009 báo (dự án mới: FAIL; cũ: WARN).
- **Ranh giới I/O = dữ liệu thử:** mạng = API dev thật hoặc máy chủ thử localhost (`TestApiServer`); storage thật (DB tạm); plugin native = channel trả dữ liệu mẫu; Firebase = Emulator; **giờ ĐƯỢC tua** (`fakeAsync`, `package:clock`, `pump(Duration)`, giờ cố định ở ranh giới), HTTP thật vẫn chờ thật.
- loading/empty/error: để nguồn dữ liệu trả đúng tình huống (`server.respond(...)`), code thật tự đi tới trạng thái. Test mạng gắn `@Tags(['network'])`. Helper (`resolveApiBaseUrl`, `allowRealHttp`, `pumpUntil`), ví dụ: `references/rule-real-stack.md`.

## Quy tắc đi kèm (cốt lõi)
- **Không trùng:** một kịch bản không viết ở cả Patrol lẫn Maestro hay integration lẫn Maestro; phần đã chắc ở unit/widget không kéo lên tầng cao.
- **Mỗi bug fix** kèm một test ở tầng THẤP NHẤT tái hiện được lỗi (đỏ trước, xanh sau); gate CI chặn bản sửa lỗi không đụng test (`references/rule-regression.md`).
- Test plan trong `ANALYSIS.md` ghi **tầng** cho từng AC. Thứ tự red → green: skill `tdd`.
- **Tên và chỗ đặt:** `test/<như lib>/x_test.dart`, widget `*_widget_test.dart`; `test('khi <điều kiện> thì <kết quả>')`, một hành vi một test, assert cụ thể (`references/rule-organization.md`).
- **Tất định:** tua giờ bằng `fakeAsync`/`clock` hoặc chờ điều kiện (poll + timeout) khi chạm I/O thật; không `Future.delayed` cố định; không phụ thuộc thứ tự chạy; dispose mọi controller tự tạo; flaky → sửa gốc, không `retry`.
- **Chọn phần tử:** `Key` hoặc type đủ cho widget/integration/Patrol; Maestro **không thấy `Key`** → `Semantics(identifier)`: `references/tool-maestro-selectors.md`.
- **Gate:** `dev check` = analyze sạch, mọi test xanh, **diff coverage ≥ `MIN_COVERAGE`**. Test chậm/cần máy ảo để ở `integration_test/`, không `test/`.

## Việc → đọc gì
Tên file trong `references/`: `layer-*` = cách viết MỘT tầng (đọc trước) · `tool-*` = một công cụ · `rule-*` = quy tắc nhiều tầng · `state-*` = theo thư viện state.

| Việc | Đọc |
|---|---|
| Chọn tầng, ví dụ, ca khó, dấu hiệu đặt nhầm tầng | `references/rule-layers.md` |
| Unit test (state, repository, model; plugin ném `MissingPluginException`; `fakeAsync`) | `references/layer-unit.md` + state theo thư viện: `state-bloc.md` / `state-riverpod.md` / `state-provider.md` (theo `CLAUDE.md`) |
| Chạy code thật, chỉ giả dữ liệu: ranh giới I/O, `TestApiServer`, API dev, dọn dữ liệu, TS009; `fakeAsync` (debounce/timeout/retry/hết hạn) | `references/rule-real-stack.md` |
| `blocTest` trên Bloc/Cubit thật (mocktail chỉ ở ranh giới) | `references/tool-bloc-test.md` |
| Widget test, `pumpApp`, overflow, a11y; golden Alchemist; dữ liệu xấu | `references/layer-widget.md` · `tool-golden-alchemist.md` · `rule-hostile-data.md` |
| Integration test (`buildApp`, id, pump, bẫy) | `references/layer-integration.md` (+ `rule-determinism.md` cho máy ảo/app xác định) |
| Thao tác native trong test Dart (quyền, thông báo, WebView) | `references/layer-patrol.md` → `tool-patrol.md` |
| Flow Maestro `.maestro/*.yaml` | `references/layer-maestro.md` → `tool-maestro-selectors.md`, `tool-maestro-yaml.md`, `rule-determinism.md`; skill `e2e-test-plan`/`e2e-test` (nếu có) |
| Thiếu `Semantics(identifier)` trong `lib/` | `references/tool-maestro-selectors.md` (mục quy trình thêm) |
| Phối hợp các tầng cho một tính năng, id/helper dùng chung, thứ tự chạy | `references/rule-combine.md` |
| Thư mục `test/`, `dart_test.yaml`, tag, lệnh `flutter test` | `references/rule-organization.md` |
| Lịch chạy, flaky/quarantine, gate bug-fix, coverage thiếu | `references/rule-regression.md` |
| Leak controller/FocusNode | `references/tool-leak-test.md` |
| Thiết kế case · làm theo test case sheet · review test trước khi bàn giao | skill `flutter-test-case-design` · `flutter-test-from-cases` · `flutter-test-review` |
Agent: `unit-tester`, `widget-tester` (tầng 1–3); nếu dự án có: `e2e-tester` (tầng 4–6), `e2e-automation-testing` (chủ bộ auto test).

## Kiểm tra xong
- [ ] Mỗi hành vi ở đúng MỘT tầng (thấp nhất); không kịch bản trùng giữa tầng cao.
- [ ] Bug fix có test đỏ-trước-xanh-sau; không Fake/Mock/state giả cho lớp `lib/` (`dev test lint` sạch TS009); không `retry`/`skip` trần.
- [ ] `dev test run` xanh (cả thứ tự ngẫu nhiên); `dev check` đạt diff coverage; chưa chạy được thì ghi "chưa chạy".
