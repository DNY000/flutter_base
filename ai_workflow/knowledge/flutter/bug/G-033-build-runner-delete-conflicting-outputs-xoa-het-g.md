---
id: G-033
type: gotcha
area: flutter/bug
title: build_runner --delete-conflicting-outputs xoá hết .g.dart đã commit rồi chết giữa chừng (prompt Delete these files? crash khi không có terminal)
tags: [build_runner, codegen, json_serializable, g.dart]
triggers: [Found 25 declared outputs which already exist on disk, Delete these files?, Null check operator used on a null value, BuildEnvironment.prompt, build_runner]
files: [lib/models/]
jira: 
created: 2026-11-13
updated: 2026-11-13
confidence: high
status: active
---
## Hiện tượng

Dự án commit sẵn các file `*.g.dart` (25 file). Chạy `fvm dart run build_runner build --delete-conflicting-outputs`
khi thư mục `.dart_tool/build` chưa có (máy mới, vừa xoá `.dart_tool`, chạy lần đầu):
- Lệnh chạy quá 10 phút không in gì (bị đẩy xuống nền), rồi không còn tiến trình nào.
- `git status` báo ` D` cho **cả 25** file `.g.dart` — bị xoá mà không được sinh lại. Cây làm việc hỏng (thiếu part file).

## Nguyên nhân

Không có asset graph trong `.dart_tool/build` nên build_runner coi mọi `.g.dart` đang nằm trên đĩa là "conflicting outputs".
Cờ `--delete-conflicting-outputs` xoá chúng **trước** khi build; nếu build chết sau đó thì không còn gì.

Chạy `build` không kèm cờ thì thấy rõ lý do: sau khi biên dịch build script và tạo asset graph, nó in
`Found 25 declared outputs which already exist on disk ... Delete these files? 1 - Delete 2 - Cancel build 3 - List conflicts`
rồi crash `Null check operator used on a null value` ở `BuildEnvironment.prompt` vì stdin không phải terminal (chạy từ agent/CI).

**Vì sao build chết** (đọc từ log, đã kiểm chứng): `riverpod_generator` ném
`Exception: Missing implementation of visitDotShorthandPropertyAccess` khi chạy trên một file dùng cú pháp
dot-shorthand (`.center`…). Warning kèm theo: `SDK language version 3.13.0 is newer than analyzer language version 3.9.0`.
Tức analyzer mà build_runner kéo về cũ hơn SDK, **build toàn bộ không bao giờ chạy qua được** ở dự án này
(có thể đó là lý do `.g.dart` được commit). Lần đầu trông như "treo > 10 phút" vì output qua `| tail` bị buffer.
Nên coi mọi lần chạy build_runner trên cả dự án là sẽ để lại cây không có `.g.dart`.

## Cách xử lý

1. Khôi phục file bị xoá về đúng bản đã commit:
   `git ls-files -d | grep '\.g\.dart$' | xargs git restore --`
   (kiểm trước: `git ls-files -d | grep -v '\.g\.dart$'` phải rỗng, tức không xoá nhầm file khác.)
2. Chỉ sinh các file model đã đổi, **trong một bản sao riêng** để cây thật không bị xoá (đã chạy được, 5 giây):
   - Chép tối thiểu sang thư mục tạm: `lib/`, `packages/` (nếu có path dependency), `pubspec.yaml`, `pubspec.lock`,
     `analysis_options.yaml`, `.fvmrc`, `.dart_tool/package_config.json`, `.dart_tool/package_graph.json` (~2.5MB).
   - Trong bản sao: `<đường dẫn SDK fvm>/bin/dart run build_runner build --delete-conflicting-outputs
     --build-filter="lib/models/x/a.g.dart" --build-filter="lib/models/x/b.g.dart"`.
     `--build-filter` làm riverpod_generator chỉ chạy trên đúng file cần, nên không đụng file dot-shorthand gây sập.
   - `diff -u` file sinh ra với bản trong repo (chỉ được khác đúng các dòng mới), rồi `cp` hai file về repo.
3. Ghi output ra file (`> log 2>&1`), **không** `| tail` — pipe làm file output rỗng đến khi lệnh kết thúc.
4. `git status` / `git diff --stat`: chỉ những `.g.dart` của model đã sửa đổi (vài dòng mỗi file).

## Cách tránh

Không chạy `build_runner build --delete-conflicting-outputs` trên cả dự án khi repo commit `.g.dart`:
luôn dùng `--build-filter` và bản sao riêng như trên. Chỉ sinh file nào thực sự đổi, người dùng cũng yêu cầu vậy.
Nếu lỡ chạy trên cây thật, `git restore` lại ngay (bước 1).
