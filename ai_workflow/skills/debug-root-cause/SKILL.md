---
name: debug-root-cause
description: Tìm nguyên nhân gốc của lỗi khó (không tái hiện ổn định, chỉ xảy ra trên một thiết bị/người dùng, lỗi im lặng, race condition, lỗi chỉ có ở staging/prod, chậm/hiệu năng tụt) bằng vòng phản hồi đỏ/xanh rồi giả thuyết có thể bác bỏ – trước khi sửa. Dùng khi /fix-bug chưa thấy nguyên nhân, khi được hỏi "nguyên nhân bug là gì", hoặc "debug/chẩn đoán cái này".
argument-hint: <JIRA-KEY | mô tả lỗi | stacktrace>
allowed-tools: Read, Grep, Glob, Edit, Write, Bash(dev jira show *), Bash(git log *), Bash(git show *), Bash(git blame *), Bash(git diff *), Bash(git stash *), Bash(git bisect *), Bash(dev memory *), Bash(flutter test *), Bash(fvm flutter test *), Bash(dart run build_runner *), Bash(fvm dart run build_runner *), Bash(./mvnw -ntp test *), Bash(./mvnw test *), Bash(./mvnw -ntp verify *), Bash(./mvnw verify *), Bash(curl http://localhost*), Bash(curl -s http://localhost*), Bash(curl http://127.0.0.1*), Bash(curl -s http://127.0.0.1*), Bash(bash .devtools/debug/*), Bash(dev e2e *), Bash(dev perf *)
---

# Tìm nguyên nhân gốc: $ARGUMENTS

Mục tiêu: một câu giải thích **cơ chế** lỗi, có bằng chứng. Skill này được thêm test/log tạm để chẩn đoán, KHÔNG sửa code nghiệp vụ
(sửa ở `/fix-bug` nếu dự án có skill đó; chưa có → sửa theo quy trình của dự án). Bỏ qua một pha chỉ khi nêu rõ lý do.

**Che secret** trong mọi lệnh/output/log trích ra: thay bằng `<REDACTED>`; lệnh dùng biến môi trường thay vì dán token.
Output đã che không đủ để chẩn đoán → nói rõ và hỏi người dùng.

## 1. Mô tả lỗi chính xác
- Triệu chứng thấy được (người dùng thấy gì) ≠ lỗi (hệ thống sai ở đâu). Ghi cả hai.
- Ai/khi nào/ở đâu: thiết bị, OS, version app, flavor/môi trường, tài khoản, dữ liệu đặc thù, thời điểm.
- Điều gì KHÔNG lỗi (thiết bị khác, user khác, màn hình khác) – manh mối mạnh nhất.
- `dev memory search "<triệu chứng/dòng lỗi>"` – đã gặp chưa?

## 2. Dựng vòng phản hồi – phần quan trọng nhất
Có một tín hiệu đỏ/xanh **chặt** (đỏ đúng trên lỗi này) thì gần như chắc chắn tìm ra nguyên nhân; không có thì đọc code bao lâu cũng vô ích.
Dồn công sức vào đây. Thử theo thứ tự:
1. **Test fail** ở seam chạm tới lỗi: unit / widget / IT (Testcontainers) – xem skill `tdd` mục Seam.
2. **curl/HTTP script** vào server dev/local (token qua biến môi trường).
3. **Replay dữ liệu thật**: lưu payload/response/log thật (đã che) vào fixture, chạy lại qua đúng đoạn code đó.
4. **Harness tạm**: dựng phần nhỏ nhất của hệ thống (một service, dependency giả) gọi thẳng đường lỗi.
5. **Chạy cả hệ thống tại chỗ**: app Flutter → flow Maestro trên máy ảo (`dev e2e`, skill `e2e-test` nếu dự án có), hiệu năng → `dev perf`
   (skill `flutter-performance`); backend Spring → IT gọi endpoint thật bằng MockMvc + Testcontainers (skill `spring-testing`).
   Skill/lệnh nào dự án không có thì bỏ qua cách đó.
6. **Vòng lặp/fuzz**: lỗi "thỉnh thoảng sai" → chạy 100–1000 lần với input ngẫu nhiên/song song.
7. **Bisect**: lỗi xuất hiện giữa hai mốc (commit, version) → `git bisect run <lệnh kiểm>`.
8. **So sánh**: cùng input qua code cũ vs mới (hoặc 2 cấu hình), diff output.
9. **Người trong vòng lặp** (cuối cùng): cần người bấm trên máy thật → copy `.claude/skills/debug-root-cause/scripts/hitl-loop.sh`
   sang `.devtools/debug/`, sửa các bước. Script cần bàn phím nên **bạn KHÔNG tự chạy được** (Bash tool không có stdin): nhờ người
   dùng chạy `bash .devtools/debug/hitl-loop.sh` trong terminal của họ, xong thì đọc `.devtools/debug/hitl-result.env`.
   dev auto (không có người) → không dùng cách này; ghi bước cần người vào `manual_checks`.

**Làm chặt vòng**: nhanh hơn (bỏ init thừa, thu hẹp test), tín hiệu sắc hơn (assert đúng triệu chứng, không chỉ "không crash"),
tất định hơn (cố định thời gian, seed random, chặn network). Vòng 2 giây ổn định hơn hẳn vòng 30 giây chập chờn.
**Lỗi không tất định** (race, timing): mục tiêu là **tăng tỉ lệ tái hiện**, không phải tái hiện sạch – lặp 100×, chạy song song, thêm tải,
thu hẹp cửa sổ thời gian. 50% là debug được; 1% thì chưa – tiếp tục nâng.

**Xong pha 2 khi** nêu được **một lệnh** đã chạy ít nhất một lần (dán lệnh + output đã che), và lệnh đó:
- [ ] **Đỏ được**: đi qua đúng đường code lỗi và assert đúng triệu chứng người dùng báo.
- [ ] **Tất định**: cùng kết quả mỗi lần (lỗi chập chờn: tỉ lệ cao, đã ghi rõ).
- [ ] **Nhanh**: tính bằng giây.
- [ ] **Agent tự chạy được** (người chỉ tham gia qua `hitl-loop.sh`).

Bắt gặp mình đang đọc code để dựng giả thuyết khi chưa có lệnh này → **dừng lại**, đó chính là lỗi skill này chặn.
**Thật sự không dựng được vòng** (chỉ có ở prod, thiếu quyền log): dừng và nói rõ đã thử gì; xin người dùng (a) quyền vào môi trường tái hiện được,
(b) artifact đã che (log server theo endpoint + thời điểm + user, Crashlytics/Sentry – stacktrace obfuscate → giải mã theo skill `flutter-crash-analytics` nếu dự án có,
video màn hình có giờ), hoặc (c) cho phép thêm log tạm. Khi đó chỉ được kết luận ở mức "suy luận từ code".

## 3. Tái hiện + thu nhỏ
- Chạy vòng, thấy đỏ. Xác nhận đỏ đúng **lỗi người dùng báo**, không phải một lỗi khác gần đó (sai lỗi = sửa sai).
- Ghi lại chính xác triệu chứng (thông báo lỗi, output sai, thời gian) để pha sau kiểm chứng.
- **Thu nhỏ**: bỏ từng input/caller/config/bước dữ liệu, chạy lại sau mỗi lần cắt, chỉ giữ thứ "gánh" lỗi.
  Xong khi bỏ bất kỳ phần nào còn lại cũng làm vòng xanh. Repro tối giản thu hẹp giả thuyết và thành test hồi quy sạch cho `/fix-bug` (nếu dự án có skill đó).

## 4. Giả thuyết – 3 đến 5, có xếp hạng, bác bỏ được
Lập đủ danh sách **trước khi** kiểm cái nào (một giả thuyết sẽ neo vào ý đầu tiên). Mỗi cái nêu dự đoán:
> "Nếu <X> là nguyên nhân thì <đổi Y> sẽ làm lỗi biến mất / <đổi Z> sẽ làm lỗi nặng hơn."

Không nêu được dự đoán → chỉ là cảm giác: bỏ hoặc làm sắc lại. Giả thuyết phải giải thích được mọi quan sát, kể cả "chỗ không lỗi".
Nhóm hay bị bỏ sót:
- **Đồng thời/thời điểm**: race giữa request, `@Async`/event listener dùng chung session/entity, double tap, `setState` sau `await`, timeout với dữ liệu lớn/mạng chậm.
- **Dữ liệu đặc thù**: null/rỗng, ký tự đặc biệt/emoji, ảnh lớn, múi giờ/locale, bản ghi cũ trước migration.
- **Môi trường/nền tảng**: quyền OS, bộ nhớ, background kill, khác biệt iOS/Android (thường chỉ làm lộ một race có sẵn).
- **Thay đổi gần đây**: `git log -n 20 -- <file>`, `git log -S "<symbol>"`.
- **Chỗ nuốt lỗi** (catch rỗng, `.catchError` bỏ qua, `onError` chỉ tắt loading): thường là lý do *không thấy* lỗi, hiếm khi là nguyên nhân gốc.

**Cho người dùng xem danh sách xếp hạng trước khi kiểm** – họ thường biết ngay ("vừa deploy thay đổi ở #3") hoặc đã loại trừ cái nào.
Không chặn chờ: người dùng vắng (dev auto) → làm theo thứ tự của bạn.

## 5. Đo đạc – mỗi probe ứng với một dự đoán
- Đổi **một biến mỗi lần**. Ưu tiên debugger/breakpoint (một breakpoint hơn mười dòng log) → log có chủ đích ở ranh giới phân biệt
  các giả thuyết. Không "log mọi thứ rồi grep".
- **Gắn tag mọi log tạm** bằng tiền tố riêng, ví dụ `[DEBUG-a4f2]` – dọn bằng một lệnh grep. Log không tag sẽ sót lại.
- **Hiệu năng**: log thường vô dụng. Đo baseline trước (Flutter: DevTools timeline/`dev perf`, `Stopwatch`; backend: query plan `EXPLAIN`, JFR, log thời gian query), rồi bisect. Đo trước, sửa sau.
- **Đã thử sửa 3 lần mà vòng vẫn đỏ** (hoặc mỗi bản sửa làm lỗi lộ ra ở chỗ khác) → không phải giả thuyết sai thêm lần nữa, mà là
  thiết kế sai: dừng thử bản vá thứ 4, ghi "KHÔNG có seam đúng / cấu trúc sai" ở §6 và đưa đề xuất thiết kế lại cho người dùng.

## 6. Kết luận
Viết theo mẫu trong `references/conclusion-template.md` (nguyên nhân gốc là cơ chế, giả thuyết đúng + probe xác nhận, vì sao không thấy lỗi / chỉ ở điều kiện X,
vòng phản hồi + repro tối giản, seam cho test hồi quy hoặc "không có seam đúng", bằng chứng, mức chắc chắn, hướng sửa, chỗ khác cùng pattern).

## 7. Dọn dẹp (bắt buộc trước khi báo xong)
- [ ] Gỡ hết log tạm: `grep -rn "\[DEBUG-" lib/ src/ test/` trả về rỗng.
- [ ] Harness/script tạm đã xoá hoặc nằm trong `.devtools/debug/` (không commit); test tái hiện giữ lại để `/fix-bug` (nếu dự án có) dùng làm test hồi quy.
- [ ] `git status` chỉ còn những gì cố ý giữ.

Bước tiếp: `/fix-bug` nếu dự án có (dùng vòng + repro ở trên, nêu giả thuyết đúng trong commit message). Nguyên nhân không hiển nhiên → `/remember`
loại `bug` hoặc `gotcha` (kèm "Đã thử nhưng sai" = các giả thuyết đã bị bác).
Câu giải thích gửi khách hàng: ngắn, không thuật ngữ, không đổ lỗi cho thiết bị khi chưa chứng minh.
