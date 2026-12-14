# Đo và đọc hiệu năng Flutter – quy trình chuẩn

Tóm tắt từ tài liệu chính thức (đọc lại khi Flutter đổi phiên bản):
- Profiling: https://docs.flutter.dev/perf/ui-performance
- DevTools Performance view: https://docs.flutter.dev/tools/devtools/performance
- Best practices: https://docs.flutter.dev/perf/best-practices
- Impeller: https://docs.flutter.dev/perf/impeller
- Metrics: https://docs.flutter.dev/perf/metrics
- Đo bằng integration test: https://docs.flutter.dev/cookbook/testing/integration/profiling
- Cách trình bày số đo: https://docs.flutter.dev/perf/appendix

## 1. Điều kiện đo hợp lệ (thiếu một điều là số đo không dùng để kết luận)
| # | Điều kiện | Vì sao (theo docs) |
|---|---|---|
| 1 | **Máy thật** | "Simulators and emulators don't use the same hardware, so their performance characteristics are different." |
| 2 | **Profile mode** (`flutter run --profile`, launch.json `"flutterMode": "profile"`) | Debug có assert + JIT: "can cause the app to pause for JIT compilation, which itself can cause jank." |
| 3 | **Máy chậm nhất mà người dùng có thể dùng** | "You should consider checking performance on the slowest device that your users might reasonably use." |
| 4 | Cùng máy, cùng mode, cùng kịch bản, cùng dữ liệu cho trước/sau | Không thì không so được. |
| 5 | Tắt dịch vụ trợ năng (TalkBack, trình quản lý mật khẩu…), pin không ở chế độ tiết kiệm, máy không nóng | Tránh nhiễu: `SEMANTICS` tốn thêm, CPU/GPU bị hạ xung. |
| 6 | Đo **nhiều lần / nhiều frame**, báo cáo phân phối (p50/p90/p99/max), không lấy 1 frame | Appendix: số đo có nhiễu → "show the full distribution… aggregating many noisy measurements". |

Web: DevTools không kết nối được app web chạy profile → dùng Chrome DevTools.

## 2. Ngân sách frame
- 60 Hz → **~16 ms/frame**; 120 Hz → **~8 ms/frame**. Frame vượt ngân sách = jank (cột đỏ).
- UI và Raster chạy trên 2 thread song song: mỗi thread phải xong trong ngân sách. Best practices khuyến nghị chặt hơn:
  **build ≤ 8 ms + render ≤ 8 ms**, vì để dư giúp tiết kiệm pin/nhiệt và sẵn sàng cho máy 120 Hz.
- "If your frames are rendering in well under 16ms total in profile mode, you likely don't have to worry about performance"
  → đừng tối ưu khi chưa có số đo vượt ngân sách.

## 3. Đọc DevTools Performance (thứ tự đọc)
1. **Flutter frames chart** – mỗi cặp cột = 1 frame: cột UI và cột Raster.
   - Đỏ = vượt ngân sách. **Đỏ đậm** = frame có biên dịch shader (lần đầu chạy animation; Impeller gần như loại bỏ).
   - Đếm: số frame đỏ / tổng, và đỏ ở thread nào.
2. **Xác định thread** (bảng chính thức):
   | Đỏ ở | Nghĩa | Hướng tìm |
   |---|---|---|
   | UI | "the Dart code is too expensive" | build/layout/logic, rebuild thừa, việc nặng trên main isolate |
   | Raster | "the scene is too complicated to render quickly" | saveLayer, opacity chồng nhau, clip, shadow, ảnh lớn |
   | Cả hai | – | **"start by diagnosing the UI thread"** |
   Raster chậm vẫn là do code Dart tạo ra cảnh vẽ đắt – sửa ở widget, không phải ở engine.
3. Click 1 frame đỏ → **Frame analysis**: gợi ý tự động (Build/Layout/Paint/Raster chiếm bao nhiêu, saveLayer, intrinsic…).
4. **Timeline events**: dải sự kiện của frame; sự kiện rộng = tốn thời gian. Có cả GC, HTTP.
   Gắn sự kiện riêng bằng `dart:developer` `Timeline.startSync/finishSync` hoặc `TimelineTask` để đo đoạn code nghi ngờ.
5. **Enhance tracing** (Track widget builds / layouts / paints) → timeline hiện tên widget. *Làm frame chậm thêm* → chỉ bật khi
   tìm thủ phạm, không dùng số ms lúc bật để báo cáo. Intrinsic layout hiện dạng `'<Type> intrinsics'`.
6. **More debugging options**: tắt lần lượt Render Clip / Opacity / Physical Shape layers. Raster giảm khi tắt loại nào
   → loại đó là thủ phạm (giảm dùng hiệu ứng đó).
7. **Export** snapshot (nút trên frame chart) để lưu bằng chứng trước/sau; chỉ import được file export từ DevTools.

## 4. Performance overlay (xem nhanh ngay trên máy)
Bật: nút **Performance Overlay** trong DevTools, phím **P** khi `flutter run`, hoặc `showPerformanceOverlay: true`.
- Đồ thị trên = **GPU/Raster**, dưới = **UI**; vạch trắng = mốc 16 ms; hiển thị 300 frame gần nhất.
- Cột xanh = trong ngân sách; cột đỏ = frame bị bỏ (jank). Chỉ xem ở profile mode.

## 5. Các phép đo khác (metrics chính thức)
| Metric | Đo bằng |
|---|---|
| Khởi động đến frame đầu | `WidgetsBinding.instance.firstFrameRasterized`; `flutter run --trace-startup --profile` |
| build/raster mỗi frame trong app | `FrameTiming` (`buildDuration`, `rasterDuration`, `totalSpan`) qua `SchedulerBinding.addTimingsCallback` |
| Thống kê frame (CI, trước/sau) | Integration test `traceAction` → `TimelineSummary`: theo dõi **average, p90, p99, worst** cho cả build và rasterizer |
| CPU/GPU usage | Chỉ qua trace events (`profiling_summarizer`) |
| Bộ nhớ | DevTools Memory: snapshot → thao tác → snapshot → Diff |
| Kích thước app | tuỳ chọn `--analyze-size` của lệnh build (Android/iOS), mở kết quả trong DevTools App Size; xem https://docs.flutter.dev/perf/app-size |

Integration test (cookbook): `binding.traceAction(() async {...}, reportKey: 'scrolling_timeline')`, driver ghi
`TimelineSummary.summarize(timeline).writeTimelineToFile(...)`, chạy bằng flutter drive ở profile mode (máy thật/emulator
cần tắt DDS). Trong kit dùng **`dev perf init` + `dev perf test`** – đã bọc sẵn đúng các tuỳ chọn này (SKILL.md, mục "Đo tự động bằng integration test").
Kết quả `*.timeline_summary.json`: `average_/worst_frame_build_time_millis`, `missed_frame_build_budget_count`,
`average_/worst_frame_rasterizer_time_millis`, `missed_frame_rasterizer_budget_count`, `frame_count`.

## 6. Renderer (ảnh hưởng cách đọc Raster)
- iOS: chỉ Impeller. Android API 29+: Impeller mặc định; máy cũ hơn hoặc không có Vulkan → **fallback OpenGL ES** (timeline có
  `ReactorGLES`, `RenderPassGLES`) – saveLayer/blend nâng cao đắt hơn rõ rệt trên đường này.
- So với Skia: `flutter run --no-enable-impeller` (chỉ để đối chiếu; app thật tắt bằng meta-data
  `io.flutter.embedding.android.EnableImpeller=false` – không khuyến nghị).
- Impeller biên dịch shader lúc build engine → jank "chỉ lần đầu animation" hiếm; nếu vẫn thấy 1 frame rất chậm ở lần đầu,
  thường là upload texture/ảnh lần đầu.
- Lỗi render/hiệu năng do Impeller: báo issue GitHub tiêu đề `[Impeller]` kèm máy/chip, video, trace export (zip).

## 7. Mẫu báo cáo (bắt buộc đủ các ý)
```
Thiết bị: <model, chip, Hz> · <profile> · renderer: <Impeller Vulkan | Impeller OpenGL ES>
Kịch bản: <thao tác lặp lại được, số lần>
Trước: <n đỏ>/<tổng> frame · UI p50/p90/max · Raster p50/p90/max · bằng chứng (ảnh/trace)
Nguyên nhân: <thread> – <cơ chế> – <widget/file:line>
Thay đổi: <một thay đổi>
Sau:   <cùng các chỉ số, cùng điều kiện>
```
