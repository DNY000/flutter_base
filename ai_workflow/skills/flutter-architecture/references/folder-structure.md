# Cấu trúc thư mục & luật phụ thuộc

**Code mới theo cấu trúc ĐANG CÓ của dự án** (xem `CLAUDE.md` mục "Kiến trúc dự án" + bản đồ module `docs/ai/memory/modules/` (`dev memory search --type module`), hoặc mở 1 feature tương tự đang có làm mẫu).
Không di chuyển/đổi tên file cũ ngoài phạm vi task. Cấu trúc dưới đây dùng cho dự án mới, hoặc dự án chưa có quy ước rõ.

## Dự án mới: feature-first
```
lib/
  app/                    # MaterialApp, router, theme, DI (composition root), flavor
  core/                   # dùng chung, KHÔNG chứa nghiệp vụ của feature: network client, error, logger, extension, utils
  shared/widgets/         # widget dùng chung nhiều feature (button, empty/error view…)
  features/
    <feature>/
      data/               # DTO/model API, data source (remote/local), repository IMPL
      domain/             # (tuỳ chọn) entity, interface repository, use case – thuần Dart
      presentation/       # screen/page, widget riêng của feature, state (cubit/notifier/provider)
  l10n/
test/                     # gương của lib/: test/features/<feature>/{data,domain,presentation}/…
integration_test/
```
- Tên file `snake_case`, 1 public class chính/file; screen `*_screen.dart`, widget `*_widget.dart`/tên rõ nghĩa, state `*_cubit.dart` / `*_notifier.dart` / `*_provider.dart`.
- Không có thư mục `helpers/`, `misc/` gom tạp nham – đặt đúng feature hoặc `core/` theo trách nhiệm.

## Khi nào cần lớp domain
| Có `domain/` (entity + use case) | Bỏ `domain/` (presentation → repository) |
|---|---|
| Logic nghiệp vụ dùng chung nhiều màn/feature (tính giá, quyền, lịch) | Màn CRUD hiển thị dữ liệu API gần như nguyên dạng |
| Nhiều nguồn dữ liệu phải gộp (API + cache + DB) | 1 nguồn, ít biến đổi |
| Quy tắc cần unit test riêng, không dính DTO | — |
Đã có `domain/` ở một feature thì feature mới cùng loại cũng nên có, để dự án nhất quán.

## Luật phụ thuộc (mũi tên chỉ được đi xuống)
```
presentation  ──►  domain  ◄──  data
      │                           ▲
      └──────── (không có domain) ┘
```
| Lớp | Được import | Không được import | ui-lint |
|---|---|---|---|
| `domain/` | Dart thuần, `package:flutter/foundation.dart` (annotation), domain khác | `package:flutter/material/widgets/cupertino`, `data/`, `presentation/`, dio/http/storage | AR001 (chặn) |
| `presentation/` | domain (hoặc repository khi không có domain), shared widgets, core | dio/http/retrofit, shared_preferences/hive/sqflite/drift/firestore trực tiếp | AR002 (chặn) |
| `presentation/` khi dự án có `domain/` | interface/use case ở domain | `data/` (repository impl, DTO) | AR003 (cảnh báo) |
| `data/` | domain (để implement interface), core | `presentation/` | AR004 (chặn) |
- Ghép implementation vào interface ở composition root (`app/di.dart`, Riverpod provider, `main`), không ở widget.
- DTO (data) ≠ entity (domain) khi có domain: map ở repository; UI không thấy field API thô.
- Lỗi: data ném exception có kiểu → repository/use case chuyển thành failure domain → state chuyển thành message l10n.

## Kiểm tra
`dev workflow ui-lint` (và `dev check`, CI) chạy luật AR trên dòng import MỚI của file nằm trong thư mục
`domain/`, `data/`, `presentation|ui|screens|pages|views|widgets/`. Dự án không dùng các tên thư mục này → luật AR không áp dụng.
Dự án vi phạm sẵn ≥ 50 chỗ một luật → luật đó tự hạ 1 mức (quy ước dự án thắng); muốn ép: `UI_LINT_RULES=AR003=fail`.
