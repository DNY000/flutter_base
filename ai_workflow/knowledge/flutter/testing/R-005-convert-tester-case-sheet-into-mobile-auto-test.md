---
id: R-005
type: recipe
area: flutter/testing
title: Chuyển test case sheet của tester thành auto test mobile (Patrol): nguyên tắc tester, kiểm môi trường và tài khoản trước, phiên một lần, setUp tearDown
tags: [patrol, e2e, test-case, tester, mobile]
triggers: [test case sheet,auto test mobile,tester,appSession,tearDown,allowlist backend]
files: []
jira: 
created: 2026-11-07
updated: 2026-11-20
confidence: medium
status: active
---
## Khi dùng
Tester đưa test case (Excel/Google Sheet) và muốn auto test cho app mobile Flutter bằng Patrol. Gốc: dự án dự án A, 2026-11-07 (Login 13 case, Profile 10 case); bước 2, 4, 5 bổ sung 2026-11-20 theo yêu cầu của người dùng dự án A (chưa chạy qua phiên thật). Chi tiết kỹ thuật iOS: [[G-023]] [[G-024]] [[G-025]] [[G-026]] [[R-004]].

## Làm theo thứ tự
1. **Kiểm môi trường và tài khoản TRƯỚC khi viết nhiều case.** Hỏi backend test thật là URL nào; flavor "dev" có thể trỏ nơi khác bạn nghĩ (khoá Remote Config dùng chung). Viết chốt chặn: case gọi backend chỉ chạy khi `ApiConfig.baseUrl` bắt đầu bằng URL được phép (`TEST_ALLOWED_BASE_URL`), không thì BLOCKED trước khi gọi. Chạy một case đăng nhập thật để biết tài khoản tồn tại trên backend đó; thiếu tài khoản thì mọi case phụ thuộc đăng nhập vô nghĩa.
2. **Đọc code của màn trước khi viết case.** Phân loại từng case: AUTO / KHÔNG AUTO kèm lý do (cần web, cần dữ liệu ngoài, app chặn nên không có đường dẫn lỗi, sheet tự mâu thuẫn). Ghi vào sổ `TEST_CASES.md` (ID sheet → trạng thái → lý do → kết quả gần nhất). Không bỏ qua im lặng. Lời sheet mơ hồ ("nút Save", "mặc định", "tìm khách hàng") → đọc code ánh xạ sang màn → widget → id (khoá l10n → màn → nơi gọi → widget), ghi ánh xạ kèm `file:dòng`; code chỉ cho biết THAO TÁC, kỳ vọng vẫn từ sheet. ≥ 2 ứng viên cho test khác nhau thì hỏi, đừng chọn bừa.
3. **Mong đợi lấy từ sheet, không từ hành vi hiện tại của app.** Sheet tiếng Việt, app có nhiều ngôn ngữ → so theo key l10n. Không nới assert để qua; FAIL thật = bug app, ghi `file:dòng` + mong đợi vs thực tế.
4. **Một phiên cho một nhóm case**: mở app một lần, các case chạy lần lượt như người dùng thật, mỗi case tự đưa màn về sạch ở đầu, case lỗi ghi nhận rồi đi tiếp, case đổi màn/rời app xếp cuối. Không đóng/mở app cho từng case, kể cả để "cho sạch". Chỉ case mà chính hành vi cần kiểm chỉ có khi app bị tắt (còn đăng nhập sau khi mở lại, khởi động nguội/deep link, đổi thứ chỉ đọc lúc khởi động) mới kill/mở lại: xếp cuối phiên, ghi lý do; đưa ra nền rồi mở lại không phải kill.
5. **Thiếu thông tin → ghi lại, bỏ qua, chạy tiếp, hỏi gộp, chạy lại.** Case cần tài khoản/dữ liệu chưa có, hoặc cần tìm/thao tác một thứ cụ thể mà đọc code vẫn không biết chính xác: không đoán, không dừng phiên để hỏi, không mượn tài khoản khác. Ghi vào sổ trạng thái "thiếu thông tin" + câu hỏi cụ thể (bước nào, thiếu gì, đã tìm đâu); đã có test mà thiếu dữ liệu lúc chạy thì để test báo BLOCKED kèm lý do (kể cả thiếu MỘT PHẦN, vd. case "gồm exercise lẻ và exercise trong section" mà workout chỉ có một loại: BLOCKED, không PASS giảm độ phủ). Cuối phiên gom MỘT danh sách câu hỏi (không in mật khẩu); có trả lời thì chạy lại CHỈ các case đã bỏ. Khác "KHÔNG AUTO" (vĩnh viễn không tự động hóa được): "thiếu thông tin" là thiếu tạm thời, báo cáo có mục riêng, còn case chờ thì không báo "xong nhóm".
6. **Case cần đăng nhập**: `setUp` (lỗi → mọi case BLOCKED kèm lý do). `tearDown` cũng phải bật bộ lọc lỗi API không bắt như `setUp`, nếu không một lỗi API lúc trả dữ liệu làm chết cả phiên giữa chừng. **Case sửa dữ liệu thật**: đăng ký `tearDown` trả lại giá trị gốc, lỗi trả lại → cả phiên FAIL, in rõ việc cần sửa tay.
7. **Hộp thoại quyền hệ điều hành**: cấp có chủ đích ở chỗ cần xin; ở màn không được xin thì assert không có hộp thoại bất ngờ. Ghi hộp thoại nào hiện ra vào sổ.
8. **Kiểm quy ước bằng máy** (script): ID đúng dạng, không hardcode Key/sleep, sổ khớp code. Thử bằng cách cố tình làm sai để chắc script bắt được.
9. **Kiểm độ ổn định**: chạy lặp, cùng kết quả mới báo. Báo thẳng điều chưa chạy được, đừng coi là xong.

## Bẫy assert (đã gặp thật)
- Hiệu ứng thoáng qua ([[G-027]]): quan sát NGAY sau hành động, lưu lại rồi mới assert.
- Kiểm phủ định ("không thành công") pass quá dễ → thử bắt nó fail; ở đây phát hiện SĐT 25 số thật sự được lưu.
- Nhiều hệ quả độc lập (hiện lỗi VÀ không lưu): chạy hết rồi báo gộp, đừng dừng ở assert đầu.
- Thông báo lỗi khi timeout nên kèm text lỗi đang hiện trên màn (biết ngay "sai mật khẩu" hay "tài khoản không tồn tại").

## Patrol hay Maestro (kit: skill flutter-testing)
- Một kịch bản chỉ ở MỘT tầng. Patrol: luồng Flutter + thao tác native trong test Dart (hộp thoại quyền cho phép/từ chối, về Home rồi mở lại, WebView/app khác, chọn ảnh). Maestro: app thường đã cài, black-box, backend thật, smoke xuyên suốt.
- Maestro không thấy `Key` Flutter → cần `Semantics(identifier)`. Chạy chung: Maestro trước, Patrol sau (hai bản build).
- Ghi vào docs của dự án danh sách case cần kết hợp + lý do + "chưa thử" nếu chưa kiểm chứng công cụ kia làm được. Case cần web (đối chiếu Admin) thuộc repo Playwright, không phải Maestro; thiếu dữ liệu tài khoản không phải vấn đề công cụ.

## Test GIAO DIỆN (khi tester yêu cầu kiểm cả UI)
Case của sheet thường chỉ kiểm hành vi và text. Kiểm giao diện cần nguồn kỳ vọng riêng và nhiều tầng:
- **Nguồn kỳ vọng**: link Figma hoặc ảnh design do người dùng đưa. Không có design thì chỉ kiểm được lỗi hiển nhiên (tràn, che, chồng), KHÔNG kết luận "đẹp/sai thiết kế".
- **Golden/ảnh chụp baseline**: baseline phải được người duyệt đối chiếu với design trước khi dùng; baseline chụp từ hành vi hiện tại chỉ phát hiện thay đổi, không phát hiện sai.
- **Tầng**: widget test + golden cho từng màn (nhanh, ổn định, không backend); Patrol chụp màn trên máy ảo cho thứ widget test không có (phím, safe area, hộp thoại hệ thống); đối chiếu Figma bằng skill figma-to-flutter.
- **Kiểm tự động được**: tràn (`RenderFlex overflowed` làm test fail), chữ lớn (textScale), nhiều cỡ màn, dark mode, vùng chạm và độ tương phản (`meetsGuideline`).
- **Máy không quyết được**: thẩm mỹ, cảm giác chuyển động → chụp bằng chứng và để người duyệt.
