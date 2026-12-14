# DevTools: mở biểu đồ, thao tác app khi ghi, đọc biểu đồ, đọc timeline qua VM service

Tách từ SKILL.md (nguyên văn phần "Mở biểu đồ", mục 2 "Đọc DevTools" và 2b). Đo cho đúng chuẩn/ngân sách frame/mẫu báo cáo: `measure-and-read.md`; cách sửa theo triệu chứng: `symptom-playbook.md`.

## 1. Mở biểu đồ và thao tác trên app trong lúc DevTools ghi
**Mở biểu đồ – theo công cụ đang có, ưu tiên từ trên xuống:**
1. Có công cụ trình duyệt (Claude in Chrome `mcp__claude-in-chrome__*` hoặc trình duyệt trong app `mcp__Claude_Browser__*`):
   nạp skill tương ứng (`chrome-browser` / `built-in-browser`) → mở link **performance** từ `dev perf status` trong tab mới →
   chụp màn hình và đọc trực tiếp (mục 2).
2. Không có → `dev perf open performance` (mở trình duyệt của người dùng), nhờ người dùng thao tác + chụp màn hình
   biểu đồ dán vào chat; Claude đọc ảnh. Song song chạy đo tự động (mục 3) để có số liệu Claude tự đọc được.

**Thao tác trên app trong lúc DevTools ghi** (DevTools tự ghi frame khi đã kết nối):
- Máy ảo (iOS Simulator, Android emulator) và Android máy thật: Claude tự thao tác bằng Maestro – Maestro MCP
  (`mcp__maestro__run` với scroll/tap) hoặc `maestro --device <id> test <flow>.yaml` (flow như skill `e2e-test` nếu dự án có).
- iOS máy thật: Maestro không hỗ trợ → nhờ người dùng làm đúng kịch bản ("vào màn X, cuộn danh sách lên xuống 5 lần, mở/đóng
  chi tiết 3 lần") rồi trả lời "xong"; hoặc dùng đo tự động ở mục 3 (integration test tự thao tác).
- Cùng một kịch bản cho trước và sau khi sửa.

## 2. Đọc DevTools (chụp màn hình rồi phân tích)
**Performance → Flutter frames chart** (mỗi frame 2 cột: UI và Raster; đường ngang = budget 16ms ở 60Hz / 8ms ở 120Hz):
- Cột **đỏ** = frame giật (vượt budget). Đếm số frame đỏ / tổng; ghi UI ms và Raster ms của các frame đỏ.
- Đỏ ở cột **UI** → Dart: build/layout/logic quá nặng. Đỏ ở cột **Raster** → GPU: clip, opacity, shadow, saveLayer, ảnh lớn.
- Màu đỏ đậm riêng (shader compilation) chỉ ở lần đầu animation – chỉ còn gặp khi chạy Skia (Android < API 29 hoặc `--no-enable-impeller`;
  Impeller mặc định trên iOS và Android API 29+ từ Flutter 3.27) → vấn đề renderer, không phải code màn hình.
- Click 1 frame đỏ → tab **Timeline Events** (dải sự kiện: Build, Layout, Paint, hàm Dart dài) và **Frame Analysis**
  (DevTools tự gợi ý: "UI work dominated by Build/Layout", "saveLayer", "intrinsic operations"…) → chụp và trích lại gợi ý.
- **Enhance Tracing** → bật *Track widget builds* (và *layouts/paints* khi cần) → ghi lại thao tác → Timeline Events hiện
  tên widget đang build trong frame chậm. Bật xong nhớ tắt (làm chậm thêm).
- **More debugging options** (render clip/opacity/physical shape layers): tắt thử từng loại → frame raster hết đỏ ⇒ đúng thủ phạm.
- **Rebuild stats** (khi chạy `--debug`): widget nào rebuild nhiều bất thường.

**CPU Profiler**: Record → làm thao tác chậm → Stop → **Bottom Up** (hàm tốn thời gian nhất, lọc "Hide core Dart libraries") /
Flame chart. Dùng cho mở màn hình chậm, parse JSON, tính toán nặng.

**Memory**: GC → *Take snapshot* → vào/ra màn hình nghi ngờ 5 lần → GC → snapshot → **Diff**. Class màn hình
(State, Controller, Notifier/Cubit) vẫn còn N instance sau khi đã pop → rò rỉ; *Trace instances* để xem ai giữ tham chiếu.

## 3. Đọc timeline trực tiếp qua VM service (không cần trình duyệt, đếm được saveLayer)
Khi không có công cụ trình duyệt, hoặc cần biết **vì sao** raster chậm (DevTools chỉ cho thấy ms):
```bash
FD=$(dirname $(which flutter))/cache/dart-sdk/bin/dart      # dart đi kèm Flutter (dart hệ thống có thể quá cũ)
URI=ws://127.0.0.1:<host-port>/<token>/ws                   # từ `dev perf status`; hoặc token trong
# `adb logcat -d | grep "Dart VM service is listening"` + host port ở `adb forward --list`. Đổi mỗi lần restart app.
$FD run .claude/skills/flutter-performance/scripts/vm_timeline.dart $URI clear     # rồi thao tác app (hoặc nhờ người dùng)
$FD run .claude/skills/flutter-performance/scripts/vm_timeline.dart $URI analyze   # p50/p90/max từng phase + timeline.json
python3 -I .claude/skills/flutter-performance/scripts/compare_raster.py before.json after.json
```
`compare_raster.py` in theo từng frame: `Canvas::saveLayer`, số render pass, `SurfaceFrame::Encode` vs `Submit`, tách frame chậm.
So sánh theo **trung bình mỗi frame** (các lần ghi dài ngắn khác nhau). Cách hiểu số → playbook mục D.

Mỗi kết luận phải dẫn bằng chứng từ ảnh/số: "frame #142: UI 31ms, Timeline: OrderListScreen.build 24ms, Frame Analysis: Build dominated".
Cách sửa theo từng triệu chứng → [references/symptom-playbook.md](symptom-playbook.md).

## Kiểm tra xong
- [ ] Mỗi kết luận dẫn bằng chứng từ ảnh/số (frame #, UI/Raster ms, gợi ý Frame Analysis)
- [ ] Trước/sau cùng thiết bị, cùng mode, cùng kịch bản; ghi rõ khi đo trên máy ảo/debug
