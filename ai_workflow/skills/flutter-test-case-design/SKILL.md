---
name: flutter-test-case-design
description: Thiết kế test case như auto tester nhiều năm kinh nghiệm cho app Flutter – từ rủi ro và AC (hoặc test case sheet của tester) ra danh sách case đủ mà không thừa, chọn tầng, tìm case biên/xấu, kỳ vọng có nguồn, tránh test pass oan, biết khi nào được lệch quy tắc. Dùng TRƯỚC khi viết test, khi review test, khi test pass mà vẫn lọt bug, hoặc hỏi "test thế nào cho đủ".
---

# Thiết kế test case – tư duy auto tester chuyên nghiệp

Quy tắc của kit (tầng, tên, thư mục) là **mặc định tốt đã kiểm chứng**, không phải giới hạn của tư duy. Việc của bạn không phải "viết cho đủ số test" mà là **tìm ra bug trước người dùng và giữ cho chúng không quay lại**.
Chọn tầng + cây quyết định: skill `flutter-testing` (`references/rule-layers.md`). Viết từng loại: `flutter-testing` → `references/layer-<tầng>.md`. Phối hợp tầng: `references/rule-combine.md`. Tổng quan: `docs/ai/auto-test-overview.md` (mục 6: 10 câu hỏi).

## 1. Bốn câu hỏi trước khi viết (không trả lời được thì dừng)
1. **Rủi ro nào?** Nếu test này không tồn tại, hỏng gì mà không ai biết? (mất tiền, mất dữ liệu, không đăng nhập được, crash, lộ dữ liệu, hỏng luồng chính). Rủi ro cao → nhiều case xấu, tầng chắc; rủi ro thấp → một test là đủ.
2. **Kỳ vọng đến từ đâu (oracle)?** AC trong `ANALYSIS.md`/Jira, SRS (`dev docs search`), Figma, test case sheet, hợp đồng API. **Không** lấy từ hành vi hiện tại của app – test chụp lại bug chỉ phát hiện *thay đổi*, không phát hiện *sai*. Không có nguồn → ghi câu hỏi mở, đừng đoán.
3. **Tầng thấp nhất kiểm được là tầng nào?** Logic nằm trong `build()` thì tách ra để test ở unit.
4. **Ai sẽ đọc khi nó đỏ?** Tên test phải đủ để hiểu hành vi nào hỏng mà không mở code.

## 2. Từ yêu cầu ra danh sách case – bộ kỹ thuật (dùng kết hợp, không áp dụng máy móc)
| Kỹ thuật | Hỏi gì | Ví dụ trong app |
|---|---|---|
| Phân vùng tương đương | Đầu vào chia thành nhóm cư xử giống nhau nào? Mỗi nhóm một đại diện | email hợp lệ / thiếu `@` / rỗng / có khoảng trắng đầu cuối |
| Giá trị biên | Ngay trước, đúng tại, ngay sau giới hạn | mật khẩu 7 / 8 / 9 ký tự; số lượng 0 / 1 / tối đa / tối đa+1; số điện thoại 25 số (từng lọt thật, R-005) |
| Chuyển trạng thái | Trạng thái và chuyển đổi hợp lệ/không hợp lệ | loading → data → error → retry; chưa đăng nhập → đăng nhập → hết hạn token |
| Bảng quyết định | Nhiều điều kiện → kết quả | nút "Thanh toán" bật khi (giỏ không rỗng ∧ đã đăng nhập ∧ có địa chỉ) |
| Đoán lỗi | Chỗ nào dev hay quên? | bấm hai lần, back giữa chừng, xoay màn, `catch` im lặng, `setState` sau dispose, `fromJson` với số nguyên vào field double (G-016) |
| Tổ hợp (pairwise) | Quá nhiều tổ hợp → chọn đủ mọi cặp | ngôn ngữ × chữ lớn × dark mode × cỡ màn |
| Khám phá | Hiến chương 30 phút: "khám phá <màn> với <điều kiện> để tìm <loại lỗi>" | làm tay trước, rồi **biến phát hiện thành test hồi quy** |

Danh sách dữ liệu/điều kiện xấu có sẵn (chọn dòng áp dụng): `flutter-testing/references/rule-hostile-data.md`. **Happy path chỉ là điểm xuất phát** – mỗi tính năng cần ít nhất một case lỗi (API lỗi/timeout/401), một case biên dữ liệu, một case trạng thái rỗng.
Ngoài yêu cầu, nhìn thêm: lần đầu cài vs dữ liệu cũ sau cập nhật; đăng xuất rồi đăng nhập tài khoản khác (dữ liệu tài khoản trước còn không?);
đổi múi giờ/qua nửa đêm/token hết hạn giữa chừng; xuống nền rồi mở lại, bị kill, quyền bị thu hồi, bàn phím che ô nhập; token/PII lọt vào log, deep link tham số bậy (skill `flutter-security`).

## 3. Chuyển test case sheet của tester thành auto test (R-005, G-023…G-027)
Quy trình theo lô có cổng (hỏi key, Đạt/Cần làm rõ, ngắt mạch sau 3 lần sửa, trạng thái): skill `flutter-test-from-cases`. Case thiếu/mơ hồ bước → AI tự bổ sung có nhãn nguồn trước khi hỏi người (`flutter-test-from-cases/references/complete-steps.md`; kỳ vọng vẫn chỉ từ case/spec). Nguyên tắc nền:
1. **Kiểm môi trường và tài khoản TRƯỚC khi viết nhiều case:** backend test thật là URL nào (flavor "dev" có thể trỏ nơi khác bạn nghĩ), chốt chặn chỉ chạy khi URL nằm trong danh sách cho phép, một case đăng nhập thật xem tài khoản có tồn tại.
2. **Đọc code màn trước, phân loại từng case** AUTO / KHÔNG AUTO kèm lý do (cần web, dữ liệu ngoài, app chặn nên không có đường lỗi, sheet tự mâu thuẫn); ghi vào sổ (`TEST_CASES.md`: ID sheet → trạng thái → lý do → kết quả gần nhất). Không bỏ qua im lặng. Lời case mơ hồ ("nút Save", "mặc định") → đọc code ánh xạ sang màn → widget → id trước khi phân loại; ≥ 2 ứng viên cho test khác nhau thì hỏi (`flutter-test-from-cases/references/complete-steps.md` mục 9).
3. **Kỳ vọng lấy từ sheet, không từ app**; sheet tiếng Việt, app nhiều ngôn ngữ → so theo key l10n. FAIL thật = bug app: ghi `file:dòng` + mong đợi vs thực tế; **không nới assert cho qua**.
4. Gom case cùng nhóm vào **một phiên** (mở app một lần; mỗi case tự đưa màn về sạch; case đổi màn/rời app xếp cuối); đăng nhập trong `setUp`; case sửa dữ liệu thật có `tearDown`. Không thoát/mở lại app giữa case (chỉ kill ở case đặc thù cần app tắt). Case thiếu tài khoản/thao tác chưa chắc: ghi câu hỏi, bỏ qua, chạy tiếp, hỏi gộp cuối phiên rồi chạy lại riêng các case đó (`complete-steps.md` mục 10).
5. Kiểm quy ước bằng máy (`flutter-test-review`) và **thử cố tình làm sai** để chắc script bắt được; chạy lặp cùng kết quả mới báo xong.

## 4. Chống test "pass oan" và "đỏ oan"
Các bẫy quét được bằng grep/lệnh (chờ cố định, `skip`, assert yếu, hardcode chữ, dọn dẹp cuối thân test, tên dữ liệu tĩnh, `retry`) nằm ở `flutter-test-review` mục B. Các bẫy cần phán đoán lúc thiết kế:
| Bẫy | Cách xử lý |
|---|---|
| Kiểm phủ định ("không hiện thành công") luôn pass nếu hiệu ứng chỉ sống 1,5 giây | quan sát NGAY sau hành động, lưu lại rồi assert (G-027); thử làm nó fail |
| `assertNotVisible` chữ gợi ý để chứng minh đã qua màn | chờ phần tử màn ĐÍCH (G-015) |
| Test phụ thuộc test khác / state static | khởi tạo theo từng test; chạy `--test-randomize-ordering-seed=random` |
| Nhiều hệ quả độc lập, dừng ở assert đầu | chạy hết rồi báo gộp |
| Test kiểm đối tượng giả, không kiểm hành vi thật (Fake/Mock/stub/state giả cho lớp `lib/`) | chạy code thật, chỉ đổi DỮ LIỆU ở ranh giới I/O (`flutter-testing` → `references/rule-real-stack.md`); mỗi case ghi "dữ liệu test" cần có |
| Chụp baseline golden từ UI hiện tại | baseline phải được người đối chiếu design duyệt trước |
| Kiểm "ô rỗng" bằng cách gõ khoảng trắng | focus rồi rời ô (blur) thật, hoặc để trống |
| Click dropdown/nút khi còn disabled do đang tải | chờ phần tử enabled/dữ liệu về rồi mới thao tác |
| Một test làm cả hai nhánh "A / B" (lưu rồi lưu & đóng liên tiếp) | chọn MỘT nhánh mỗi test; hai lần lưu liền từng gây flaky |
| Tạo dữ liệu thừa cho test chỉ kiểm validate form | không lưu qua API/UI nếu không cần |
| Bịa step không có nguồn (hợp lệ: case, spec, memory, code, app thật – đều có nhãn); gộp nhiều tính năng vào một file; ghi đè file test cũ | bám case; bước thiếu → bổ sung có nhãn nguồn (`flutter-test-from-cases`); một tính năng một file, viết nối tiếp |
| Assert chỉ "không lỗi" | đủ lớp: trạng thái UI + dữ liệu/điều hướng đích + thông báo lỗi nếu có |

## 5. Khi quy tắc hiện tại không đủ – được lệch, nhưng có kỷ luật
Gặp tình huống quy tắc cản mục tiêu kiểm thử hợp lý (rủi ro khác nhau cần cùng luồng ở hai tầng; dự án cũ không phản chiếu `lib/`; công cụ chưa hỗ trợ một thao tác):
1. Nêu rõ **mục tiêu** bị cản và quy tắc nào. 2. Chọn cách lệch **nhỏ nhất**. 3. **Ghi lý do** một dòng ở test và ở sổ case/MR.
4. Lặp lại ≥ 2 lần → đề xuất sửa chuẩn (ghi nhận bằng `dev memory new gotcha --global`, bản đã gỡ tên dự án).
**Không bao giờ:** bỏ/skip test đỏ cho xanh, thêm `retry`, nới assert, đánh ✔ cho thứ chưa chạy, nuốt lỗi (`FlutterError.onError`) để test qua, test gọi mạng/dữ liệu thật mà không có chốt chặn môi trường. Công cụ/thao tác chưa chắc làm được → **thử một spike nhỏ** rồi ghi kết quả thật (✔/📖/◻).

## 6. Đầu ra và kiểm tra xong
Bảng trước khi viết code (đưa vào Test plan của `ANALYSIS.md`): ID · Rủi ro/AC (nguồn) · Điều kiện & dữ liệu · Kỳ vọng · Tầng · Trạng thái (AUTO / THỦ CÔNG + lý do).
- [ ] Mỗi AC có ít nhất một case; mỗi rủi ro cao có case xấu/biên. · [ ] Mỗi case ghi nguồn kỳ vọng và tầng; không trùng kịch bản giữa tầng cao.
- [ ] Case không tự động được có ghi lý do (không bỏ im lặng). · [ ] Đã thử làm từng test đỏ ít nhất một lần trước khi tin nó.
- [ ] Chạy lặp + thứ tự ngẫu nhiên cùng kết quả; điều chưa chạy được ghi rõ "chưa chạy".
