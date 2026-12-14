# Module sâu – từ vựng và nguyên tắc

Dùng đúng các từ này khi bàn về thiết kế (không thay bằng "component", "service", "API", "boundary").

## Từ vựng
- **Module**: bất cứ thứ gì có interface và implementation – hàm, class, package, hay một lát xuyên tầng. Không phân biệt kích thước.
- **Interface**: mọi điều caller phải biết để dùng đúng – chữ ký kiểu, nhưng cả bất biến, thứ tự gọi, kiểu lỗi, cấu hình bắt buộc, đặc tính hiệu năng.
- **Implementation**: phần ruột bên trong.
- **Độ sâu (depth)**: lượng hành vi caller (hoặc test) dùng được trên mỗi đơn vị interface phải học. **Sâu** = nhiều hành vi sau interface nhỏ;
  **nông** = interface gần phức tạp bằng implementation.
- **Seam** (Feathers): chỗ có thể thay hành vi mà không sửa tại chỗ đó – *vị trí* interface của module nằm. Đặt seam ở đâu là một quyết định riêng.
- **Adapter**: thứ cụ thể thoả interface tại một seam (repository Dio, fake in-memory, `JpaRepository`, mock Stripe).
- **Đòn bẩy (leverage)**: caller được gì từ độ sâu – một implementation trả công cho N nơi gọi và M test.
- **Tính cục bộ (locality)**: người bảo trì được gì – thay đổi, bug, kiến thức, kiểm chứng tập trung một chỗ. Sửa một lần, đúng mọi nơi.

## Nguyên tắc
- **Độ sâu là thuộc tính của interface.** Module sâu vẫn có thể gồm nhiều phần nhỏ bên trong (seam nội bộ cho test riêng của nó), chỉ là không lộ ra interface.
- **Phép thử xoá**: tưởng tượng xoá module. Độ phức tạp biến mất → nó chỉ chuyển tiếp. Độ phức tạp hiện lại ở N caller → nó đang gánh việc.
- **Interface là bề mặt test.** Caller và test đi qua cùng một seam. Muốn test *vượt qua* interface → module đang sai hình dạng.
- **Một adapter = seam giả định; hai adapter = seam thật.** Không tạo interface/port nếu không có thứ gì thật sự thay đổi qua nó
  (thường là: production + test). Interface một implementation chỉ là lớp gián tiếp.
- Khi thiết kế interface hỏi: giảm được số method? đơn giản tham số? giấu thêm độ phức tạp vào trong?
- Dễ test: nhận dependency thay vì tự tạo; trả kết quả thay vì side effect; bề mặt nhỏ.

## Làm sâu một cụm module – theo loại dependency
1. **Trong tiến trình** (tính toán thuần, state trong bộ nhớ): luôn gộp được; test thẳng qua interface mới, không cần adapter.
2. **Thay được tại chỗ** (có bản chạy local: Testcontainers MySQL, Hive thư mục tạm, `SharedPreferences.setMockInitialValues`): gộp được;
   test chạy với bản local, seam ở bên trong.
3. **Từ xa nhưng mình sở hữu** (backend của team gọi từ app, service nội bộ): định nghĩa **port** tại seam; logic nằm trong module sâu,
   transport được inject là adapter: HTTP (Dio/RestTemplate) cho production, in-memory cho test.
4. **Bên ngoài thật** (Firebase, Stripe, S3, push, OpenAI): module nhận port được inject; test dùng adapter giả.

## Chiến lược test: thay thế, không chồng lớp
Khi đã có test ở interface của module sâu, test cũ trên các module nông thành rác → xoá. Test mới assert kết quả quan sát được qua interface,
sống sót qua refactor nội bộ. Test phải đổi khi implementation đổi → nó đang test vượt interface.

## Thiết kế hai lần (khi muốn so phương án interface)
Ý đầu tiên hiếm khi là tốt nhất. Viết cho người dùng: ràng buộc interface mới phải thoả, các dependency + loại, phác code minh hoạ.
Rồi chạy song song ≥ 3 subagent (context mới), mỗi cái một ràng buộc khác hẳn:
(1) tối thiểu interface – 1–3 điểm vào; (2) linh hoạt tối đa; (3) tối ưu cho caller phổ biến nhất – ca mặc định tầm thường;
(4) nếu có dependency xuyên seam – thiết kế quanh port & adapter.
Mỗi cái trả về: interface (kiểu, method, bất biến, lỗi) · ví dụ dùng · thứ được giấu sau seam · chiến lược dependency/adapter · đánh đổi.
Trình bày lần lượt, so sánh theo độ sâu, tính cục bộ, vị trí seam; rồi **khuyến nghị dứt khoát** (có thể lai).
