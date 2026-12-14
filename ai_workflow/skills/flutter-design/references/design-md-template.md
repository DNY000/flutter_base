# Mẫu DESIGN.md (đặt ở root dự án – nguồn sự thật thay cho Figma)

```markdown
# DESIGN – <tên app>
Cập nhật: <ngày> · Ai được sửa: người dùng (Claude chỉ đề xuất)

## Hướng
- Ý tưởng (1 câu): …
- 3 tính từ: … · Tham chiếu: <app thích> · KHÔNG giống: <app>
- Loại màn hình chính: Thao tác | Thuyết phục | Đọc
- KHÔNG làm: 1) … 2) … 3) …

## Màu (ColorScheme.fromSeed + chỉnh tay)
| Role | Light | Dark | Dùng cho |
|---|---|---|---|
| seed | #…… | | |
| primary (nhấn) | | | hành động chính, trạng thái chọn – ≤ 10% diện tích |
| surface / surfaceContainer | | | nền, nhóm |
| onSurfaceVariant | | | chữ phụ (đạt 4.5:1) |
| error / success / warning | | | chỉ mang nghĩa |

## Chữ
Font: <tên> (tiêu đề) / <tên> (nội dung) · số liệu: tabular figures
| TextTheme | Cỡ / độ đậm / line height | Dùng cho |
|---|---|---|
| headlineMedium | 28 / w700 / 1.2 | tiêu đề màn hình |
| titleMedium | 18 / w600 / 1.3 | tiêu đề nhóm, thẻ |
| bodyLarge | 16 / w400 / 1.5 | nội dung |
| bodyMedium | 14 / w400 / 1.45 | phụ |
| labelLarge | 15 / w600 | nút |

## Khoảng cách · bo góc · độ nổi · chuyển động
- Lưới 4: 4 · 8 · 12 · 16 · 24 · 32 · 48 — lề màn hình 16
- Bo góc: 8 (control) · 16 (sheet, nhóm lớn)
- Độ nổi: tầng surfaceContainer; bóng chỉ cho <…>
- Motion: phản hồi 180ms, chuyển màn 300ms, easeOutCubic; giảm chuyển động → crossfade

## Icon & hình ảnh
Bộ icon: <Material Symbols Rounded, weight 400> · Ảnh: <phong cách, tỉ lệ, nguồn> · Minh hoạ: <có/không>

## Component (widget dùng chung)
| Thành phần | Widget | Ghi chú |
|---|---|---|
| Nút chính | `FilledButton` (theme) | một nút / màn hình |
| Ô nhập | `TextField` + `InputDecorationTheme` | nhãn luôn hiện |
| Danh sách | `ListTile` tuỳ biến `AppListTile` | |
| Trạng thái trống | `EmptyState(icon, title, action)` | luôn có hành động |

## Phản xạ đã dùng có chủ ý (kèm lý do)
- …

## Nhật ký quyết định
- <ngày> – <quyết định> – vì …
```
