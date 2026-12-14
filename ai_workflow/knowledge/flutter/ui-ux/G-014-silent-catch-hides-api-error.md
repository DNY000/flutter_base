---
id: G-014
type: gotcha
area: flutter/ui-ux
title: "Bấm Submit/Lưu không có phản hồi – catch chỉ ẩn loading, lỗi API bị nuốt (bottom sheet/dialog tự đóng)"
tags: [flutter, error-handling, api, ux, dialog, bottomsheet]
triggers: [bấm submit không có gì xảy ra, sheet tự đóng, không báo lỗi, không lưu được, lỗi im lặng, silent failure]
confidence: high
status: active
---
## Hiện tượng
Người dùng bấm gửi trên dialog/bottom sheet xác nhận → sheet đóng, quay lại form, dữ liệu còn nguyên, không có thông báo. Thường "chỉ một số user/thiết bị bị".
## Nguyên nhân
`try { await api(); … } catch (e) { loader.hide(); }` – lỗi API (thường là 5xx từ backend) bị nuốt. Lỗi hiển thị chỉ là triệu chứng: vẫn phải tìm lỗi gốc ở backend (xem G-010).
## Cách xử lý
Tách lỗi gọi API (hiện dialog lỗi theo mã/errorKey, giữ dữ liệu form) khỏi lỗi các bước làm mới sau khi lưu thành công (log, không chặn điều hướng). Log lỗi để truy vết.
## Kiểm tra
Test widget/unit với service trả lỗi → có dialog lỗi; IT/log backend cho request thật.
