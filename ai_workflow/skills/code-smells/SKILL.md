---
name: code-smells
description: Bộ "mùi code" nền (Fowler, Refactoring ch.3) dùng khi review diff Dart/Flutter hoặc Java/Spring – luôn là nhận định ("Góp ý"), không bao giờ chặn; quy ước của dự án luôn thắng. Agent code-reviewer nạp sẵn; dùng khi review diff/MR hoặc khi /verify-task gom phần "Góp ý không bắt buộc".
user-invocable: false
---

# Mùi code nền cho review

Áp dụng cho **diff**, ngay cả khi dự án không ghi chuẩn nào. Ba luật ràng buộc:
- **Dự án thắng.** Quy ước trong `CLAUDE.md`, `CODING_STANDARDS.md`/`CONTRIBUTING.md`, skill kiến trúc của stack
  (`flutter-architecture` / `spring-architecture`), hoặc memory `decision` luôn đè bộ này; dự án chấp nhận điều bộ này bắt lỗi → bỏ qua.
- **Luôn là góp ý, không chặn.** Ghi "có thể là Feature Envy", mức tối đa `SHOULD-FIX`, không bao giờ `MUST-FIX` chỉ vì mùi;
  `/verify-task` (nếu dự án có skill đó) đưa mùi vào mục "Góp ý không bắt buộc", không bao giờ làm kết luận thành CẦN SỬA.
- **Chỉ code trong diff.** Không đề xuất refactor phần không đổi; bỏ qua thứ lint/formatter đã bắt (Dart analyzer, ui-lint, spotless, checkstyle, modernizer).

## Bảng mùi
| Mùi | Vì sao hại | Cách sửa |
|---|---|---|
| **Tên bí ẩn** – tên không nói làm/chứa gì (`data`, `handle()`, `tmp2`) | người đọc phải mở thân hàm mới hiểu | đổi tên; không nghĩ ra tên trung thực = thiết kế đang mù mờ |
| **Code trùng** – cùng hình dạng logic ở nhiều hunk/file, hoặc trùng tiện ích đã có | sửa một chỗ quên chỗ kia → lệch hành vi | tách phần chung; gọi tiện ích có sẵn |
| **Hàm dài / nhiều tầng if** | khó test từng nhánh, bug ẩn trong nhánh hiếm | tách hàm theo ý, guard clause trả sớm |
| **Feature Envy** – method dùng dữ liệu object khác nhiều hơn của mình | logic nằm sai chỗ, đổi model phải sửa nơi xa | chuyển method về nơi có dữ liệu |
| **Cụm dữ liệu / danh sách tham số dài** – vài field luôn đi cùng | dễ truyền nhầm thứ tự, kiểu đang muốn ra đời | gom thành một kiểu (class/record) |
| **Ám ảnh kiểu nguyên thuỷ** – `String`/`int` đóng vai trạng thái, tiền, đơn vị | so chuỗi sai chính tả, cộng nhầm đơn vị | enum / value object nhỏ |
| **Switch lặp lại** – cùng `switch`/chuỗi `if` theo một kiểu ở nhiều chỗ | thêm một case phải sửa N chỗ, dễ sót | đa hình, `switch` exhaustive một chỗ, hoặc map dùng chung |
| **Sửa kiểu shotgun** – một thay đổi logic phải sửa rải rác nhiều file | quên một file = bug | gom thứ đổi cùng nhau vào một module |
| **Thay đổi phân kỳ** – một file bị sửa vì nhiều lý do không liên quan | xung đột merge, review khó | tách để mỗi module đổi vì một lý do |
| **Tổng quát hoá phỏng đoán** – abstraction/tham số/hook cho nhu cầu task không có | thêm code phải hiểu và bảo trì, không ai dùng | xoá, inline tới khi có nhu cầu thật |
| **Chuỗi message** – `a.b().c().d()` caller không nên biết | đổi cấu trúc giữa đường làm vỡ caller | giấu đường đi sau một method của object đầu |
| **Người trung gian** – class/hàm hầu như chỉ chuyển tiếp | thêm một tầng phải đọc, không gánh việc gì | bỏ, gọi thẳng đích |
| **Từ chối thừa kế** – lớp con bỏ qua/override phần lớn lớp cha | hợp đồng lớp cha nói dối | bỏ thừa kế, dùng composition |

## Ví dụ nhỏ
**Ám ảnh kiểu nguyên thuỷ**
```dart
// ❌ if (order.status == 'canceled') …   // ở chỗ khác viết 'cancelled'
// ✅ enum OrderStatus { pending, paid, cancelled }  →  if (order.status == OrderStatus.cancelled) …
```
```java
// ❌ void refund(long amount, String currency)         // amount là xu hay đồng?
// ✅ record Money(BigDecimal amount, Currency currency) {}  →  void refund(Money amount)
```
**Feature Envy**
```dart
// ❌ (trong widget) final total = cart.items.fold(0, (s, i) => s + i.price * i.qty) - cart.discount;
// ✅ class Cart { int get total => …; }   →  widget chỉ đọc cart.total
```
```java
// ❌ (trong OrderResource) order.getLines().stream().mapToLong(l -> l.getPrice() * l.getQty()).sum()
// ✅ Order#total()  →  resource/service gọi order.total()
```
**Switch lặp lại**
```dart
// ❌ switch (role) ở 4 widget để chọn màu, nhãn, quyền
// ✅ enum Role { admin(color: …, label: …), member(…) } – một chỗ, switch exhaustive nếu cần
```
```java
// ❌ if (type == EMAIL) … else if (type == SMS) … lặp trong 3 service
// ✅ interface Notifier { void send(Message m); } + Map<Channel, Notifier> inject bằng Spring
```

**Phép thử xoá** (module mới có đáng tồn tại?): tưởng tượng xoá nó; độ phức tạp biến mất → nó chỉ là lớp chuyển tiếp;
độ phức tạp hiện lại ở N caller → nó đang gánh việc. Chi tiết: `.claude/skills/improve-architecture/references/deep-modules.md`.

## Cách báo (đầu ra)
Mỗi mùi một dòng, trích hunk, nói **hệ quả cụ thể** trong code này (không chỉ tên mùi):
```
- SHOULD-FIX (góp ý) `lib/features/cart/cart_page.dart:42` – có thể là Feature Envy: widget tự tính tổng từ cart.items/discount;
  cùng phép tính đã có ở checkout_page.dart:88 → chuyển thành Cart.total.
- NIT (góp ý) `src/main/java/…/OrderService.java:120` – tên bí ẩn `process2()`; gợi ý `recalculateShippingFee()`.
```

## Kiểm tra trước khi báo
- [ ] Mùi nằm trong code **đã đổi** của diff, kèm `file:line`.
- [ ] Đã đối chiếu quy ước dự án (CLAUDE.md, skill kiến trúc, memory `decision`) – không mâu thuẫn.
- [ ] Mức ≤ `SHOULD-FIX`, có chữ "góp ý"/"có thể là"; nêu hệ quả cụ thể + cách sửa một dòng.
- [ ] Tối đa ~5 mùi mỗi review, ưu tiên mùi gây bug thật (trùng, switch lặp, kiểu nguyên thuỷ) trước mùi thẩm mỹ.

## Lỗi hay gặp
- Nâng mùi thành MUST-FIX, hoặc để mùi làm verify ra CẦN SỬA.
- Đề xuất tách abstraction cho một chỗ dùng duy nhất – chính là "tổng quát hoá phỏng đoán".
- Báo tên mùi suông ("có Data Clumps") không kèm hệ quả và cách sửa trong code này.
