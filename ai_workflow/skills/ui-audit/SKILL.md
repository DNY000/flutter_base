---
name: ui-audit
description: 'Kiểm tra kỹ thuật UI của app Flutter từ source (không sửa code) – chấm 0–4 năm trục accessibility, hiệu năng, theme/dark mode, chuẩn nền tảng iOS/Android, thích ứng màn hình – ra báo cáo có file:line và thứ tự ưu tiên sửa. Người dùng tự gọi `/ui-audit` (tốn nhiều lượt đọc file, không tự chạy): trước release, khi nhận dự án mới, khi muốn biết "UI app này có vấn đề gì".'
argument-hint: "[màn hình | thư mục lib/... | (trống = cả app)]"
disable-model-invocation: true
allowed-tools: Read, Glob, Grep, Write, Bash(dev workflow ui-lint *), Bash(dev e2e ids *), Bash(git log *), Bash(git ls-files *)
---

# UI audit: $ARGUMENTS

Audit **kỹ thuật** từ code, không phải góp ý thẩm mỹ, không sửa gì – chỉ ghi lại để task sau sửa. Phạm vi: màn hình/thư mục được
nêu; trống → cả `lib/`, ưu tiên 5–10 màn hình người dùng mở nhiều nhất (tab chính, đăng nhập, luồng tạo/sửa chính).
Khung 5 trục và thang điểm phỏng theo `audit.native` của impeccable (Apache-2.0), viết lại cho Flutter.

## 0. Bằng chứng máy trước
- `dev workflow ui-lint --all` → số chỗ hardcode màu/font/string, IconButton thiếu tooltip, GestureDetector tự chế (trục 1, 3).
- Testability (dự án có `.maestro/`): đặt `UI_LINT_RULES=UI008=warn` (biến môi trường, rule mặc định off) rồi `dev workflow ui-lint --all` → nút/ô nhập thiếu `Semantics(identifier)`; đối chiếu
  `dev e2e ids --grep <màn>` (id đã khai) để biết màn nào chưa có id. Không có `.maestro/` → ghi "không áp dụng".
- Theme: tìm `ThemeData(`, `darkTheme`, `ColorScheme`, `ThemeExtension`, file màu (`*color*`, `*style*`, `theme/`).
- Nền tảng: `pubspec.yaml` (cupertino_icons, flutter_screenutil, …), `AndroidManifest.xml` (`enableOnBackInvokedCallback`, `screenOrientation`),
  `Info.plist` (`UISupportedInterfaceOrientations`), `SystemChrome.setPreferredOrientations`.

## 1. Accessibility (TalkBack / VoiceOver)
Tìm: control bấm được không có label (`IconButton` không tooltip, `GestureDetector`/`InkWell` bọc Icon/Image không `Semantics`),
ảnh mang nghĩa không `semanticLabel`; thứ tự đọc sai (Stack chồng, `ExcludeSemantics` nhầm); cỡ chữ cố định chống lại `textScaler`
(`textScaleFactor: 1`, `MediaQuery` ghi đè, `maxLines: 1` không ellipsis); vùng chạm < 48dp; trạng thái chỉ thể hiện bằng màu;
contrast text thấp ở light hoặc dark. Testability: nút/ô nhập chính của luồng quan trọng (đăng nhập, thanh toán, tạo/sửa) thiếu
`Semantics(identifier)` → Maestro không chọn được (chỉ `semanticsLabel`/`Key` không đủ); ghi `file:line` từ UI008, tính vào trục này,
không ghi riêng. Chi tiết: skill `flutter-accessibility`; quy ước id: `flutter-testing`.
**0** không dùng được với screen reader · **1** thiếu lớn (control không label, không scale chữ) · **2** có label nhưng thứ tự/scale vỡ ·
**3** tốt, lỗ nhỏ · **4** đủ label, đúng thứ tự, scale sạch, tôn trọng giảm chuyển động.

## 2. Hiệu năng
Tìm: việc nặng trước frame đầu (`main()`/splash await nhiều); danh sách dài không `.builder`; `build()` làm IO/parse/sort;
rebuild rộng (watch cả state lớn, `setState` ở gốc màn hình); ảnh lớn decode cho thumbnail (thiếu `cacheWidth`/`ResizeImage`, không cache);
animation/`Opacity` trong list dài; `shrinkWrap: true` trong list lồng. Chi tiết: skill `flutter-performance`.
**0** giật khắp nơi · **1** vấn đề lớn (list không builder, khởi động chậm) · **2** một phần · **3** tốt · **4** mượt, gọn.

## 3. Theme & dark mode
Tìm: màu hex/`Colors.*` rải trong màn hình thay vì `colorScheme`/token; không có `darkTheme` hoặc dark là đảo màu;
màu chữ/nền cố định làm vỡ dark; nhiều nguồn token song song (AppColors + colorScheme + hex); font khai ở từng `TextStyle`.
**0** hardcode toàn bộ · **1** có ít token · **2** có token nhưng dùng không đều · **3** vài chỗ hardcode · **4** token xuyên suốt, light/dark đều chuẩn.

## 4. Chuẩn nền tảng (QUAN TRỌNG)
Tìm: vuốt-back iOS bị tắt (route `PageRouteBuilder` không hỗ trợ swipe, `PopScope(canPop: false)` không lý do), predictive back Android
bị chặn/không bật; nội dung dưới notch/home indicator/status bar (thiếu `SafeArea`), bàn phím che input (`resizeToAvoidBottomInset: false`,
form không cuộn); control kiểu web (nút tự vẽ thay vì *Button, switch tự chế); widget Material trên iOS ở chỗ người dùng iOS chờ
Cupertino (date picker, action sheet, switch – dùng `.adaptive` khi có); trộn nhiều bộ icon; điều hướng tự chế lệch chuẩn (tab bar quá 5 mục).
**0** như web port · **1** vi phạm nặng (3–4 loại) · **2** 1–2 vi phạm rõ · **3** gần chuẩn · **4** người dùng quen nền tảng tin từng màn hình.

## 5. Thích ứng màn hình
Tìm: chỉ có layout điện thoại kéo giãn trên tablet (không `LayoutBuilder`/breakpoint); khoá xoay không lý do hoặc xoay thì vỡ;
kích thước cứng theo màn hình thiết kế (`width: 375`) ; split-screen/multi-window vỡ; màn 320dp overflow.
**0** chỉ một cỡ màn hình · **1** vỡ lớn (tablet/landscape) · **2** một phần · **3** tốt, lỗi biên · **4** thích ứng mọi cỡ và hướng.
App cố ý chỉ hỗ trợ điện thoại dọc (có khoá xoay + ghi trong CLAUDE.md) → chấm trục này trên điện thoại nhỏ/lớn và ghi "phạm vi: phone".

## 6. Báo cáo → `.devtools/ui-audit/<phạm vi>-<YYYY-MM-DD>.md`
```markdown
# UI audit – <phạm vi> – <ngày>
| # | Trục | Điểm | Phát hiện chính |
|---|---|---|---|
| 1 | Accessibility | ?/4 | … |
| 2 | Hiệu năng | ?/4 | … |
| 3 | Theme & dark mode | ?/4 | … |
| 4 | Chuẩn nền tảng | ?/4 | … |
| 5 | Thích ứng | ?/4 | … |
| **Tổng** | | **??/20** | 18–20 xuất sắc · 14–17 tốt · 10–13 tạm · 6–9 kém · 0–5 nghiêm trọng |

## Vấn đề (nặng trước)
### P1 – <tên> · trục · `file:line` (+ N chỗ tương tự)
Ảnh hưởng: ai bị gì, khi nào · Bằng chứng: <code/lint> · Hướng sửa: <1–2 câu, skill nào>
## Điểm tốt (giữ lại khi sửa)
## Đề xuất thứ tự sửa (gom thành task: 1 task = 1 loại lỗi trên nhiều màn, hoặc 1 màn nhiều lỗi)
```
Mỗi phát hiện phải có `file:line` thật đã mở ra xem – không ghi "có thể có". Không chắc (cần chạy máy mới biết, vd contrast trên ảnh nền)
→ ghi ở mục "Cần kiểm trên máy". Không sửa code trong skill này; đề xuất `/fix-bug` (nếu dự án có) hoặc task riêng cho từng nhóm.

**Xong khi:** file báo cáo `.devtools/ui-audit/…` đã ghi, đủ 5 điểm trục, mỗi phát hiện có `file:line` thật (testability: kèm danh sách màn thiếu id hoặc "không áp dụng").
