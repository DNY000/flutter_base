---
id: G-048
type: gotcha
area: flutter/testing
title: Patrol case âm tính chạy trên backend thật: app đổi hành vi thì case GHI dữ liệu thật; tearDown phải trả cả trường đi kèm (mã vùng), khôi phục qua API
tags: [patrol, test-data, teardown, real-backend, negative-case]
triggers: [tearDown không trả được,case âm tính lưu thành công,countryCode null,dữ liệu tài khoản test bị bẩn,CERTIFICATE_VERIFY_FAILED python]
files: []
jira: 
created: 2026-11-20
updated: 2026-11-20
confidence: medium
status: active
---
## Hiện tượng

- Nhóm Patrol sửa hồ sơ tài khoản test thật (màn Profile detail) chạy xong, hồ sơ bị bẩn: SĐT và mã vùng thật biến mất, `tearDown` báo không thấy toast thành công.
- Log của case "âm tính" (sheet: để trống SĐT → phải báo lỗi) ghi `toast sau Save = success`: app đã lưu thành công thứ mà sheet bảo là lỗi.

## Nguyên nhân

- Case âm tính trước đây "đỏ đúng" vì app chặn. Sau khi app đổi nghiệp vụ (SĐT thành tuỳ chọn), cùng case ấy thành thao tác GHI thật: app gửi `phone = null` kèm `countryCode = null` và backend lưu cả hai.
- `tearDown` chỉ snapshot/trả các trường nhìn thấy trên màn (tên, SĐT, giới tính, ngày sinh), không trả trường đi kèm (mã vùng). Sau đó lần Save có SĐT báo thất bại nên không tự trả lại được qua UI. Chưa đo trực tiếp vì sao Save thất bại (app nuốt response ở `catch`). Bằng chứng gián tiếp ✔: sau khi khôi phục mã vùng bằng API, chạy lại cùng nhóm thì các Save có SĐT đều thành công và `tearDown` trả hồ sơ đúng (đọc lại qua API khớp) → nhiều khả năng do hồ sơ thiếu mã vùng.

## Cách xử lý

- Chặn case (`blockedBecause`) cho tới khi tester/người dùng quyết định sheet hay app đúng; không "nới" assert cho xanh.
- Khôi phục không cần mở app (✔ chạy thật): đăng nhập API, đọc hồ sơ hiện tại, rồi PATCH lại ĐỦ các trường của form, chỉ đổi trường cần trả; đọc lại để xác nhận. Gửi thiếu trường có thể làm backend ghi null. Chỉ chạy khi URL khớp danh sách backend test được phép.
- Python bản python.org thiếu CA gốc (`CERTIFICATE_VERIFY_FAILED`): dùng `ssl.create_default_context(cafile="/etc/ssl/cert.pem")` (macOS), KHÔNG tắt verify TLS.

## Cách tránh

- Trước khi chạy case âm tính trên backend thật, đọc hành vi HIỆN TẠI của app (hàm dựng payload); nếu app có thể chấp nhận input thì case đó là case ghi dữ liệu.
- `tearDown` snapshot và trả MỌI trường mà case có thể đổi, kể cả trường đi kèm không hiện trên màn (mã vùng, mã quốc gia). Snapshot từ API thay vì từ màn hình nếu có thể.
- Ghi lại giá trị gốc của tài khoản test ở nơi người dùng quản lý (không trong repo nếu là dữ liệu thật) để còn khôi phục khi tearDown hỏng.
- Liên quan: [[G-047]] (case "không gửi request" trên API thật cũng ghi dữ liệu khi app sai), [[G-024]].
