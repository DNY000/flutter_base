---
name: flutter-design
description: Tự thiết kế giao diện Flutter khi KHÔNG có Figma/ảnh design (cá nhân, prototype, màn designer chưa vẽ) – chốt hướng và token trong DESIGN.md, dựng ThemeData light/dark, build màn chỉ bằng token, tự soát chống giao diện kiểu "AI làm". Dùng khi "tự thiết kế", "làm cho đẹp/chuyên nghiệp hơn", dự án mới chưa có theme, có DESIGN.md ở root. (Có Figma/ảnh design → figma-to-flutter nếu dự án có skill này)
argument-hint: "[màn hình / tính năng | init | review <đường dẫn>]"
allowed-tools: Read, Edit, Write, Glob, Grep, Skill, Bash(dev workflow ui-lint *), Bash(dev check *), Bash(flutter analyze *), Bash(flutter test *), Bash(flutter pub get *), Bash(fvm flutter analyze *), Bash(fvm flutter test *), Bash(fvm flutter pub get *), Bash(dart format *), Bash(fvm dart format *), Bash(dart run build_runner *), Bash(fvm dart run build_runner *), Bash(fvm flutter gen-l10n *), Bash(flutter gen-l10n *), Bash(flutter pub outdated *), Bash(fvm flutter pub outdated *), Bash(flutter symbolize *), Bash(fvm flutter symbolize *), Bash(flutter build apk --debug *), Bash(fvm flutter build apk --debug *), Bash(flutter build ios --simulator *), Bash(fvm flutter build ios --simulator *), Bash(git status *), Bash(git diff *), Bash(git log *)
---

# Thiết kế Flutter không có Figma: $ARGUMENTS

Mục tiêu: giao diện trông **được thiết kế**, không trông như mặc định của model – nhất quán giữa các màn hình, đúng nền tảng, đủ
trạng thái. Ý tưởng "sàn chất lượng + phản xạ của AI" và "chọn mức táo bạo theo loại màn hình" lấy từ impeccable (Apache-2.0) và
hallmark (MIT), viết lại cho app Flutter.

## 0. Có dùng skill này không?
- Task có Figma/ảnh design → skill `figma-to-flutter`. Dừng ở đây.
- Có `DESIGN.md` ở root → **đó là nguồn sự thật như Figma**: làm theo, không đổi hướng, không thêm token ngoài nó.
  Chỉ sửa DESIGN.md khi người dùng yêu cầu (hoặc `init`/thiết kế lại). Màn hình DESIGN.md chưa nói tới → suy từ token + §5.
- Dự án có Figma nhưng một màn/trạng thái designer chưa vẽ (empty, lỗi) → không cần cả skill: dùng token có sẵn + §5.
- `review <đường dẫn>` → chỉ chạy §6 trên màn hình đó, ra báo cáo, không sửa.

## 1. Đọc dự án trước khi hỏi
Theme hiện có (`ThemeData`, `ColorScheme`, `AppColors`, `ThemeExtension`, file `*color*`/`*style*`/`theme/`), font trong `pubspec.yaml`,
widget dùng chung (`lib/common`, `lib/widgets`), bộ icon, l10n, nền tảng chạy (iOS/Android/cả hai), có dark mode chưa.
Ghi 3 dòng: **giữ lại** gì (đã có và ổn), **thay** gì, **thêm** gì. Có app đang chạy → xem màn hình thật trước khi đổi.

## 2. Hỏi một lần, gộp một lượt (không hỏi điều đọc được từ code)
1. Ai dùng, dùng trong hoàn cảnh nào (một tay khi đang di chuyển? ngồi bàn? ngoài trời nắng?).
2. **Loại màn hình** – quyết định mức táo bạo:
   - *Thao tác* (app, form, danh sách, cài đặt, dashboard): rõ ràng, nhất quán, quen tay > cá tính. Cá tính nằm ở chi tiết.
   - *Thuyết phục* (onboarding, paywall, màn chào, trang giới thiệu): được phép táo bạo, một ý tưởng thị giác mạnh.
   - *Đọc* (bài viết, hướng dẫn, nội dung dài): ưu tiên dễ đọc – cỡ chữ, độ dài dòng, nhịp khoảng trắng.
3. Giọng: 3 tính từ (vd "ấm, chắc chắn, gọn") + 1–2 app tham chiếu thích + 1 app KHÔNG muốn giống.
4. Ràng buộc: màu/logo thương hiệu, font bắt buộc, dark mode bắt buộc?, có cần tablet/landscape không.
Người dùng nói "tuỳ bạn" → tự chọn, ghi lý do vào DESIGN.md. **dev auto**: không có DESIGN.md → BLOCKED `design` (câu hỏi = 4 mục trên kèm đề xuất).

## 3. Chốt hướng và token → `DESIGN.md` (mẫu: `references/design-md-template.md`)
- **Hướng**: một câu ý tưởng ("bảng ghi tập của huấn luyện viên – giấy kẻ, mực đậm, số liệu là nhân vật chính"), 3 tính từ,
  3 điều KHÔNG làm. Một hướng rõ tốt hơn trung bình cộng của năm hướng.
- **Màu**: một màu seed → `ColorScheme.fromSeed(seedColor:, brightness:)` cho light và dark, chỉnh tay role nào sai; **một** màu nhấn,
  dùng tiết kiệm (hành động chính, trạng thái chọn); màu ngữ nghĩa success/warning/error; contrast chữ ≥ 4.5:1, icon/viền lớn ≥ 3:1 – cả hai chế độ.
- **Chữ**: 1 font (tối đa 2: tiêu đề + nội dung); thang 5–6 cỡ map vào `TextTheme` (display/headline/title/body/label);
  body ≥ 16, chữ phụ ≥ 13; line height body 1.4–1.5; số liệu dùng `FontFeature.tabularFigures()` khi xếp cột.
- **Khoảng cách**: lưới 4 (4, 8, 12, 16, 24, 32, 48); lề màn hình 16–20; khoảng cách thể hiện nhóm (gần = liên quan).
- **Bo góc & độ nổi**: 1–2 bán kính (vd 8 control, 16 sheet); ưu tiên mặt phẳng phân tầng màu (M3 `surfaceContainer*`) hơn đổ bóng.
- **Chuyển động**: 150–250ms phản hồi, 250–400ms chuyển màn, `Curves.easeOutCubic`; tôn trọng `MediaQuery.disableAnimationsOf`.
- **Icon**: một bộ duy nhất (Material Symbols, Cupertino, hoặc một bộ SVG) cùng nét/độ dày.
Token ngoài ColorScheme/TextTheme (spacing, radius, màu riêng) → `ThemeExtension<AppTokens>`.

## 4. Theme trước, màn hình sau
- `lib/theme/app_theme.dart` (light + dark từ cùng token), `lib/theme/app_tokens.dart` (ThemeExtension + `context.tokens`),
  gắn `theme`/`darkTheme`/`themeMode` ở `MaterialApp`; component theme (`FilledButtonTheme`, `InputDecorationTheme`, `CardTheme`…)
  để màn hình không phải style từng widget. Đặt luôn `pageTransitionsTheme` (Android: `CupertinoPageTransitionsBuilder`, trượt thay vì
  mờ cả trang full-screen mặc định – nặng GPU ở máy tầm trung; knowledge G-019, `ui-lint` PF010 nhắc nếu thiếu).
- Mẫu Dart chạy thật (tokens + theme light/dark + `pageTransitionsTheme` + widget test): `references/app-theme.md`.
- Màn hình chỉ dùng token: `Theme.of(context).colorScheme`, `textTheme`, `context.tokens`. `dev workflow ui-lint` chặn màu/font literal
  và string hardcode; file trong `lib/theme/` được miễn.
- Dựng **màn hình dùng nhiều nhất trước**, chốt ngôn ngữ ở đó (header, thẻ, danh sách, nút), rồi mới nhân sang màn khác –
  các màn dùng lại widget chung, không mỗi màn một kiểu.
- Text qua l10n (skill `flutter-i18n`), control theo `flutter-accessibility`, motion theo `flutter-animation` (nếu dự án có).
- Widget đặc thù (biểu đồ, lịch, picker, carousel, skeleton…) → skill `flutter-widget-packages`; bọc package bằng token của theme (màu/chữ/khoảng cách), không để package tự mang style riêng vào màn hình.

## 5. Sàn chất lượng – đọc `references/floor.md` TRƯỚC khi viết UI, soát lại SAU khi xong
Sàn không được bỏ qua. Phản xạ của AI chỉ dùng khi có lý do ghi vào DESIGN.md.

## 6. Nhìn kết quả thật rồi tự soát
- Golden test Alchemist (`goldenTest`, theo `flutter-testing/references/tool-golden-alchemist.md` – không dùng `matchesGoldenFile` trực tiếp) hoặc ảnh chụp máy ảo (skill `e2e-test`) cho mỗi màn hình mới ở: 360×800 và 320×640,
  light và dark, `textScaler` 1.0 và 1.6 (+ 820×1180 nếu hỗ trợ tablet). Xem ảnh, sửa **cả loạt** rồi mới chụp lại.
- Đi qua `references/floor.md` từng dòng: ✅/❌ + `file:line`. Tự hỏi 3 câu: màn hình này có **một** hành động chính rõ ràng không?
  Bỏ một nửa phần trang trí thì có mất gì không? Đặt cạnh app tham chiếu ở §2 thì có trông "mặc định" không?
- Ghi 3 điểm yếu nhất và sửa chúng trước khi báo xong.

## 7. Báo cáo
DESIGN.md (mới/đổi gì), ảnh các màn hình (đường dẫn), bảng sàn chất lượng ✅/❌, phản xạ nào đã dùng và vì sao,
quyết định tự đưa ra (dev auto: `RULINGS.md`). Đề xuất `/ui-audit` cho cả app khi đã có ≥ 3 màn hình.
