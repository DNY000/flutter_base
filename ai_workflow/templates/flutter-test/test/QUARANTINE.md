# Test cách ly (quarantine)

Test chập chờn (lúc xanh lúc đỏ) đang chờ sửa gốc. Gắn tag để MR không bị chặn oan, nhưng KHÔNG xoá và KHÔNG bỏ qua im lặng:

```dart
@Tags(['quarantine'])   // chuỗi literal: test runner đọc annotation tĩnh, KHÔNG nhận hằng số (đã kiểm chứng)
library;
```
Hoặc từng test: `test('…', () {…}, tags: 'quarantine');`

- MR/`dev-workflow check` bỏ qua tag này (`-x quarantine`); nightly chạy riêng (`dev-test run --mode quarantine`) và báo kết quả, không làm đỏ.
- **Mỗi test cách ly phải có một dòng dưới đây** (lý do cụ thể, người sửa, ngày). `dev-test quarantine` cảnh báo nếu thiếu.
- Cột **Từ ngày** viết đúng `YYYY-MM-DD` (vd. 2026-11-01). Quá `QUARANTINE_MAX_DAYS` (mặc định 30 ngày) → bị báo quá hạn; `QUARANTINE_STRICT=true` thì làm `dev check` đỏ. `QUARANTINE_MAX_COUNT` giới hạn số test cách ly (0 = không giới hạn).
- Sửa xong: gỡ tag và xoá dòng. Quá hạn mà chưa sửa → quyết định: sửa gốc, hoặc xoá test nếu không còn cần.

| Test (file) | Lý do chập chờn | Người sửa | Từ ngày |
|---|---|---|---|
