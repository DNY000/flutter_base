---
name: flutter-performance
description: Đo và sửa hiệu năng Flutter bằng DevTools – Claude tự chạy app (máy thật hoặc máy ảo) qua dev perf, mở DevTools, thao tác app, đọc biểu đồ frame; đo số liệu bằng integration test để so sánh trước/sau. Dùng khi màn hình giật/lag, scroll không mượt, frame drop, mở màn hình chậm, RAM tăng/OOM, ảnh nặng, app size lớn, review hiệu năng một màn hình/MR, "đo fps", "mở devtools".
argument-hint: <màn hình/luồng cần đo | JIRA-KEY>
allowed-tools: Read, Edit, Write, Glob, Grep, Bash(dev perf *), Bash(dev e2e boot *), Bash(dev e2e devices *), Bash(maestro --device * test *), Bash(maestro --device * hierarchy *), Bash(maestro --device * hierarchy), Bash(maestro test *), Bash(maestro hierarchy *), mcp__maestro__run, mcp__maestro__inspect_screen, mcp__maestro__take_screenshot, Bash(fvm flutter devices *), Bash(fvm dart devtools *), Bash(git diff *), Bash(git status *)
---

# Flutter performance: $ARGUMENTS

Nguồn: docs.flutter.dev/perf, docs.flutter.dev/tools/devtools (performance, cpu-profiler, memory), cookbook "Profile an app's performance with integration tests", recipe chung R-001.
**Nguyên tắc: đo bằng DevTools → xác định thread/nguyên nhân → sửa MỘT thứ → đo lại cùng cách.** Không tối ưu theo cảm giác.
Tóm tắt 30 giây: **máy thật + profile mode** (máy chậm nhất người dùng có) · ngân sách **16 ms** (60 Hz) / **8 ms** (120 Hz).
Đỏ ở **UI** = code Dart nặng; đỏ ở **Raster** = cảnh vẽ đắt (saveLayer/opacity/clip/shadow/ảnh); đỏ cả hai → xử lý UI trước.
Báo cáo p50/p90/max + số frame đỏ/tổng, trước/sau cùng điều kiện.

## Gọi nhanh – đọc gì theo việc cần làm (thư mục `references/`)
| Việc | Đọc |
|---|---|
| Mở DevTools qua trình duyệt, thao tác app khi ghi, đọc Frames chart/CPU/Memory, đếm saveLayer qua VM service (`scripts/`) | [devtools-workflow.md](references/devtools-workflow.md) |
| Đo cho đúng chuẩn, đọc timeline, ngân sách frame, metrics, mẫu báo cáo (theo docs chính thức) | [measure-and-read.md](references/measure-and-read.md) |
| Đã biết triệu chứng (UI/Raster/ảnh/rò rỉ/khởi động/size) → cách sửa | [symptom-playbook.md](references/symptom-playbook.md) |
| Viết code mới / review MR về hiệu năng – checklist lưu ý | [performance-notes.md](references/performance-notes.md) |
| Raster đỏ không rõ vì sao → đếm saveLayer qua VM service | devtools-workflow.md §3 + `scripts/` |

## Nhận diện trước: chạy app + mở DevTools (Claude tự làm)
```bash
dev perf devices            # liệt kê thiết bị + mode đo
dev perf start              # chạy ngầm, ưu tiên máy thật, không có thì máy ảo đang bật; in link DevTools
dev perf status             # xem lại link: performance | cpu-profiler | memory
```
| Thiết bị | Mode | Dùng để |
|---|---|---|
| Máy thật | profile | Số đo đại diện người dùng – kết luận cuối cùng |
| Android emulator | profile | So sánh tương đối trước/sau; Raster (GPU giả lập) không đại diện |
| iOS Simulator | **debug** (Flutter không cho profile trên simulator) | So sánh tương đối, rebuild stats, memory, tìm thủ phạm; ms cao hơn thực tế nhiều lần |
- Máy ảo chưa bật → `dev e2e boot ios|android`. Chọn máy cụ thể: `dev perf start --device <id>` hoặc `PERF_DEVICE`.
- Trên máy ảo: luôn ghi rõ "đo trên máy ảo, <mode>" trong báo cáo, chỉ nói "giảm X% so với trước", không nói "đạt 60fps".
- Build lần đầu có thể 5–15 phút; lỗi ký iOS máy thật (signing) → log ở `dev perf status`, nhờ người dùng chọn Team trong Xcode.
- Mở biểu đồ (công cụ trình duyệt hoặc `dev perf open performance`), thao tác app khi DevTools ghi (Maestro / nhờ người dùng với iOS máy thật), cùng một kịch bản trước và sau: devtools-workflow.md §1.
- Đọc biểu đồ (Frames chart, Timeline Events, Frame Analysis, CPU Profiler, Memory diff) → devtools-workflow.md §2; mỗi kết luận phải dẫn bằng chứng từ ảnh/số.

## Đo tự động bằng integration test (số liệu so sánh trước/sau)
Cùng dữ liệu với biểu đồ frame DevTools, nhưng ra JSON để Claude tự đọc và so sánh:
```bash
dev perf init                         # tạo test_driver/perf_driver.dart + integration_test/perf/scroll_perf_test.dart mẫu
# sửa TODO trong test: vào đúng màn hình, thao tác trong binding.traceAction(..., reportKey: '<tên>')
dev perf test integration_test/perf/<file>_test.dart --label before
# … sửa code …
dev perf test integration_test/perf/<file>_test.dart --label after     # tự in bảng Trước / Sau / Thay đổi
```
- Bảng gồm: số frame, UI/Raster TB/p90/p99/tệ nhất, số frame vượt budget, tỉ lệ frame giật, GC – kèm kết luận thread nghẽn.
- Timeline đầy đủ lưu ở `.devtools/perf/<label>.<key>.timeline.json`: mở trong DevTools (Performance → **Load/Import**, chạy `fvm dart devtools` nếu không có phiên) hoặc ui.perfetto.dev.
- Cần dev_dependencies `integration_test` + `flutter_driver` (sdk: flutter) – `dev perf init` báo nếu thiếu. Thêm vào pubspec chỉ khi đang trong task được phép sửa; test perf dùng tài khoản TEST, không dữ liệu thật.
- Máy 120Hz (ProMotion, nhiều Android) → `--budget-ms 8.3`.
- `before` và `after` phải cùng thiết bị + cùng mode – `dev perf test` tự cảnh báo và không so nếu khác.
- Thao tác tự động bằng flow Maestro: nếu dự án có skill `e2e-test` thì theo skill đó.

## Sửa theo thứ tự hiệu quả/chi phí
1. **Thu hẹp rebuild** – `context.select`/`Selector`/`BlocSelector`/`ref.watch(p.select(...))`, tách widget, `const` (theo thư viện → skill `flutter-state-management`). Giá trị đổi liên tục (timer) → `ValueNotifier` riêng.
2. **`build()` thuần** – tính sẵn ở state/cache; không tạo controller, IO, sort list trong build.
3. **CPU > ~16ms ra isolate** – `Isolate.run`/`compute` cho parse JSON lớn, xử lý ảnh, tính chart.
4. **List** – `ListView.builder`/slivers + `itemExtent`/`prototypeItem`; bỏ `shrinkWrap: true` cho list dài.
5. **Ảnh** – `cacheWidth/cacheHeight` hoặc `memCacheWidth/Height` = kích thước hiển thị × devicePixelRatio.
6. **Raster** – `RepaintBoundary` quanh phần vẽ lại liên tục; `FadeTransition` thay `Opacity` động; bớt clip/shadow/blur.
7. **Rò rỉ** – dispose controller/subscription/timer/listener; không giữ context/State trong singleton.
Cách sửa chi tiết theo triệu chứng: [symptom-playbook.md](references/symptom-playbook.md).

## Kiểm chứng + báo cáo (bắt buộc)
- Đo lại **cùng máy, cùng kịch bản, cùng cách** (DevTools và/hoặc `dev perf test --label after`).
- Báo cáo: thiết bị · kịch bản · ảnh DevTools trước/sau (đường dẫn) · bảng số liệu · nguyên nhân · thay đổi đã làm.
  Ví dụ: "iPhone 12 (profile) · cuộn OrderListScreen 5 lần · Trước: 31/180 frame giật, UI p90 22ms → Sau: 3/180, UI p90 9ms".
- Xong: `dev perf stop`. Nguyên nhân không hiển nhiên → ghi memory (hook auto-memory sẽ nhắc).

## Đừng làm
- Không trình bày số đo máy ảo/debug như số thật của người dùng; không báo "đã cải thiện" khi chưa có số đo sau.
- Không rải `const`/`RepaintBoundary`/isolate khắp nơi khi chưa đo; không đổi thư viện state/refactor lớn trong task hiệu năng.
- Không đo bằng tài khoản/dữ liệu thật của khách hàng.

## Checklist
- [ ] Đo trên máy thật + profile mode (hoặc ghi rõ máy ảo/debug); xác định thread nghẽn (UI/Raster) trước khi sửa
- [ ] Mỗi lần sửa MỘT thứ; đo lại cùng thiết bị, kịch bản, mode; có số trước/sau
- [ ] Báo cáo đủ thiết bị · kịch bản · số liệu · nguyên nhân · thay đổi; đã `dev perf stop`
