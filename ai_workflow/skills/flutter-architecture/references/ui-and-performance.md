# UI, layout, hiệu năng, accessibility, điều hướng

## Widget
- Tách widget con thành **class** (`StatelessWidget`) thay vì method `_buildX()` khi phần đó lớn hoặc rebuild riêng.
- `const` constructor và `const` instance ở mọi chỗ có thể.
- `build()` thuần: không gọi API, không tạo controller, không IO, không sort/filter list lớn (tính sẵn ở state).
- Controller (`TextEditingController`, `ScrollController`, `AnimationController`, `PageController`) tạo trong `initState`, dispose trong `dispose`.
- Dùng lại widget/dialog chung đã có (xem `lib/common/widgets`, `lib/common/dialogs` hoặc tương đương) trước khi tạo mới.

## Layout
- List dài: `ListView.builder`/`SliverList` + `itemExtent`/`prototypeItem` khi item cùng chiều cao.
- Không lồng `ListView` trong `Column` mà không `Expanded`/`shrinkWrap` có lý do; ưu tiên `CustomScrollView` + slivers.
- Text có thể dài: `maxLines` + `overflow: TextOverflow.ellipsis` hoặc `Flexible`; kiểm tra với font scale 1.3–2.0.
- Bàn phím: màn hình có input dùng `SingleChildScrollView`/`resizeToAvoidBottomInset` hợp lý, `SafeArea`.
- Kích thước theo hệ đơn vị dự án (ví dụ `flutter_screenutil` `.w/.h/.sp`) nếu dự án đang dùng – nhất quán, không trộn.
- Responsive: `LayoutBuilder`/`MediaQuery.sizeOf(context)` (không `MediaQuery.of(context).size` – gây rebuild thừa).

## Hiệu năng
- Giảm phạm vi rebuild: `Selector`/`context.select`, tách widget, `ValueListenableBuilder` cho giá trị nhỏ.
- Ảnh mạng: `CachedNetworkImage` (hoặc widget cache của dự án) + `memCacheWidth/Height` theo kích thước hiển thị; có placeholder/error widget.
- Animation: `AnimatedBuilder` với `child` không đổi; `RepaintBoundary` cho phần vẽ nặng (chart, canvas).
- Công việc > ~16ms (parse JSON lớn, xử lý ảnh, tính toán) → `compute`/`Isolate.run`.
- Kiểm tra bằng DevTools (Performance, rebuild counts) khi màn hình giật. Số đo cuối cùng: profile mode trên máy thật; máy ảo/debug chỉ so sánh tương đối.
- Quy trình đo/sửa đầy đủ theo triệu chứng → skill `flutter-performance`.

## Accessibility & l10n
- Mọi string hiển thị qua l10n của dự án; không nối chuỗi để tạo câu (dùng placeholder).
- Icon button có `tooltip`/`Semantics(label:)`; vùng chạm ≥ 48x48.
- Không chỉ dùng màu để truyền tải trạng thái; độ tương phản đủ.
- Chi tiết + test tự động → skill `flutter-accessibility`; l10n, ngày/số theo locale, script kiểm tra key → skill `flutter-i18n` (nếu dự án có skill đó).

## Điều hướng
- Theo cơ chế dự án (Navigator + route name/`RouteSettings`, hoặc go_router). Đặt tên route nhất quán để analytics/log đọc được.
- Truyền tham số có kiểu, không truyền object state lớn qua route; màn hình tự load theo id.
- Sau khi pop/push có `await`, kiểm tra `context.mounted`.
- Deep link: validate tham số (xem skill flutter-security).

## Trạng thái UI bắt buộc cho màn hình có dữ liệu
loading (skeleton/indicator) · empty (thông điệp + hành động) · error (thông điệp + thử lại) · data · pull-to-refresh nếu là list.
