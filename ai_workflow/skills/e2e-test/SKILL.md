---
name: e2e-test
description: Chạy auto test app Flutter trên iOS Simulator / Android Emulator bằng Maestro THEO PLAN (E2E_PLAN.md từ e2e-test-plan) – giữ app chạy suốt phiên, sửa code thì hot reload, bước lỗi thì khôi phục theo bậc, chụp bằng chứng, lưu flow thành test hồi quy trong .maestro/. Dùng cho smoke/hồi quy luồng chính trên app THƯỜNG đã cài với backend dev/thật; luồng nhiều màn máy chủ thử → integration_test, native phức tạp → Patrol (skill flutter-testing).
argument-hint: <JIRA-KEY | mô tả cần kiểm tra> [ios|android]
allowed-tools: Read, Write, Edit, Glob, Grep, Bash(dev e2e *), Bash(dev perf start *), Bash(dev perf status *), Bash(dev perf reload *), Bash(dev perf restart *), Bash(dev perf stop *), Bash(maestro --device * test *), Bash(maestro --device * hierarchy *), Bash(maestro --device * hierarchy), Bash(maestro test *), Bash(maestro check-syntax *), Bash(maestro hierarchy *), Bash(git status *), Bash(git diff *), mcp__maestro__list_devices, mcp__maestro__inspect_screen, mcp__maestro__take_screenshot, mcp__maestro__run, mcp__maestro__cheat_sheet
---

# Auto test trên máy ảo: $ARGUMENTS

Máy ảo + Maestro chỉ cho **app debug theo flavor dev/stage trên máy local** (bản release-like chỉ khi dự án đã cấu hình), tài khoản TEST (`E2E_VAR_*`), không dữ liệu thật của khách hàng.

## 0. Có plan trước, rồi mới thao tác
- Đọc `.devtools/tasks/<KEY>/E2E_PLAN.md`. Chưa có → chạy skill `e2e-test-plan` trước (đọc code, mô phỏng từng bước).
- Trong lúc chạy, kết quả khác dự đoán của plan → **dừng, đọc code giải thích vì sao, cập nhật plan**, rồi mới làm tiếp.
  Không tap thử nhiều kiểu cho tới khi "ăn".

## 1. Chuẩn bị – build MỘT lần, giữ app chạy
1. `dev e2e doctor` – thiếu maestro/Xcode/emulator → dừng, đưa lệnh cài cho người dùng (không tự cài).
2. Nền tảng: theo tham số, mặc định `E2E_PLATFORM`. Bug chỉ có trên một nền tảng → test đúng nền tảng đó.
3. Chọn cách chạy app:
   - **Đang sửa code trong task (lặp sửa → test)**: `dev perf start --debug --device <id máy ảo>` – app chạy qua
     `flutter run` ngầm; sửa Dart xong `dev perf reload` là thấy ngay, **không build/cài lại, không login lại**.
   - **Chỉ kiểm tra bản đã xong / chạy hồi quy**: `dev e2e boot <platform>` → `dev e2e build <platform>` (build + cài 1 lần).
4. Chưa có `.maestro/` → `dev e2e init`.

## 2. Sửa code giữa chừng – reload, restart hay build lại?
| Thay đổi | Làm gì | Không làm |
|---|---|---|
| Code Dart trong widget/state/service (UI, logic, text) | `dev perf reload` (giữ màn hình + login) | build lại, mở lại app |
| `main()`, `initState` của màn đang mở, biến static/global, khởi tạo Provider/DI, bảng route, đổi kiểu enum/const | `dev perf restart` (mất state, giữ bản cài) rồi về checkpoint | `dev e2e build` |
| Native (Swift/Kotlin), `pubspec.yaml`, asset mới, Info.plist/AndroidManifest, flavor, `--dart-define` | `dev perf stop` → `dev perf start --debug` (hoặc `dev e2e build`) | hot reload (không có tác dụng) |
| Chỉ sửa flow Maestro/plan | chạy lại từ checkpoint gần nhất | mở lại app |
Reload báo rejected/lỗi → đọc lỗi, thử restart; vẫn lỗi → build lại. Sau reload/restart chụp màn hình xác nhận trạng thái.

## 3. Thao tác & xác minh theo plan
- Maestro MCP (`mcp__maestro__*`): `inspect_screen` → `run` (lệnh YAML ngắn: tapOn, inputText, scrollUntilVisible,
  extendedWaitUntil, assertVisible) → `take_screenshot` ở mỗi checkpoint/assert. Không chắc cú pháp → `cheat_sheet`
  hoặc `.claude/skills/flutter-testing/references/tool-maestro-yaml.md` (mẫu ✔ = đã chạy thật trên iOS Simulator; Android chưa kiểm chứng lại – xem ghi chú đầu file đó).
  Không có MCP: flow `.maestro/flows/<key>_<mô tả>.yaml` + `dev e2e run <file>`.
- **Chọn phần tử = `id:`** (`Semantics(identifier:)`; Maestro không thấy `Key`) – quy ước, bẫy, cách đọc hierarchy:
  `.claude/skills/flutter-testing/references/tool-maestro-selectors.md`. Muốn biết màn hình đang có gì: `dev e2e ids --live`
  (gọn: id | nhãn | bounds) thay cho `maestro hierarchy` (JSON rất dài). Không thấy id → widget chưa bọc Semantics: thêm vào `lib/`
  (trong task này) + `dev perf reload`, không tap theo toạ độ/text mong manh.
- Dùng để khám phá cách thao tác cho **case manual thiếu bước** (`flutter-test-from-cases/references/complete-steps.md`): chỉ ghi vào nháp `.maestro/CASE_DRAFTS/<Mã>.md` với nhãn `[live: <ngày>, ảnh <đường dẫn>]` cho CÁCH thao tác/selector; **không bao giờ** dùng điều app đang hiển thị làm nguồn kỳ vọng (kỳ vọng chỉ từ case/spec/AC).
- Đóng bàn phím: `pressKey: Enter` (`hideKeyboard` lỗi trên iOS với Flutter TextField). Sau `launchApp` luôn `extendedWaitUntil` phần tử đầu.
- Đang dùng phiên `dev perf start`: flow **không** `launchApp` mặc định (kill app → mất kết nối hot reload) – dùng
  `launchApp: {stopApp: false}` hoặc bỏ hẳn. `clearState: true` CHỈ cho luồng cần cài mới/đăng nhập/onboarding.
- Chờ theo điều kiện (`extendedWaitUntil visible … timeout`), không `sleep` cố định. Assert hệ quả nghiệp vụ (bản ghi mới
  với giá trị duy nhất xuất hiện), không chỉ "không crash".

## 4. Bước lỗi → khôi phục theo bậc (rẻ trước, tối đa 2 lần/bước)
1. **Nhìn**: `inspect_screen` + screenshot – màn hình thật đang ở đâu, khác plan chỗ nào (dialog quyền? bàn phím? loading? lỗi API?).
2. **Gỡ tại chỗ**: chờ thêm theo điều kiện, cuộn, đóng bàn phím/dialog, bấm "Thử lại" của app.
3. **Về checkpoint gần nhất** bằng điều hướng trong app (back, tab) – không mở lại app.
4. **Deep link** thẳng tới màn hình (`openLink`; nếu dự án có skill `flutter-push-deeplink` thì xem ở đó) nếu app hỗ trợ.
5. **Mở lại app giữ dữ liệu**: `stopApp` + `launchApp: {stopApp: false}` / `dev perf restart` – vẫn đăng nhập.
6. **Cuối cùng**: `clearState` + login lại – chỉ khi state hỏng hoặc test cần cài mới.
Sau 2 lần ở một bước vẫn lỗi → **dừng thử**, phân loại: *bug app* (đọc code, có bằng chứng) / *plan sai* (sửa plan) /
*môi trường* (mạng, backend dev, dữ liệu tài khoản) → ghi BLOCKED kèm ảnh, chạy tiếp các bước **độc lập** khác, không chạy lại
toàn bộ luồng từ đầu.

## 5. Lưu thành test hồi quy
- Assert phần tử của màn hình ĐÍCH (không `notVisible` hint text – luôn đúng khi ô có chữ). **Đọc ảnh chụp cuối trước khi tin PASS** (G-015).
- Nhãn thật: `dev e2e ids --live` (tab Flutter: `"Orders\nTab 2 of 4"` → regex `'Orders[\s\S]*'`, hoặc đặt `id:` cho tab). Text đa ngôn ngữ: `"Login|Inloggning"`.
- Flow đã xác minh → `.maestro/flows/<key>_<mô tả>.yaml`, chia setup (subflow login / điều hướng tới checkpoint) – thao tác – assert;
  selector `id:` ưu tiên; không hardcode secret (`${PASSWORD}`). Tag: `[smoke, regression]` cho luồng chính (≤ 5 phút
  tổng cho smoke), `[regression]` cho case còn lại – nightly chạy cả hai; flow tự đứng được (không dựa vào flow trước).
- Thêm 1 dòng vào `.maestro/TEST_CASES.md` (mã `ABC-NNN` | đường dẫn flow | tag | AC/KEY kiểm tra | dữ liệu cần) –
  nightly báo lỗi theo mã này. Case có bước AI bổ sung mà người chưa xác nhận: giữ tag `wip`, chưa vào sổ/nightly (`flutter-test-from-cases`).
- `dev e2e lint` trước khi chạy: id gõ sai/chưa có trong `lib/` (cả dạng `{id: x}` một dòng), thiếu `appId`/`tags`, flow lệch `TEST_CASES.md`; có `maestro` thì tự chạy thêm `maestro check-syntax` (offline, bắt lệnh/thuộc tính Maestro sai; chạy riêng: `maestro check-syntax <flow>`).
- Chạy lại cả flow bằng `dev e2e run <file>` – PASS ổn định 2 lần liên tiếp mới coi là test; pass ở lần thử lại = flaky, ghi chú.
- Flow nightly báo FLAKY/FAIL nhiều đêm (`dev e2e history`) mà chưa sửa được ngay → thêm tag `quarantine` (bị bỏ qua) và ghi lý do
  ở cột Ghi chú của TEST_CASES.md; sửa xong gỡ tag.

## 6. Báo cáo
- Bảng: bước/AC | Kết quả (PASS/FAIL/BLOCKED/THỦ CÔNG) | Ảnh (`.devtools/e2e/<thời điểm>/…`) | Ghi chú (bug app / plan / môi trường).
- Số lần reload/restart/build lại đã dùng và lý do (để thấy có lạm dụng mở lại app không).
- Flow đã thêm, lệnh chạy lại; điều không kiểm tra được trên máy ảo (push thật, camera, thanh toán, hiệu năng) → người dùng kiểm tra máy thật.
- Cần thao tác native mà Maestro không làm ổn định (hộp thoại quyền, thông báo, về Home rồi mở lại app) VÀ dự án đã có `patrol_test/` → viết ở Patrol
  (skill `flutter-testing`, `references/layer-patrol.md`), đừng nhân đôi kịch bản; Patrol gỡ app khi xong nên chạy sau Maestro rồi cài lại app thường (`dev e2e build`) nếu còn flow cần chạy.
- Xong: `dev perf stop` (nếu dùng) / `dev e2e shutdown` nếu không cần nữa (chỉ tắt máy do `dev e2e boot` bật; `--all` tắt MỌI máy – hook chặn, người dùng tự chạy). Bẫy mới (selector, dialog, timing) → ghi memory (hook auto-memory sẽ nhắc).
