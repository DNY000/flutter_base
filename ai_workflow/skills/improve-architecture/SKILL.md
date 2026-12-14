---
name: improve-architecture
description: Quét codebase (ưu tiên vùng hay thay đổi) tìm chỗ module nông/khó test/khó hiểu, đề xuất "làm sâu" module dưới dạng báo cáo HTML có sơ đồ trước/sau, rồi grill phương án người dùng chọn. Không sửa code.
argument-hint: "[module | màn hình | vấn đề cụ thể]"
disable-model-invocation: true
allowed-tools: Read, Grep, Glob, Write, Bash(git log *), Bash(git shortlog *), Bash(dev memory *)
---

# Cải thiện kiến trúc: $ARGUMENTS

Mục tiêu: tìm cơ hội **làm sâu module** (deepening) – đổi cụm module nông thành module sâu – để dễ test và dễ cho agent đọc hiểu.
Từ vựng bắt buộc: đọc [references/deep-modules.md](references/deep-modules.md) trước (module, interface, độ sâu, seam, adapter, đòn bẩy, tính cục bộ).
Dùng tên nghiệp vụ từ memory `domain`/`module` ("module đặt hàng", không phải "OrderHelperImpl").
Quy ước kiến trúc của dự án: `CLAUDE.md` + skill kiến trúc của stack (`flutter-architecture` / `spring-architecture`); quyết định đã ghi
(`dev memory search --type decision`) không mở lại trừ khi ma sát đủ lớn.

## 1. Khoanh vùng trước khi quét (YAGNI)
- Người dùng chỉ hướng (module, màn hình, nỗi đau) → theo đó.
- Không → điểm nóng từ lịch sử: `git log --since="3 months ago" --name-only --pretty=format: | sort | uniq -c | sort -rn | head -30`
  và các file hay dính bug (`git log -i --grep "fix" --name-only`). Làm sâu chỉ đáng khi vùng đó sẽ còn thay đổi.
- Thay đổi rải rác, không có điểm nóng → mở rộng lưới.

## 2. Khám phá
Chạy subagent Explore (context mới) đi qua vùng đã khoanh, ghi lại chỗ **ma sát**:
- Hiểu một khái niệm phải nhảy qua nhiều module nhỏ?
- Module nông – interface gần phức tạp bằng implementation (wrapper chuyển tiếp, service chỉ gọi repository)?
- Hàm thuần được tách ra "cho dễ test" nhưng bug thật nằm ở cách gọi (mất tính cục bộ)?
- Module dính chặt, rò rỉ qua seam (widget gọi thẳng Dio, controller chứa nghiệp vụ, entity lộ ra JSON)?
- Phần chưa có test, hoặc khó test qua interface hiện tại (static, singleton, `new` trực tiếp)?
Áp **phép thử xoá** cho mọi nghi vấn nông.

## 3. Báo cáo HTML
Ghi một file HTML tự chứa vào thư mục tạm (`$TMPDIR`, không có thì `/tmp`): `architecture-review-<timestamp>.html` – không đặt trong repo.
In đường dẫn tuyệt đối để người dùng mở (muốn mở hộ: `open <đúng file đó>` – sẽ hỏi quyền; không cấp sẵn `open *`).
- Tailwind qua CDN cho layout; Mermaid qua CDN cho đồ thị phụ thuộc/luồng gọi; div/SVG tự vẽ cho minh hoạ "khối lượng" nông/sâu.
- Mỗi ứng viên một thẻ: **File/module liên quan** · **Vấn đề** (vì sao gây ma sát) · **Giải pháp** (lời thường) ·
  **Lợi ích** (theo tính cục bộ, đòn bẩy, test tốt hơn thế nào) · **Sơ đồ trước/sau** cạnh nhau ·
  **Mức khuyến nghị**: `Mạnh` | `Đáng xem` | `Phỏng đoán` (badge).
- Mâu thuẫn với một `decision` đã ghi → chỉ đưa vào khi ma sát đủ thật, đánh dấu rõ ("trái quyết định D-012, nhưng nên xem lại vì …").
- Cuối báo cáo: **Khuyến nghị số 1** – làm cái nào trước, vì sao.
Chưa đề xuất interface ở bước này. Hỏi: "Anh/chị muốn đào sâu ứng viên nào?"

## 4. Đào sâu ứng viên được chọn
Dùng skill `grill` đi qua cây quyết định: ràng buộc, dependency (loại nào – xem reference), hình dạng module sâu, thứ nằm sau seam, test nào còn sống.
Muốn so phương án interface → mục "Thiết kế hai lần" trong reference (subagent song song).
Ghi lại ngay khi chốt:
- Thuật ngữ nghiệp vụ mới/được làm sắc → `/remember` loại `domain`.
- Người dùng bác ứng viên với lý do quan trọng cho lần review sau → đề nghị ghi `decision` ("để lần sau không đề xuất lại").
  Lý do tạm thời ("chưa đáng lúc này") thì không ghi.
- Chốt làm → `/split-task` nếu dự án có (prefactor + expand/migrate/contract nếu là refactor rộng) hoặc tạo task Jira; skill này không sửa code.
