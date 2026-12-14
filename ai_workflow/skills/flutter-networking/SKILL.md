---
name: flutter-networking
description: Gọi API Flutter đúng chuẩn – dùng client/ApiService sẵn có (http hoặc dio), timeout, phân loại lỗi, refresh token một lần cho nhiều request, retry chỉ idempotent, huỷ request khi rời màn, parse JSON chịu lỗi, upload, phân trang, cache, log không lộ token, test bằng máy chủ thử cục bộ. Dùng khi thêm/sửa lời gọi API, service, repository, model fromJson/toJson; lỗi 401/timeout/parse; gọi API trùng.
---

# Flutter networking

Nguồn: pub.dev `http`, `dio`, docs.flutter.dev/data-and-backend/networking, kinh nghiệm team.
**Quy tắc số 1: đi qua client/ApiService ĐANG có của dự án** – không tạo `http.get`/`Dio()` mới rải rác trong màn hình.

## 1. Nhận diện (làm trước)
```bash
grep -nE "^\s+(http|dio|retrofit|chopper|graphql_flutter|cached_query_flutter|connectivity_plus):" pubspec.yaml
grep -rlnE "class \w*(Api|Http)(Service|Client)\b" lib | head      # client trung tâm
grep -rn "Interceptor\|onRequest\|refreshToken\|Authorization" lib | head
```
Đọc client trung tâm (base URL theo flavor, header, xử lý lỗi, refresh token) + **một service tương tự** đang có, rồi viết theo đúng mẫu đó.
Dự án dùng cả `http` và `dio` → theo cái mà feature bên cạnh dùng; upload có tiến trình thường là dio.

## 2. Quy tắc bắt buộc
| Chủ đề | Quy tắc |
|---|---|
| Lớp | Widget → State → Repository/Service → client. Widget không gọi API, không parse JSON |
| URL | Base URL theo flavor/env của dự án; path gom ở 1 chỗ (vd. `ApiConfig`), không hardcode domain |
| Timeout | Mọi request có timeout (connect/receive), theo giá trị chung của client |
| Lỗi | Client ném **exception có kiểu**: network/timeout/unauthorized/forbidden/notFound/validation(422, có field errors)/server(5xx)/parse. State map sang thông báo theo l10n của dự án. **Không `catch (e) {}` im lặng** (gotcha G-014) |
| 401 | Refresh token **một lần** cho nhiều request đồng thời (single-flight), xong replay; refresh lỗi → logout sạch (xoá token, về login) |
| Retry | Chỉ request **idempotent** (GET, PUT có id) + backoff, tối đa 2–3 lần. POST tạo mới/submit/thanh toán **không** tự retry trừ khi backend có idempotency key |
| Huỷ | Rời màn hình → huỷ request đang chờ (dio `CancelToken`; http: bỏ kết quả qua cờ dispose) và không cập nhật state đã dispose |
| JSON | `fromJson` chịu field thiếu/null/sai kiểu (`int.tryParse('${v}')`, `?? default`), 1 field lỗi không crash cả màn hình. JSON lớn (> ~50KB) parse bằng `Isolate.run` |
| Ngày giờ | Gửi/nhận UTC ISO-8601 theo convention backend; **ngày nghiệp vụ** (ngày giao của đơn, ngày hết hạn…) gửi rõ ràng, không suy từ `DateTime.now()` ở thời điểm submit |
| Trùng lặp | Chống double-submit (disable nút khi loading); không gọi lại API trong `build()` |
| Log | Log method, path, status, thời gian. **Không log** token, header Authorization, mật khẩu, body chứa PII |
| Bảo mật | Chỉ HTTPS, không tắt verify chứng chỉ, token trong secure storage (skill `flutter-security`) |

Mẫu code (client lỗi có kiểu, refresh token single-flight cho dio và http, CancelToken, phân trang, upload tiến trình, cache) →
[references/patterns.md](references/patterns.md).

## 3. Payload gửi lên – kiểm tra trước khi xong
- Liệt kê field gửi lên (tên, kiểu, đơn vị, null được không) và **đối chiếu với backend** (Swagger/DTO; repo backend nếu có –
  workspace: agent `api-contract-checker`). Field tên khác/thừa/thiếu là lỗi hay gặp nhất.
- Đơn vị và chuyển đổi (kg/lb, giây/phút: tên field `durationMinutes` nhưng gửi giây?) – ghi rõ trong model.
- Field tuỳ chọn: bỏ hẳn hay gửi `null`? Theo hợp đồng (PATCH thường phân biệt "không gửi" và "gửi null").
- Đặc thù API phát hiện được (field nullable bất ngờ, mã lỗi riêng, khác tài liệu) → ghi memory loại `api`.

## 4. Cache & offline
Lưu trữ cục bộ/DB, migration, hàng đợi offline + đồng bộ, xoá dữ liệu khi đăng xuất → skill `flutter-offline-storage` nếu dự án có.
- Chọn theo nhu cầu: **network-first** (dữ liệu phải mới: thanh toán, tồn kho), **cache-then-network / stale-while-revalidate**
  (feed, danh sách, profile), **cache-only khi offline** (nội dung đã tải).
- Dùng lớp cache dự án đang có (vd. `cached_query_flutter`, Hive, `cached_storage`) – không thêm thư viện mới.
- Invalidate cache sau khi tạo/sửa/xoá liên quan; khoá cache theo user (logout phải xoá).
- Không dựa vào `connectivity_plus` để quyết định "có mạng" – chỉ là gợi ý; nguồn thật là kết quả request.

## 5. Test
- Service/repository **THẬT** (client + parse thật, http hoặc dio) gọi `TestApiServer` cục bộ (`test/helpers/test_api_server.dart`: `respond(method, path, {status, json, delay})`, base URL `resolveApiBaseUrl()`); API dev thật gắn `@Tags(['network'])`. Không thay client bằng `MockClient`/dio adapter giả/`http_mock_adapter` (quy tắc "chạy code thật, chỉ giả dữ liệu": `flutter-testing` → `references/rule-real-stack.md`); chỉ khi không dựng được máy chủ thử mới dùng, kèm `// real-stack: ignore <lý do>`.
- Bắt buộc case: 200 dữ liệu đủ, field thiếu/null, 401 → refresh → replay, 401 khi refresh → logout, timeout (`respond(..., delay:)` lớn hơn timeout của client), 422 có lỗi field, 500.
- Kiểm tra **body gửi đi** (không chỉ response): đọc `server.requests` (method, path, query, body) rồi assert từng field quan trọng.
