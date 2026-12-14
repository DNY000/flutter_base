# Viết flow Maestro (YAML) chuẩn

Nguồn: https://docs.maestro.dev (commands, selectors, flow configuration; nền tảng Flutter: https://docs.maestro.dev/get-started/supported-platform/flutter) + **chạy thật** trên app mẫu (Maestro 2.12.0, iOS Simulator 26.5,
Android Emulator). Dòng ghi ✔ = đã chạy PASS (✔ iOS = chỉ iOS Simulator 26.5, chưa thử Android); ◻ = theo docs, chưa chạy trong kiểm chứng của kit.
Cách chọn phần tử (`id:` / `text:`) và bẫy Semantics: [tool-maestro-selectors.md](tool-maestro-selectors.md). Không chắc cú pháp một lệnh
→ MCP `cheat_sheet`, `maestro check-syntax <flow>` (offline) hoặc https://docs.maestro.dev/reference/commands-available.

## Khung một flow
```yaml
appId: ${APP_ID}            # bắt buộc; APP_ID do dev e2e truyền (E2E_APP_ID_IOS / E2E_APP_ID_ANDROID)
name: Đăng nhập tài khoản TEST   # tên trong báo cáo JUnit/nightly (không có thì lấy tên file)
tags:                       # smoke = luồng chính (≤ 5 phút tổng), regression = còn lại, quarantine = tạm bỏ qua
  - smoke
  - regression
onFlowComplete:             # ✔ chạy cuối flow dù pass hay fail (chụp ảnh bằng chứng)
  - takeScreenshot: end_state
---                         # phần trên = cấu hình, phần dưới = lệnh
- launchApp:
    clearState: true
- runFlow: ../subflows/login.yaml
- assertVisible:
    id: "home_screen"
```
Đặt flow trong `.maestro/flows/`, dùng lại trong `.maestro/subflows/` (không nằm trong `flows/` nên không bị chạy như test độc lập),
script JS trong `.maestro/scripts/`. `config.yaml` chỉ chạy `flows/**`. Mỗi flow **tự đứng được** (không dựa flow chạy trước).

## Bộ lệnh dùng hằng ngày
| Việc | Lệnh | Ghi chú |
|---|---|---|
| Mở app | `launchApp: {clearState: true}` ✔ | cài mới (login/onboarding). Phiên hot reload (`dev perf start`) → `launchApp: {stopApp: false}` ✔ hoặc bỏ hẳn: kill app làm mất kết nối |
| Cấp quyền trước | `launchApp: {permissions: {all: allow}}` ✔ | hoặc từng quyền `notifications: allow`, `location: allow`… – khỏi dính dialog hệ thống |
| Chờ theo điều kiện | `extendedWaitUntil: {visible: {id: x}, timeout: 20000}` ✔ | **luôn** chờ phần tử đầu tiên sau `launchApp` (lần đầu app dựng chậm → `tapOn` ngay có thể lỗi) |
| Chạm | `tapOn: {id: x}` ✔ / `tapOn: "Nhãn"` | text là regex khớp NGUYÊN chuỗi |
| Nhập | `tapOn` ô → `inputText: ${EMAIL}` ✔ | nhập vào ô đang focus; mật khẩu lấy từ `${PASSWORD}` |
| Đóng bàn phím | **`pressKey: Enter`** ✔ | `hideKeyboard` ✔ trên Android nhưng **LỖI trên iOS** với Flutter TextField ("Couldn't hide the keyboard"); chạm vùng trống không đóng được (Flutter không unfocus). Ô nhiều dòng: Enter xuống dòng → dùng `tapOn: {id: Done}` (iOS) hoặc nút Xong của app. TextInputAction.next chuyển ô thay vì đóng |
| Cuộn tới phần tử | `scrollUntilVisible: {element: {id: x}, timeout: 30000}` ✔ | list lười chỉ dựng phần nhìn thấy; dùng id có khoá ổn định |
| Assert | `assertVisible: {id: x}` ✔, `assertNotVisible` | assert màn hình ĐÍCH. `assertVisible` tự thử lại tới hết timeout mặc định |
| Điều kiện | `runFlow: {when: {visible: {id: login_email}}, file: ../subflows/login.yaml}` ✔ | chỉ đăng nhập nếu đang ở màn đăng nhập; có cả `notVisible`, `platform`, `true` (JS) |
| Lặp / thử lại | `repeat: {times: 3, commands: [...]}` ✔, `retry: {maxRetries: 2, commands: [...]}` ✔ | `retry` chỉ cho MỘT thao tác chập chờn ĐÃ biết lý do (`maxRetries` 0–3), không bọc cả flow, không che flow lỗi (docs Maestro: anti-pattern) |
| Subflow | `runFlow: ../subflows/login.yaml` ✔ | dùng chung biến (`EMAIL`, `APP_ID`…) của flow gọi; truyền thêm: `runFlow: {file: …, env: {TAB: x}}` |
| Giá trị duy nhất | `runScript: ../scripts/unique.js` ✔ → `${output.suffix}` | để assert đúng bản ghi vừa tạo |
| Biểu thức | `assertTrue: ${output.suffix.length > 5}` ✔ | JS; `evalScript`, `copyTextFrom` ✔ (`${maestro.copiedText}`) |
| Ảnh / video | `takeScreenshot: ten` ✔, `startRecording: ten` … `stopRecording` ✔ (✔ iOS: flow LỖI giữa chừng vẫn để lại file .mp4, ~260 KB cho 26 giây) | lưu trong thư mục bằng chứng `.devtools/e2e/<thời điểm>/…`. **Đọc ảnh cuối trước khi tin PASS (G-015)** |
| Điều hướng hệ thống | `back` ✔, `pressKey`, `openLink` (✔ https; ✔ iOS scheme riêng của app, cả app đang chạy lẫn đã tắt – iOS thỉnh thoảng hiện hộp thoại "Open in …?" nên thêm `tapOn: {text: "Open", optional: true}`; Android ◻) | deep link: skill flutter-push-deeplink |
| Máy ảo | `setPermissions` ✔ iOS, `setLocation` ✔ iOS (app nhận đúng toạ độ; cần quyền vị trí đã cấp), `addMedia` và `setOrientation` (iOS: lệnh chạy không lỗi, hiệu ứng chưa xác nhận ◻), `setAirplaneMode: enabled\|disabled`, `setDarkMode: enabled\|disabled`, `toggleDarkMode`, `assertDarkMode`/`assertLightMode` (Maestro ≥ 2.9; giá trị `true/false` bị `maestro check-syntax` báo "Parsing Failed" ✔; chạy trên máy ảo ◻) | xem docs; mô phỏng điều kiện khó (mất mạng, dark mode) |
| Tắt đồng hồ/dữ liệu động | `waitForAnimationToEnd` ✔ iOS (animation 8 giây: lệnh chờ ~5 giây còn lại rồi mới đi tiếp) | **chỉ** khi không có animation lặp vô hạn (loading spinner) – nếu có sẽ treo tới hết timeout. Ưu tiên `extendedWaitUntil` theo phần tử |

## Biến và bí mật
- `${APP_ID}` do `dev e2e` truyền. Biến khác: `E2E_VAR_<TÊN>=…` trong `.devtools.env` (không commit) → `${TÊN}` trong flow.
- Không viết mật khẩu/token vào flow. Flow không in giá trị biến.
- Biến trong `id:` (`id: home_item_${ID}`) được `dev e2e lint` bỏ qua (không biết giá trị lúc lint).

## Anti-pattern → cách đúng
| Đừng | Làm |
|---|---|
| `assertNotVisible: <hint text>` để chứng minh đã qua màn (luôn đúng khi ô có chữ) | `extendedWaitUntil visible` phần tử màn ĐÍCH (G-015) |
| `tapOn: "Hồ sơ"` cho tab | `tapOn: 'Hồ sơ[\s\S]*'` (nhãn tab là `"Hồ sơ\nTab 2 of 3"`) hoặc `id:` |
| `assertVisible: {id: x, text: y}` trên nút bọc `Semantics(identifier)` (hai node riêng) | chọn một trong hai; muốn cả hai → cho `Semantics(identifier:, label:, button: true)` cùng một node |
| `hideKeyboard` | `pressKey: Enter` |
| Toạ độ `point: "50%,80%"` | `id:`; thật cần thì ghi lý do trong comment |
| Chờ cố định / lặp `tapOn` tới khi "ăn" | `extendedWaitUntil` + sửa nguyên nhân (phần tử bị che? chưa dựng?) |
| Text theo ngôn ngữ (`"Login"`) trong app nhiều ngôn ngữ | `id:`; hoặc `'(Login|Đăng nhập)'` tạm thời |
| `clearState` ở mọi flow trong phiên hot reload | chỉ flow cần cài mới; còn lại `stopApp: false` + `runFlow when` |
| Flow dài làm tất cả | tách subflow (đăng nhập, điều hướng), mỗi flow một mục đích, assert hệ quả nghiệp vụ cuối |
| `retry` bọc cả flow cho qua | tìm nguyên nhân flaky; nightly sẽ báo FLAKY và `dev e2e history` theo dõi |

## Quy trình viết một flow mới (Claude và người)
1. Có `E2E_PLAN.md` (skill `e2e-test-plan` nếu dự án có) – biết từng bước, id, nhánh.
2. Mở đúng màn hình → `dev e2e ids --live` xem id/nhãn thật → khớp với plan.
3. Viết flow ngắn bằng `id:`; `maestro check-syntax .maestro/flows/x.yaml` (offline, bắt lệnh/thuộc tính sai; `dev e2e lint` đã tự chạy khi có `maestro`) → `dev e2e lint` (id có thật trong `lib/`? cả dạng một dòng `{id: x}`) → chạy 1 flow (`dev e2e run .maestro/flows/x.yaml`).
4. Xem ảnh chụp cuối; PASS ổn định **2 lần liên tiếp** mới thêm vào `TEST_CASES.md`.

## Tính năng AI / đám mây của Maestro – KHÔNG bật mặc định
`assertWithAI`, `assertNoDefectsWithAI`, `extractTextWithAI`, `maestro test --analyze` và **Maestro Cloud** gửi ảnh chụp/hierarchy
của app ra ngoài máy (có thể chứa dữ liệu khách hàng). Chỉ dùng khi người dùng yêu cầu rõ và app chỉ chứa dữ liệu TEST.
Rào hiện có (✔ test cách ly, ◻ chưa thử trong phiên Claude thật): hook `guard-bash.sh` chặn cờ `--analyze` của maestro; hook `guard-maestro-mcp.py`
chặn `mcp__maestro__run` khi lệnh (hoặc file flow được truyền vào) có `*WithAI`; `dev e2e lint` CẢNH BÁO `*WithAI` và `http.*`/`fetch(` trong flow/script
(không chặn – có dự án gọi API test để nạp dữ liệu). Chưa có rào cho `*WithAI` trong flow chạy bằng `Bash(maestro test *)` (được cho phép sẵn) hay
trong subflow/script được flow gọi lồng: kiểm tay `grep -rnE 'WithAI|http\.|fetch\(' .maestro` trước khi chạy flow do người khác/AI viết.
`assertScreenshot` (so ảnh) chỉ nên dùng sau khi cố định status bar (iOS hiện giờ thật trong ảnh) và dữ liệu.
Cờ/biến môi trường telemetry của Maestro đã bị `dev e2e` tắt sẵn.

## Báo cáo và bằng chứng (đã chạy)
- `dev e2e run` → JUnit `report.xml` + `maestro.log` + ảnh/video từng flow trong `.devtools/e2e/<thời điểm>/`.
- HTML: `dev e2e run --report html` (hoặc `E2E_REPORT=html`) ✔ → `report.html` cạnh ảnh/video (báo cáo nhẹ, cần mạng để tải CSS bootstrap khi mở). Maestro chỉ xuất MỘT định dạng mỗi lần
  chạy nên khi chọn html thì KHÔNG có `report.xml`; tóm tắt PASS/FAIL do `dev e2e` đọc từ chính file HTML. Nhiều máy ảo song song: `dev e2e run --shards N` (map sang
  `maestro --device a,b test --shard-split N`; `--shard-mode all` → `--shard-all N`) ◻ chưa chạy với nhiều máy thật – lệnh được dựng đúng và thiếu máy thì báo lỗi rõ (kiểm bằng test). Khi chạy shard, đặt tên ảnh chụp theo `${MAESTRO_SHARD_INDEX}`/`${MAESTRO_DEVICE_UDID}` để không ghi đè nhau (📖 docs Maestro).
- Maestro 2.12.0 còn có `--format html-detailed` (✔ có trong `maestro test --help`; `dev e2e run --report` chưa hỗ trợ giá trị này – chỉ `junit`/`html`) và hook `onFlowStart`/`onFlowComplete` khai báo ở phần đầu flow, trên dòng `---` (📖 docs; `onFlowComplete` chạy cả khi flow lỗi; hook chậm làm chậm cả bộ vì chạy ở MỌI flow). Bản 2.12.1 (sửa `tapOn`/`openLink` làm chậm tap trên Android khi `appId` nội suy `${...}`) có trong CHANGELOG Maestro; template CI vẫn ghim 2.12.0 – nâng pin là quyết định có chủ đích sau khi chạy thử.
