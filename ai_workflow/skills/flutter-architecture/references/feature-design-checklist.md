# Checklist thiết kế feature mới

Trả lời ngắn từng mục trước khi code (đưa vào ANALYSIS.md / plan):

1. **Màn hình & trạng thái**: các màn hình, mỗi màn hình có những trạng thái nào (loading/empty/error/data/disabled)?
2. **Nguồn dữ liệu**: API nào (method, path, request, response), cache cục bộ không, ai là nguồn sự thật?
3. **Model**: model API vs model hiển thị; field nào có thể null/thiếu; giá trị mặc định.
4. **State**: đặt ở notifier riêng của feature hay state global? Vòng đời (tạo/huỷ khi nào, reset khi logout)?
5. **Sự kiện người dùng**: danh sách hành động → hàm trong state; chống double tap; xác nhận trước thao tác phá huỷ.
6. **Lỗi**: lỗi mạng, 401, 4xx nghiệp vụ, 5xx, timeout → người dùng thấy gì, có thử lại không?
7. **Điều hướng**: vào từ đâu, tham số gì, ra đâu, trả kết quả về màn trước không, deep link/notification mở được không? (→ skill `flutter-push-deeplink` nếu dự án có)
8. **Bảo mật & quyền riêng tư**: dữ liệu nhạy cảm? lưu ở đâu? quyền hệ thống (camera, ảnh, thông báo, vị trí) xin lúc nào, bị từ chối thì sao? Có widget mới → a11y (→ `flutter-accessibility`).
9. **Analytics/log**: event nào cần ghi; không log PII. (→ skill `flutter-crash-analytics` nếu dự án có)
10. **Đa ngôn ngữ & định dạng**: string mới, định dạng ngày/số/đơn vị. (→ skill `flutter-i18n` nếu dự án có)
11. **Hiệu năng**: list dài? ảnh lớn? tính toán nặng? realtime/polling? (→ `flutter-performance`)
12. **Test**: unit test cho state/repository (case nào), widget test cho trạng thái nào, kiểm tra thủ công gì trên máy thật.
13. **Phạm vi**: file sửa / file mới / KHÔNG đụng; có cần feature flag/remote config không?
