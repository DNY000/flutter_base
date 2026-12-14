---
name: figma-to-flutter
description: Chuyển design Figma thành widget Flutter đúng theme/token và widget sẵn có của dự án, rồi so lại với design. Dùng khi task có link figma.com hoặc ảnh design (kể cả trong .devtools/tasks/*/figma), dựng màn theo design, sai màu/khoảng cách so với design. Không có design nào → flutter-design (nếu dự án có skill này).
allowed-tools: Read, Edit, Write, Glob, Grep, Bash(dev figma *), mcp__claude_ai_Figma__create_session, mcp__claude_ai_Figma__get_screenshot, mcp__claude_ai_Figma__get_design_context, mcp__claude_ai_Figma__get_metadata, mcp__claude_ai_Figma__get_variable_defs, mcp__claude_ai_Figma__download_assets
---

# Figma → Flutter

## 1. Lấy thông tin design
- Ưu tiên Figma MCP (skill `figma-design-to-code` ngoài kit – chỉ dùng khi có trong danh sách skill khả dụng): `create_session` → `get_screenshot` + `get_design_context`
  cho đúng node (`node-id` trong link, đổi `-` thành `:`). `get_variable_defs` để lấy token màu/typography.
- Không có MCP: `dev figma inspect "<link>"` (layout, gap, padding, màu, text style) và ảnh `.devtools/tasks/<KEY>/figma/*.png`.
- Output của MCP (thường là React/Tailwind) chỉ là **tham chiếu**, không copy cấu trúc web sang Flutter.

## 2. Việc → đọc file nào
| Việc | Đọc |
|---|---|
| Ánh xạ auto layout/màu/text style/icon/component sang dự án, ví dụ ❌/✅, cách so lại với design | [references/mapping.md](references/mapping.md) |
| Icon SVG có `<mask>`/`clip-path` hoặc lặp trong list (giật raster) → precompile bằng vector_graphics_compiler | [references/svg-icons.md](references/svg-icons.md) |
| Lấy token Figma → ColorScheme/TextTheme/ThemeExtension (spacing, radius, màu ngoài scheme), light/dark, xử lý token lệch | [references/tokens-to-theme.md](references/tokens-to-theme.md) |
| So ảnh Flutter với Figma (golden, kích thước design), checklist font/line-height/shadow/constraints | [references/design-review.md](references/design-review.md) |
| Figma Code Connect cho Flutter (hiện trạng hỗ trợ, bảng ánh xạ component → widget thay thế) | [references/code-connect.md](references/code-connect.md) |

Nguyên tắc cốt lõi: màu/size/font lấy từ **token theme** (không chép số từ Figma); tìm widget theo thứ tự **token/theme →
`docs/ai/ui-catalog.md` (widget chung, sinh bằng `detect_flutter_project.py --write-catalog`) → built-in → package → viết mới + lý do**
(`ui-lint` UI009 số spacing/radius, UI010 widget trùng); text qua l10n
(skill `flutter-i18n` nếu có); icon bấm được có label + vùng chạm ≥ 48dp (skill `flutter-accessibility` nếu có);
widget đặc thù → skill `flutter-widget-packages` trước khi tự vẽ. Icon SVG có mask/clip-path: không dùng `SvgPicture.asset`, precompile (references/svg-icons.md).

## 3. Xong khi
- [ ] Đọc đúng node (`node-id`), đủ mọi trạng thái design có vẽ; trạng thái không vẽ đã tự thiết kế theo `flutter-architecture`.
- [ ] Không màu/size/font cứng – token theme; lệch token đã ghi trong báo cáo, token mới chỉ khi người dùng đồng ý.
- [ ] Dùng lại widget sẵn có; không bản sao component.
- [ ] Text qua l10n; icon bấm được có label + vùng chạm ≥ 48dp; asset đúng thư mục, đã khai báo.
- [ ] SVG có mask/clip-path đã precompile hoặc đã ghi chú lý do không.
- [ ] Không overflow ở 320x640 / text dài / chữ lớn; ảnh so sánh với Figma đã xem.

## 4. Trong dev auto (không có người)
Không đọc được Figma của task (link lỗi, không quyền, MCP lỗi, không có ảnh) → BLOCKED `design`, không tự thiết kế thay design đã có.
Lệch token nhỏ → tự chọn token gần nhất, ghi 1 dòng RULINGS.md.
