---
id: R-004
type: recipe
area: flutter/testing
title: Chẩn đoán Patrol fail theo thứ tự: đọc Total, test thăm dò, xuất .xcresult, đọc stdout app – trước khi chạy lại
tags: [patrol, e2e, debug, xcresult]
triggers: [patrol test fail, Test summary, xcresult, patrol không chạy test]
files: []
jira: 
created: 2026-11-07
updated: 2026-11-07
confidence: medium
status: active
---
## Khi nào dùng
`patrol test` báo fail, `Total: 0`, treo, hoặc "không biết vì sao fail". Mỗi lần chạy tốn 2-10 phút → chẩn đoán bằng bằng chứng trước khi chạy lại.

## Các bước
1. Đọc dòng `Total` trong `Test summary`. `Total: 0` = KHÔNG có test nào chạy (không phải pass, exit code vẫn 0).
2. Chạy **test thăm dò** chỉ có `expect(1 + 1, 2)` (không gọi code app). Pass → hạ tầng ổn, lỗi nằm ở harness/app. Fail → lỗi hạ tầng: xem [[G-023]] (FLUTTER_TARGET), [[G-025]] (dấu `/` trong tên).
3. Lấy lý do từ stdout của app (log CLI của Patrol chỉ in các bước): `xcrun xcresulttool export diagnostics --path build/ios_results_*.xcresult --output-path <thư mục MỚI>` rồi grep `Expected|Actual|EXCEPTION CAUGHT|Failed assertion|\[CASE\]|\[patrol\]` trong `StandardOutputAndStandardError-<bundle id>.txt`. Hook guard của kit chặn `rm -rf <biến>` → dùng thư mục mới.
4. Phân loại có bằng chứng: hạ tầng | lỗi nhiễu của app ([[G-024]]) | bug app thật (`Expected` ≠ `Actual`, đúng ý spec) | lỗi test.
5. Chỉ chạy lại sau khi có giả thuyết và đã sửa. Lặp khi viết test: `patrol develop --target … --flavor …` (hot restart, không build/cài lại; tương tác bằng phím `r`); Dart test nằm trong bản build nên `patrol test` luôn build lại.

## Kiểm tra
- Phân loại xong từng case fail trước khi báo; pass phải có lý do tin được (đọc assert, ít nhất một case fail đúng chỗ chứng tỏ harness bắt được lỗi).

## Lỗi hay gặp
- `patrol` trên PATH dùng Dart cũ → chạy bằng SDK ghim: `fvm flutter pub global run patrol_cli:main … --flutter-command "fvm flutter"`.
- zsh: `echo ===X` bị hiểu là mở rộng lệnh; `ls` thư mục không tồn tại in nhiễu → đặt nhãn trong nháy đơn.
- Ví dụ script đóng gói bước 3: dự án A `patrol_test/tools/last_run_report.sh`.
