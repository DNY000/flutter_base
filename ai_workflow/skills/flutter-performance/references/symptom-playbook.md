# Playbook hiệu năng theo triệu chứng

Mỗi mục: dấu hiệu khi đo → nguyên nhân hay gặp → cách sửa. Luôn đo lại sau mỗi thay đổi.

## A. Rebuild thừa (UI thread)
**Dấu hiệu**: rebuild counts cao ở widget không đổi; frame UI dài khi state thay đổi nhỏ.

| Nguyên nhân | Sửa |
|---|---|
| `context.watch<BigState>()` ở widget gốc màn hình | `context.select((BigState s) => s.field)` ở đúng widget lá cần field đó |
| State "to" (AppState/CartState) có timer `notifyListeners()` mỗi 0.5–1s | Tách giá trị đổi liên tục ra `ValueNotifier`/notifier riêng + `ValueListenableBuilder` chỉ quanh Text đồng hồ đếm |
| Method `_buildX()` trả widget lớn | Tách thành `class X extends StatelessWidget` (có `const` constructor) |
| `Consumer`/`BlocBuilder` bọc cả cây | Đẩy xuống thấp; truyền phần không đổi qua tham số `child` |
| Tạo object mới trong build (`List`, `TextStyle`, `BoxDecoration`) làm `==` khác nhau | `const` hoặc hằng `static final` |
| Selector trả `List` bị mutate tại chỗ → không rebuild, hoặc trả list mới mỗi lần → luôn rebuild | State bất biến; select giá trị nguyên thuỷ (`length`, `version`, id) |

Theo dõi nhanh khi debug: `debugPrintRebuildDirtyWidgets = true` (chỉ debug, nhớ gỡ).

## B. Việc nặng trên main isolate (UI thread)
- Parse JSON lớn (> ~50KB) → `await Isolate.run(() => Model.listFromJson(jsonDecode(body)))`.
- Sort/filter/group list lớn mỗi build → tính một lần trong state khi dữ liệu đổi, lưu kết quả.
- Format ngày/số trong vòng lặp lớn → tạo `DateFormat`/`NumberFormat` một lần (tốn chi phí khởi tạo).
- Đọc Hive/SharedPreferences đồng bộ khối lớn khi mở màn hình → đọc trước (splash) hoặc lazy.

## C. Layout đắt (UI thread, phase layout)
- `shrinkWrap: true` + list dài → slivers.
- `IntrinsicHeight/IntrinsicWidth` trong item list → layout 2 lần mỗi item; thay bằng kích thước cố định/`Row` + `CrossAxisAlignment.stretch` có giới hạn.
- `ListView` không `itemExtent` khi item cùng chiều cao → thêm `itemExtent`/`prototypeItem` (scroll tới vị trí xa nhanh hơn).
- `LayoutBuilder` lồng sâu, `MediaQuery.of(context)` (rebuild khi bất kỳ thuộc tính nào đổi, kể cả bàn phím) → `MediaQuery.sizeOf(context)` / `paddingOf` …

## D. Raster thread
- `Opacity` (widget) với child phức tạp → `saveLayer`. Tĩnh: dùng màu alpha; động: `FadeTransition`/`AnimatedOpacity`.
- `ClipRRect` quanh ảnh trong list → bo góc bằng `BoxDecoration(borderRadius, image: DecorationImage)` hoặc ảnh đã bo sẵn; `clipBehavior: Clip.hardEdge` thay `antiAliasWithSaveLayer`.
- `BackdropFilter`/blur toàn màn hình → giới hạn vùng bằng `ClipRect`, tránh trong list.
- `BoxShadow` blur lớn nhiều item → giảm blur/ số shadow, hoặc `PhysicalModel` với elevation.
- Animation/đồng hồ/progress vẽ lại liên tục cạnh nội dung tĩnh → bọc phần động bằng `RepaintBoundary`
  (kiểm bằng `debugRepaintRainbowEnabled = true`: vùng đổi màu liên tục là vùng repaint).
- **Icon SVG có `<mask>`/`clip-path` vẽ bằng `SvgPicture.asset`** (nhất là icon lặp trong list) → mỗi mask = saveLayer mỗi frame
  vì flutter_svg tắt bộ tối ưu khi parse lúc chạy. Biên dịch lúc build bằng transformer `vector_graphics_compiler` +
  `SvgPicture(AssetBytesLoader(...))` → gotcha chung **G-018**. Kiểm: `scripts/svg_savelayer_check.dart`.
- **Cụm 4–6 frame đỏ đúng lúc push/pop route** → hiệu ứng mặc định Android (FadeForwards) làm mờ cả 2 trang toàn màn hình.
  Đổi `pageTransitionsTheme` sang `CupertinoPageTransitionsBuilder` (đổi UX – hỏi design) → **G-019**.
- **`DecorationImage` có `colorFilter`/blend mode + `ImageRepeat.repeat`** → lọc lại từng ô mỗi frame. Tô sẵn màu vào ảnh,
  bỏ filter → **G-020** (`scripts/bake_darken.dart`).
- Phân biệt trong timeline (devtools-workflow.md §3): frame chậm có `Canvas::saveLayer` nhiều hơn hẳn frame nhanh → layer tạm
  (mask/opacity/blend/filter); `SurfaceFrame::Submit` ≫ `SurfaceFrame::Encode` → GPU bão hoà (mờ/ảnh toàn màn hình).
- `SEMANTICS` tốn hàng chục ms trong frame → máy đang bật dịch vụ trợ năng; tắt trước khi đo (người dùng thường không có).

## E. Ảnh
- Ảnh mạng: `CachedNetworkImage(imageUrl, memCacheWidth: (w * dpr).round())` + placeholder/errorWidget.
- Ảnh asset: xuất đúng độ phân giải 1x/2x/3x; ảnh nền lớn → WebP; không dùng PNG 4000px cho thumbnail.
- `precacheImage` cho ảnh màn hình kế tiếp (hero, onboarding) để tránh nháy.
- List ảnh dài: đảm bảo cache bộ nhớ không phình (`PaintingBinding.instance.imageCache.maximumSizeBytes` theo nhu cầu).

## F. Rò rỉ bộ nhớ
**Quy trình**: Memory view → GC → snapshot → vào/ra màn hình nghi ngờ 5 lần → GC → snapshot → diff. Class của màn hình
(State, Controller, ViewModel) còn N instance sau khi đã pop → rò rỉ.

| Nguyên nhân | Sửa |
|---|---|
| `StreamSubscription`, `Timer`, `AnimationController`, `ScrollController`, `TextEditingController` không dispose | Huỷ trong `dispose()`; `late final` tạo ở `initState` |
| `addListener` vào notifier sống lâu (AppState) không `removeListener` | Gỡ trong `dispose()` |
| Closure trong singleton/static/event bus giữ `context` hoặc `this` | Không giữ context; huỷ đăng ký khi dispose |
| Cache Map tĩnh không giới hạn | LRU/giới hạn kích thước; xoá khi logout |

Test tự động (nếu Flutter/`leak_tracker_flutter_testing` hỗ trợ): `LeakTesting.enable()` trong `test/flutter_test_config.dart`
để widget test báo object chưa dispose.

## G. Khởi động / mở màn hình chậm
- `main()` `await` tuần tự nhiều init (Firebase, Hive, remote config, DI) → chạy song song `Future.wait`, hoãn phần không cần cho frame đầu (analytics, crashlytics config) sang sau `runApp`.
- Màn hình đầu gọi nhiều API tuần tự → song song hoá, hiển thị skeleton ngay, cache lần trước.
- Đo: `fvm flutter run --profile --trace-startup` (ghi `build/start_up_info.json`), CPU Profiler ghi từ lúc mở.
- Android: kiểm tra native splash không bị giữ quá lâu; iOS: hạn chế làm việc trong `AppDelegate` trước khi Flutter chạy.

## H. App size
- `fvm flutter build apk --analyze-size --target-platform android-arm64` (hoặc `appbundle … --target-platform android-arm64`, `ipa --analyze-size`)
  → mở `*-code-size-analysis_*.json` trong DevTools App Size → tìm asset/font không dùng, ảnh chưa nén, package nặng chỉ dùng 1 hàm.
- Font: chỉ đóng gói weight đang dùng; cân nhắc `google_fonts` với font đóng gói sẵn có chọn lọc.
- Android: build `appbundle` (split theo ABI), `--split-debug-info` + `--obfuscate` cho release (giữ file symbol để đọc crash).

## Mẫu ghi kết quả vào báo cáo
```
Màn hình: OrderListScreen · Thiết bị: Pixel 4a (profile) · Thao tác: scroll danh sách đơn hàng 10 lần
Trước: 31/180 frame > 16ms · UI p90 22ms · Raster p90 11ms · Nguyên nhân: timer 500ms notify toàn bộ CartState
Sửa:  tách elapsed ra ValueNotifier + ValueListenableBuilder quanh đồng hồ đếm
Sau:   3/180 frame > 16ms · UI p90 9ms · Raster p90 10ms
```
