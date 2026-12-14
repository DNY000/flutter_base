---
id: G-025
type: gotcha
area: flutter/testing
title: Patrol iOS: mỗi patrolTest = một process app MỚI (đóng/mở app) → gộp case của tester thành một phiên; tên test chứa '/' làm listDartTests trả 500
tags: [patrol, ios, e2e, session]
triggers: [Remove '/' from the patrolTest, listDartTests() failed, Status Code: 500, mở lại app mỗi test]
files: []
jira: 
created: 2026-11-07
updated: 2026-11-07
confidence: high
status: active
---
## Hiện tượng
- Log stdout của app trong .xcresult có nhiều PID khác nhau: 7 `patrolTest` = 7 PID app (+1 PID cho bước liệt kê test); mỗi test thấy `Launch <bundle id>`. Dữ liệu trên đĩa (Hive/SharedPreferences) còn nguyên giữa các test, state trong RAM thì mất.
- Tên test chứa dấu `/`: `PatrolAppServiceClient.listDartTests(): failed … Status Code: 500`, thông báo `Remove '/' from the patrolTest() description or from the group() name it sits in`, `Total: 0` sau ~13 giây (khác lỗi chờ 60 giây của [[G-023]]).

## Nguyên nhân
- Runner XCTest của Patrol tạo test case động cho mỗi `patrolTest`, mỗi case mở app mới.

## Cách xử lý
- Tester thật không đóng/mở app giữa các case → gộp các case cùng nhóm vào MỘT `patrolTest` ("phiên"): helper chạy tuần tự, ghi nhận PASS/FAIL từng case rồi đi tiếp, cuối phiên fail nếu có case lỗi kèm bảng kết quả.
- Xếp case: âm tính/không đổi màn trước, case đổi màn (thành công) cuối. Mỗi case bắt đầu bằng thao tác "đưa về trạng thái sạch" của màn (xoá ô nhập). Mở lại app chỉ là bậc phục hồi cuối cùng (giống thang khôi phục của skill `e2e-test`).
- Đánh đổi: phía native chỉ thấy 1 test; kết quả từng case nằm trong stdout của app (đọc bằng script, xem [[R-004]]). Cần cô lập hoàn toàn thì tách test hoặc `--full-isolation`.
- Tên test/group không chứa `/`.

## Cách tránh
- Đặt tên theo `ID: tiêu đề` nhưng bỏ `/` (viết "hoặc"). Đo số PID trước khi giả định test dùng chung process (tôi từng giả định sai).
