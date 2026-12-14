# Chạy test hằng ngày để không lọt regression

Nguồn: Flutter docs (CI + test mix), Very Good Ventures (random order, ratchet, mỗi bug fix kèm test), Google Testing Blog (test nhanh chặn merge, test chậm chạy sau/hằng đêm),
bài về flaky (retry che bug → cách ly + báo). Dòng ✔ = kit đã chạy kiểm chứng trên Flutter 3.47. Cấu trúc test: [rule-organization.md](rule-organization.md).

## Lịch chạy (rẻ → đắt)
| Khi | Chạy gì | Lệnh | Chặn merge? |
|---|---|---|---|
| Vòng lặp local | bỏ golden/slow/quarantine, không coverage, thứ tự ngẫu nhiên | `dev test run` · một file: `dev test run test/x_test.dart` | không |
| Trước commit / mỗi MR | analyze · **gate sửa-bug-có-test** · test + coverage + thứ tự ngẫu nhiên (loại quarantine) · diff coverage ≥ `MIN_COVERAGE` · **ratchet coverage tổng** · ui-lint · l10n | `dev check` (CI chạy cùng các bước: `quality-gate`); tuỳ chọn: Maestro `smoke` khi `E2E_IN_CHECK=true` | **có** |
| CI hằng đêm (Linux) | toàn bộ + analyze + leak tracking + lưu lcov/JUnit; job riêng chạy test quarantine | workflow `nightly-tests` / job `nightly_tests` | báo (Slack nếu có webhook) |
| Mac hằng đêm | như trên + Maestro + `integration_test` + Patrol (cuối cùng, nếu có `patrol_test/`); flow Maestro lỗi chạy lại 1 lần → FLAKY (Patrol không chạy lại); lịch sử 14 đêm | `dev e2e nightly` | báo |
`dev test run --mode mr|nightly|quarantine` chạy lại đúng các cờ đó ở máy bạn; kết quả JSON ở `.devtools/test/<mode>.json` (JUnit: `--junit report.xml`).

## Thứ tự ngẫu nhiên và seed
- Mặc định bật (`TEST_RANDOMIZE=true`): `flutter test --test-randomize-ordering-seed=random`. Runner in `Shuffling test order with --test-randomize-ordering-seed=<N>` ✔.
- Test đỏ khi shuffle = test phụ thuộc thứ tự/state chia sẻ. **Tái hiện bằng đúng seed** (✔ cùng seed → cùng thứ tự → cùng lỗi): `flutter test --test-randomize-ordering-seed=<N>`; báo cáo `dev test`/CI đã in sẵn lệnh này.
- Sửa gốc: state khởi tạo theo từng test, `setUp` trong `group`, bỏ `static` đổi giá trị (rule-organization.md §Quy tắc).
- Dự án cũ chưa sạch: tạm `TEST_RANDOMIZE=false` (hoặc `FLUTTER_TEST_ARGS`) rồi sửa dần; ưu tiên bật ở nightly trước, MR sau.

## Test lỗi: FAIL, FLAKY hay quarantine
Nguyên nhân flaky thường gặp: phụ thuộc thời gian thật (chữa bằng `fakeAsync`/`clock`/`pump(Duration)` hoặc chờ điều kiện), animation, thứ tự test, state static, mạng. Sửa gốc, không `retry`.
1. Test lỗi được **chạy lại 1 lần, cùng seed** – cả `dev test run` lẫn `dev check` (cùng một hàm phân loại), và `dev e2e nightly`. Lỗi lại = **FAIL** (tất định – sửa ngay). Qua = **FLAKY** (có nguyên nhân thật: thời gian, animation, thứ tự, mạng, race) ✔.
2. FLAKY **không được "cho qua"**: `TEST_FLAKY_POLICY=warn` (mặc định) báo mà không chặn; `fail` → FLAKY làm đỏ (nên bật khi suite đã sạch). Mọi FLAKY ghi vào `.devtools/test/flaky-history.json` (tối đa 200 bản ghi); `dev test flaky` liệt kê test chập chờn **≥3 lần/14 ngày** kèm gợi ý cách ly. Nightly còn có lịch sử nhiều đêm (`dev e2e history`, `E2E_FLAKY_QUARANTINE`).
3. **Quarantine** (chưa sửa kịp): `@Tags(['quarantine'])` đầu file, thêm một dòng ở `test/QUARANTINE.md` (lý do cụ thể, người sửa, **Từ ngày `YYYY-MM-DD`**). MR bỏ qua (`-x quarantine`) để không chặn oan; nightly chạy riêng **không chặn** và báo còn đỏ hay không ✔. `dev test quarantine` cảnh báo tag thiếu lý do/dòng thừa, mục **quá `QUARANTINE_MAX_DAYS`** (30) và số mục quá `QUARANTINE_MAX_COUNT` (0 = không giới hạn); `QUARANTINE_STRICT=true` → quá hạn làm lệnh thoát 1 và `dev check` đỏ (mặc định chỉ cảnh báo).
4. Sửa xong: gỡ tag + xoá dòng. Quá hạn chưa sửa → sửa gốc hoặc xoá test nếu không còn cần. **Không** dùng `retry:` hay `skip` để che.

## Sửa bug phải kèm test hồi quy (gate chặn)
- Là bản sửa lỗi khi: issue Jira là **Bug**, hoặc nhánh `fix/…`, hoặc commit/tiêu đề MR dạng `Fix: …`/`[KEY] fix …`/`fix(scope): …`; và diff đổi code nguồn (`lib/`).
- Yêu cầu diff có file đổi trong `test/`, `integration_test/`, `patrol_test/` hoặc `.maestro/flows/` (test hồi quy ở tầng thấp nhất tái hiện được lỗi; cố ý không có test: `[no-test: lý do]`). Không có → `dev check` và CI **chặn**.
- File test đổi phải có **ít nhất một dòng thêm không phải comment/dòng trống/import/ngoặc đơn lẻ** (`REQUIRE_TEST_STRICT_CONTENT=true`, mặc định) – sửa một comment không tính là có test. `false` → chỉ cần có file test đổi.
- Thật sự không test được (UI native, cấu hình): ghi vào commit/mô tả MR `[no-test: <lý do cụ thể ≥ 5 ký tự>]` – lý do hiện trong báo cáo để người duyệt đọc. Tắt cả dự án: `REQUIRE_TEST_FOR_FIX=false`.
- Giới hạn: gate kiểm **có đổi nội dung test** (không phải comment/import), không chứng minh test đó đỏ trước khi sửa – quy trình `fix-bug` (nếu dự án có)/`tdd` vẫn yêu cầu red → green.
- Kiểm "đỏ trước khi sửa" (tuỳ chọn, `REQUIRE_RED_BEFORE_FIX=off|warn|fail`, chưa đặt: `off` khi chạy tay, `warn` trong dev auto – chủ dự án chốt 2026-11-17; tốn thêm một lượt test): `dev check`/`finish` chạy file `test/…_test.dart` mới/đổi trên code merge-base (worktree tạm, bỏ phần sửa ngoài thư mục test) – phải có test đỏ; xanh hết → `warn` báo, `fail` chặn. Chỉ lỗi biên dịch trên base (thiếu file sinh `*.g.dart`, test gọi API chưa có) → không kết luận, chỉ cảnh báo. Không chạy `integration_test/`/Patrol/Maestro; monorepo chưa hỗ trợ. Bật kiểm này thì waiver `[no-test: …]` trong dev auto thành "Cần người quyết". ◻ chưa chạy trên dự án Flutter thật (chỉ kiểm bằng lệnh test giả).

## Coverage: diff + ratchet
- **Diff coverage** (dòng thay đổi ≥ `MIN_COVERAGE`, mặc định 85%) chặn code mới thiếu test.
- **Ratchet** chặn coverage TỔNG tụt: `coverage-baseline.json` (commit trong repo). Tạo/nâng: `dev coverage --update-baseline` (người chạy, giải thích trong MR). Tụt quá `COVERAGE_TOLERANCE` (0.5 điểm) → chặn. Không có file baseline → chỉ gợi ý tạo.
- Lưu ý: lcov của `flutter test` chỉ gồm file mà test đã import, nên số tổng dùng để **so sánh giữa các lần**, không phải độ phủ tuyệt đối. Coverage không chứng minh hết bug – chỉ chặn tụt.
- **Coverage thiếu:** `dev coverage --json` xem dòng chưa cover → thêm test cho nhánh đó. Không thêm test vô nghĩa chỉ để chạm dòng; code không test được (UI native, plugin) → báo cáo lý do thay vì hạ ngưỡng.
- Không tính file sinh tự động (`*.g.dart`, `*.freezed.dart`…): `COVERAGE_EXCLUDE`.

## Đọc kết quả và theo dõi
- Báo cáo test (✔): tóm tắt lỗi theo file, test chậm (top 10), `skip` không lý do, seed. CI: bước "Tóm tắt test" ghi vào `$GITHUB_STEP_SUMMARY`; GitLab hiện JUnit ở tab Tests.
- Tuần một lần xem: `dev e2e history` (flaky/lỗi lặp lại), danh sách quarantine, test chậm.
- Suite quá ~10 phút: chia shard `flutter test --total-shards N --shard-index i` ✔ (matrix N job trong CI, gộp lcov nếu cần).

## Chưa có (việc còn lại của chuẩn test)
Chỉ chạy test liên quan file đổi, mutation testing tự động (bước "thử phá" bằng tay đã có ở skill `flutter-test-review` mục B2 – chưa có công cụ `dev`), trần coverage theo lớp, kiểm "test mới đỏ trên commit gốc" cho integration/Patrol/Maestro và monorepo, gộp coverage từ `integration_test`.
