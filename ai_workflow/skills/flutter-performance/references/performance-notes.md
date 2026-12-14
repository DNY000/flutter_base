# Lưu ý hiệu năng Flutter – checklist khi viết code và review

Nguồn: https://docs.flutter.dev/perf/best-practices + kinh nghiệm đã đo (gotcha chung G-018, G-019, G-020).
Dùng như checklist review; mỗi mục ghi **vì sao** để quyết định có cần áp dụng không. Chưa đo thấy vượt ngân sách → không tối ưu.

## Build (UI thread)
- [ ] Không làm việc lặp/đắt trong `build()` (sort, parse, format, tạo controller) – `build()` chạy lại mỗi khi cha rebuild.
- [ ] `setState` đặt ở **widget nhỏ nhất** cần đổi; không gọi ở gốc màn hình cho thay đổi cục bộ.
- [ ] Tách widget lớn theo **cách nó thay đổi**; dùng `StatelessWidget` thay vì hàm trả widget; `const` cho phần tĩnh.
- [ ] `AnimatedBuilder`/`ValueListenableBuilder`: phần không phụ thuộc animation truyền qua `child` – không dựng lại mỗi tick.
- [ ] Không override `operator ==` trên Widget (gây O(N²)).
- [ ] List/grid dài: `ListView.builder`/`GridView.builder`/slivers – không `Column`/`ListView(children: [...])` cho phần lớn
      nằm ngoài màn hình; tránh `shrinkWrap: true` cho list dài; có `itemExtent`/`prototypeItem` thì đặt.
- [ ] Tránh intrinsic layout (`IntrinsicHeight/Width`) trong list/grid – nó đo **mọi** item kể cả không hiển thị. Dùng ở màn
      hình đơn thì chấp nhận được; kiểm bằng Track layouts (`'<Type> intrinsics'`).
- [ ] Việc CPU > ~16 ms (JSON lớn, xử lý ảnh) → `Isolate.run`/`compute`.
- [ ] Nối chuỗi trong vòng lặp → `StringBuffer`.

## Raster (GPU) – nguồn `saveLayer` và vẽ đắt
`saveLayer` cấp bộ đệm offscreen + đổi render target – "particularly disruptive" trên GPU di động. Nguồn hay gặp:
- [ ] `Opacity` → tĩnh: màu có alpha; động: `FadeTransition`/`AnimatedOpacity`; ảnh: `FadeInImage` hoặc opacity trên ảnh.
      **Không dùng `Opacity` trong animation.** Áp opacity cho từng phần tử thay vì cả nhóm.
- [ ] `ShaderMask`, `ColorFiltered`/`ColorFilter`, `BackdropFilter`, `ImageFiltered`, `Chip` với `disabledColorAlpha != 0xff`,
      `Text` có `overflowShader` (fade) → đều có thể saveLayer.
- [ ] Clip: mặc định `Clip.none`; ưu tiên `borderRadius` của `BoxDecoration`/`Card` hơn `ClipRRect`; tránh
      `Clip.antiAliasWithSaveLayer`; **không clip trong animation** – cắt sẵn ảnh trước.
- [ ] Shadow/elevation lớn trên nhiều item → giảm blur/số lượng; kiểm bằng tắt "Render Physical Shape layers".
- [ ] **Icon SVG có `<mask>`/`clip-path`** dùng `SvgPicture.asset` → saveLayer mỗi frame. Biên dịch lúc build
      (transformer `vector_graphics_compiler`) + `SvgPicture(AssetBytesLoader(...))` → G-018.
      `<g opacity>`/`mix-blend-mode`/`<filter>` từ Figma compiler không gỡ được → xuất lại hoặc PNG/WebP.
- [ ] **`colorFilter`/blend mode trên ảnh lớn hoặc `ImageRepeat`** → lọc lại mỗi ô mỗi frame; tô sẵn màu vào asset → G-020.
- [ ] **Hiệu ứng chuyển trang**: Android mặc định (FadeForwards) mờ cả 2 trang toàn màn hình → cụm frame đỏ khi push/pop
      trên máy OpenGL ES. Cân nhắc `CupertinoPageTransitionsBuilder` (đổi UX – hỏi design) → G-019.
- [ ] Vùng vẽ lại liên tục (đồng hồ, progress, animation) cạnh nội dung tĩnh → `RepaintBoundary` quanh phần động
      (kiểm bằng `debugRepaintRainbowEnabled`). Không rải `RepaintBoundary` khắp nơi: cache tốn bộ nhớ GPU.
- [ ] Cảnh tĩnh bị fade/xoay/scale → `RepaintBoundary` có thể giúp.

## Ảnh
- [ ] Decode ảnh đắt (storage → RAM → GPU): `cacheWidth/cacheHeight` (hoặc `memCacheWidth`) = kích thước hiển thị × dpr.
- [ ] Asset đúng 1x/2x/3x; ảnh nền lớn → WebP; không dùng ảnh 4000 px cho thumbnail.
- [ ] `precacheImage` cho ảnh của màn kế tiếp để tránh nháy/giật khi chuyển.

## Bộ nhớ và vòng đời
- [ ] `dispose` mọi `AnimationController`, `ScrollController`, `TextEditingController`, `StreamSubscription`, `Timer`, listener.
- [ ] Không giữ `BuildContext`/`State` trong singleton/static; kiểm rò rỉ bằng Memory Diff sau khi vào/ra màn 5 lần.

## Đo và báo cáo
- [ ] Chỉ kết luận từ **máy thật + profile mode**, máy chậm nhất có thể; số máy ảo/debug chỉ để so tương đối.
- [ ] Một thay đổi mỗi lần, đo lại cùng điều kiện; báo cáo phân phối (p50/p90/max), số frame đỏ / tổng.
- [ ] Bật Enhance tracing làm chậm frame → không lấy số lúc bật để báo cáo.
- [ ] `SEMANTICS` tốn nhiều trong timeline → máy đang bật dịch vụ trợ năng; tắt khi đo (nhưng vẫn nên giữ app ổn khi bật).
- [ ] Một frame rất chậm ở lần đầu (upload texture/shader) thường chấp nhận được; cụm đỏ lặp lại mỗi lần mới là lỗi.
- [ ] Nâng Flutter SDK có thể đổi mặc định (renderer, page transition, API chuyển package) → đo lại các màn chính sau khi nâng.
