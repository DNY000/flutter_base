#!/usr/bin/env python3
"""
test-lint: bắt các lỗi tổ chức/viết test Flutter dễ gây chập chờn hoặc lọt regression – chạy bằng máy, không dựa vào lời dặn.
Chỉ xét DÒNG MỚI THÊM so với merge-base, file `test/**.dart` và `integration_test/**.dart` (code cũ không chặn).
Monorepo (pubspec gốc có `workspace:` hoặc có melos.yaml): quét `test/`, `integration_test/` của gốc VÀ của TỪNG package
(đường dẫn báo lỗi có tiền tố package, vd `packages/a/test/x_test.dart`); TS002/TS004 tính theo package đó
(TS004 tự tắt theo TỪNG package: package a phản chiếu lib/ vẫn được kiểm dù package b đặt tên theo tính năng).
Chạy ĐỘC LẬP (chỉ thư viện chuẩn): `dev workflow ci-init` chép file này thành `.ci/test_lint.py`.

  python3 test_lint.py [--base REF] [--all] [--root DIR] [--rules TS002=fail,TS004=off]     (hoặc qua dev check)
Thoát 1 nếu có lỗi FAIL. Bỏ qua 1 chỗ có lý do: `// test-lint: ignore TS002 <lý do>` cùng dòng hoặc dòng ngay trên;
cả file: `// test-lint: ignore-file <lý do>`. Tắt hẳn: TEST_LINT=off.

Luật (mức mặc định; nguồn: Very Good Ventures testing best practices, Flutter docs, kinh nghiệm flaky):
  TS001 warn  setUp/tearDown (theo TỪNG test) ngoài `group` → state chia sẻ giữa test, phụ thuộc thứ tự; đặt trong group.
              setUpAll/tearDownAll ở top-level KHÔNG bị báo (khởi tạo Hive/thư mục tạm một lần cho file – vô hại với `flutter test`)
  TS002 warn  Future.delayed(thời lượng cố định ≠ Duration.zero) / sleep() trong test/ → chờ cố định thì chập chờn; chờ ĐIỀU KIỆN
              (poll tới khi đạt, có timeout), `tester.pump(Duration)`, hoặc điều khiển thời gian (`fakeAsync` + `async.elapse`, `package:clock`).
              Đồng hồ giả/điều khiển thời gian được phép (chủ dự án quyết 2026-11-13) nên `DateTime.now()`/`fakeAsync` không bị báo; dòng nằm trong thân
              `fakeAsync(…)` cũng không bị báo (Future.delayed ở đó chạy theo đồng hồ giả, không chờ thật). Bỏ qua `tester.runAsync(() => Future.delayed…)`
              (cách chuẩn chờ I/O thật)
  TS003 fail  `skip: true` / @Skip() / `skip: <biến hoặc biểu thức không có chuỗi lý do>` (vd `skip: isCi`) → test bị tắt im lặng;
              `skip: 'lý do cụ thể'` (hoặc `skip: !coDocker ? 'cần docker' : false`) hoặc cách ly (quarantine)
  TS004 warn  file test không có file lib/ tương ứng (test/a/b_test.dart ↔ lib/a/b.dart) → khó tìm test của một file.
              TỰ TẮT khi < 50% test hiện có của dự án (monorepo: của TỪNG package) phản chiếu lib/ (bố cục đặt tên theo tính năng/ticket)
              – chỉ bật nếu đặt TS004=warn|fail rõ ràng
  TS005 warn  TỪNG test(…)/testWidgets(…)/patrolTest(…) không có assert nào trong thân (expect/verify/blocTest/goldenTest…) → test không kiểm gì.
              Gọi helper (tên expect…/verify…/assert…/check…, hoặc hàm có chứa expect – cùng file, hoặc ở file KHÔNG phải `*_test.dart` khác
              dưới test/ + integration_test/ của CÙNG package, vd test/helpers/*.dart; chỉ lập chỉ mục khi có test bị nghi, hàm `_riêng` của
              file khác không tính) không bị báo. Wrapper test tự định nghĩa (`void testX(String n, Function f) { test(n, () { f(); }); }`:
              hàm có tham số callback / mô tả test lấy từ tham số / thân test gọi tham số) bỏ qua thân wrapper – assert nằm ở nơi gọi wrapper.
              Helper tên khác quy ước mà không dò ra → `// test-lint: ignore TS005 <lý do>`. File không có test nào và không có assert vẫn bị báo ở dòng đầu.
  TS006 warn  `BlocProvider/ChangeNotifierProvider/Provider(create: (_) => biếnCóSẵn)` → provider ĐÓNG/dispose đối tượng của test khi gỡ widget; dùng `.value`
  TS007 warn  `ProviderContainer(…)` (Riverpod) không `.test()` và file không có `.dispose` → rò container giữa các test; dùng `ProviderContainer.test()` hoặc `addTearDown(container.dispose)`
  TS008 warn  test bị comment-out cả khối (`// test('…', () {` rồi các dòng `//` tiếp theo) → test chết im lặng; xoá hẳn, hoặc `skip: 'lý do'` để còn thấy trong báo cáo
  TS009 warn  vi phạm quy tắc "test chạy code THẬT, chỉ giả dữ liệu" (docs/plans/test-real-stack.md) trong test/ VÀ integration_test/: `extends Mock`/`with Mock…`,
              `class Fake<X>`/`class Mock<X>`, `implements <lớp định nghĩa trong lib/>`, `extends Fake`, `MockCubit/MockBloc/MockNotifier`, `whenListen(`,
              stub mocktail `when(() => đối_tượng.hàm(`, `registerFallbackValue(`, `<provider>.overrideWith(…)/overrideWithValue(…)`.
              Lớp trong lib/ dò bằng quét `class X` ở lib/ của CÙNG package (không quét được → chỉ dựa dấu hiệu tên Mock/Fake). Mock lớp NGOÀI lib/ ở
              ranh giới I/O vẫn bị báo – hợp lệ thì ghi lý do: `// real-stack: ignore <lý do ≥ 8 ký tự>` (cùng dòng hoặc dòng trên);
              cả file: `// real-stack: ignore-file <lý do ≥ 8 ký tự>`. Thiếu lý do → vẫn báo.
              KHÔNG báo lớp GIỜ cố định ở ranh giới (`class FixedClock implements Clock` – tên kết thúc bằng Clock/DateTimeProvider/TimeProvider/NowProvider,
              không `extends Mock/Fake`): đồng hồ giả được phép từ 2026-11-13.
"""

import argparse
import os
import re
import subprocess
import sys
from pathlib import Path

RULES = {
    "TS001": ("warn", "setUp/tearDown ngoài `group` – đặt trong group (khởi tạo state theo từng test, không chia sẻ giữa test)"),
    "TS002": ("warn", "chờ cố định (Future.delayed/sleep) → chập chờn – chờ điều kiện bằng poll có timeout, tester.pump(Duration), hoặc điều khiển thời gian bằng fakeAsync (async.elapse) / package:clock"),
    "TS003": ("fail", "skip không có lý do (true / @Skip() / biến) hoặc `solo: true` (bỏ qua mọi test khác mà vẫn báo xanh) – `skip: 'lý do cụ thể'`, hoặc cách ly bằng tag quarantine + test/QUARANTINE.md; biến lý do hợp lệ: `// test-lint: ignore TS003 <lý do>`"),
    "TS004": ("warn", "không có file lib/ nào tên tương ứng – đặt test/<đường dẫn như lib>/<tên>_test.dart cạnh file được test"),
    "TS005": ("warn", "test không có assert nào trong thân (expect/verify/blocTest/goldenTest…); helper ở test/helpers… (file không phải *_test.dart cùng package) được nhận tự động; assert ở chỗ khác → `// test-lint: ignore TS005 <lý do>`"),
    "TS006": ("warn", "cấp đối tượng đã có bằng `create:` – provider sẽ đóng/dispose nó khi gỡ widget; dùng `.value` (BlocProvider.value / ChangeNotifierProvider.value / Provider.value)"),
    "TS007": ("warn", "ProviderContainer tự tạo mà không dispose – dùng ProviderContainer.test() (Riverpod 3, tự dispose) hoặc addTearDown(container.dispose)"),
    "TS008": ("warn", "test bị comment-out cả khối – xoá hẳn hoặc đổi thành `skip: 'lý do'` để còn thấy trong báo cáo"),
    "TS009": ("warn", "giả/mock/stub/override lớp của app trong test – dùng code THẬT, chỉ giả DỮ LIỆU ở ranh giới I/O (docs/plans/test-real-stack.md); "
                      "mock lớp NGOÀI lib/ ở ranh giới I/O (KHÔNG phải HTTP) hợp lệ thì ghi lý do bằng `// real-stack: ignore <lý do ≥ 8 ký tự>`; "
                      "HTTP giả (MockClient, mock Dio) không được miễn – dùng TestApiServer: `server.respond(..., delay: …)` cho trạng thái đang tải"),
}
TEST_DIRS = ("test", "integration_test")
SUPPORT_DIRS = ("helpers", "fakes", "builders", "fixtures", "mocks", "goldens", "failures", "testing", "_examples")
IGNORE = re.compile(r"//\s*test-lint:\s*ignore\s+([A-Z0-9, ]+)")
IGNORE_FILE = re.compile(r"//\s*test-lint:\s*ignore-file\b")
GENERATED = re.compile(r"\.(g|freezed|mocks)\.dart$")
SETUP_RE = re.compile(r"(?<![\w.])(setUp|tearDown)\s*\(")           # *All: khởi tạo một lần cho file, không tính
GROUP_RE = re.compile(r"(?<![\w.])group\s*\(")
DELAY_RE = re.compile(r"\bFuture(?:<[^>]*>)?\.delayed\s*\(\s*(?!(?:const\s+)?Duration(?:\.zero|\s*\(\s*\))\s*[,)])")
SLEEP_RE = re.compile(r"(?<![\w.])sleep\s*\(")
REAL_IGNORE = re.compile(r"//\s*real-stack:\s*ignore\s+(\S.{7,})")        # lý do ≥ 8 ký tự
REAL_IGNORE_FILE = re.compile(r"//\s*real-stack:\s*ignore-file\s+(\S.{7,})")
TS009_NAME_RES = (
    re.compile(r"\bclass\s+\w+[^{;]*?\b(?:extends\s+Mock\b|with\s+Mock\w*)"),
    re.compile(r"\bclass\s+(?:Fake|Mock)[A-Z]\w*"),
    re.compile(r"\bextends\s+Fake\b"),
    re.compile(r"\b(?:MockCubit|MockBloc|MockNotifier)\b"),
    re.compile(r"(?<![\w.])whenListen\s*\("),
    re.compile(r"(?<![\w.])when\s*\(\s*\(\s*\)\s*=>\s*[A-Za-z_]\w*(?:\??\.\w+)*\??\.\w+\s*\("),     # mocktail: when(() => obj.fn(
    re.compile(r"(?<![\w.])registerFallbackValue\s*\("),
    # Thêm 2026-11-17 – CHỈ nối ở cuối (test_audit dùng chỉ số 5 và 6): đường vòng không đi qua `class Mock…`/`when(() =>`
    re.compile(r"@Generate(?:Nice)?Mocks\s*\("),                                                              # mockito codegen (*.mocks.dart bị bỏ qua nên phải bắt chỗ khai báo)
    re.compile(r"(?<![\w.])when\s*\(\s*[a-z_]\w*(?:\??\.\w+)*\??\.\w+\s*\("),                                 # mockito: when(repo.fetch())
    re.compile(r"(?<![\w.])verify(?:Never)?\s*\(\s*(?:\(\s*\)\s*=>\s*)?[a-z_]\w*(?:\??\.\w+)+\s*\("),      # verify(repo.x()) / verify(() => repo.x()) – blocTest `verify:` không khớp vì không có ngoặc ngay sau
    re.compile(r"(?<![\w.])Mock[A-Z]\w*(?:<[^>]*>)?\s*\("),                                                  # MockRepo() sinh bởi codegen / MockClient(…) của package:http
)
IMPLEMENTS_RE = re.compile(r"\bclass\s+\w+[^{;]*?\bimplements\s+([^{;]+)")
EXTENDS_RE = re.compile(r"\bclass\s+\w+[^{;]*?\bextends\s+([A-Za-z_]\w*)")           # class _Stub extends ItemRepository → ghi đè lớp lib/ (2026-11-17)
# Lớp giờ cố định ở RANH GIỚI (FixedClock/TestDateTimeProvider implements Clock của app): được phép từ 2026-11-13 (đồng hồ giả không còn bị cấm).
# Chỉ miễn khi KHÔNG dựa máy móc Mock/Fake (`extends Mock`/`extends Fake`/`with Mock…`) – mocktail vẫn là TS009.
CLOCK_CLASS_RE = re.compile(r"\bclass\s+\w*(?:Clock|DateTimeProvider|TimeProvider|NowProvider)\b")
# HTTP/mạng giả (package:http MockClient, mock Dio…) KHÔNG miễn được bằng `// real-stack: ignore`: quy tắc là mạng = HTTP thật (TestApiServer / API dev).
# Lần thử Claude thật (2026-11-17): widget-tester dùng MockClient + ignore "ranh giới I/O" với lý do sai (TestApiServer có `delay`), lint vẫn báo OK.
NETWORK_MOCK_RE = re.compile(r"(?<![\w.])(?:MockClient|MockHttpClient|MockDio|DioAdapter|HttpMockAdapter)\b")
MOCK_MACHINERY_RE = re.compile(r"\bextends\s+(?:Mock|Fake)\b|\bwith\s+Mock\w*")
OVERRIDE_RE = re.compile(r"(?<![\w.])(\w+)\s*(?:\([^()]*\))?\s*\.overrideWith(?:Value|Build|2)?\s*\(")
LIB_CLASS_RE = re.compile(r"\b(?:class|mixin)\s+([A-Za-z_]\w*)")
LIB_PROVIDER_RE = re.compile(r"\b(?:final|const)\s+(?:[\w<>?, ]+?\s+)?(\w+)\s*=\s*[\w.<>? ]*(?:Provider|Notifier)\w*[.<(]")
RUN_ASYNC_RE = re.compile(r"\brunAsync\s*\(")
FAKE_ASYNC_RE = re.compile(r"(?<![\w.])fakeAsync\s*\(")
SKIP_TRUE_RE = re.compile(r"\bskip\s*:\s*true\b|@Skip\(\s*\)|\bsolo\s*:\s*true\b")   # solo: true = bỏ qua MỌI test khác mà vẫn "All tests passed!"
# create: trả về MỘT biến có sẵn (chữ thường, không gọi hàm) → provider sở hữu và đóng nó; ví dụ hợp lệ: create: (_) => Cubit(repo)
CREATE_EXISTING_RE = re.compile(
    r"\b(?:BlocProvider|ChangeNotifierProvider|ListenableProvider|Provider)\b(?:<[^<>()]*(?:<[^<>()]*>)?[^<>()]*>)?\s*\(\s*"
    r"(?:lazy\s*:\s*\w+\s*,\s*)?create\s*:\s*\(\s*\w*\s*\)\s*=>\s*[a-z_]\w*\s*[,)]")
PROVIDER_CONTAINER_RE = re.compile(r"(?<![\w.])ProviderContainer\s*\(")
DISPOSE_RE = re.compile(r"\.dispose\b")
ASSERT_RE = re.compile(r"\b(expect|expectLater|expectSync|verify|verifyNever|verifyInOrder|verifyNoMoreInteractions|verifyZeroInteractions|"
                       r"blocTest|goldenTest|testGoldens|screenMatchesGolden|multiScreenGolden|check|"
                       r"matchesGoldenFile|matchesSemantics|meetsGuideline|fail)\s*\(|\bexpect\s*:")
# helper assert theo quy ước tên (expectLoaded(…), _verifyCalled(…), assertFoo(…)…) – đỡ báo nhầm TS005 khi test chỉ gọi helper
ASSERT_HELPER_NAME_RE = re.compile(r"(?<![A-Za-z0-9])(?:expect|verify|assert|check|ensure|should|validate)[A-Z_]\w*\s*\(")
# khai báo hàm (cấp file/cục bộ/static): có kiểu trả về (void, Future<…>, Matcher, mọi kiểu viết hoa…) hoặc KHÔNG có kiểu (`expectX(…) async {` / `=>`)
HELPER_DEF_RE = re.compile(r"(?m)^[ \t]*(?:static[ \t]+)?(?:void|[A-Z]\w*(?:<[^()=;{}]*>)?\??)[ \t]+(_?\w+)[ \t]*(?:<[^()=;{}]*>)?\(")
UNTYPED_DEF_RE = re.compile(r"(?m)^[ \t]*(?:static[ \t]+)?(_?[a-z]\w*)[ \t]*(?:<[^()=;{}]*>)?\([^()]*\)\s*(?:async\*?\s*)?(?:\{|=>)")
NOT_A_DEF = frozenset(("if", "for", "while", "switch", "catch", "return", "else", "do", "assert", "await", "throw", "new", "super", "this"))
TEST_CALL_RE = re.compile(r"(?<![\w.$])(test|testWidgets|patrolTest)\s*(?:<[^>]*>)?\(")                       # TS005: mỗi lời gọi là MỘT test
SKIP_CALL_RE = re.compile(r"(?<![\w.$])(test|testWidgets|patrolTest|testGoldens|goldenTest|group)\s*(?:<[^>]*>)?\(")  # TS003: nơi `skip:` có nghĩa (KHÔNG blocTest: skip của nó là SỐ state bỏ qua)
SKIP_NAMED_RE = re.compile(r"(?<![\w.$])skip\s*:")
NONEMPTY_STR_RE = re.compile(r"'[^'\n]+'|\"[^\"\n]+\"")        # chuỗi literal không rỗng (đã che ruột thành khoảng trắng)
COMMENTED_TEST_RE = re.compile(r"^\s*//(?!/)\s*(?:test|testWidgets|patrolTest|blocTest|group)\s*(?:<[^>]*>)?\(\s*['\"]")
COMMENT_LINE_RE = re.compile(r"^\s*//(?!/)\s*\S")


try:
    from proc_util import run_git as _run_git
except ImportError:             # bản chép `.ci/test_lint.py` chạy độc lập trên CI, không có proc_util
    def _run_git(args, cwd=None, quote_path=True):
        cmd = ["git", "-c", "core.quotePath=false", *args]
        try:
            return subprocess.run(cmd, cwd=cwd, capture_output=True, text=True, timeout=120,
                                  env=dict(os.environ, GIT_TERMINAL_PROMPT="0"))
        except (subprocess.TimeoutExpired, OSError) as e:
            return subprocess.CompletedProcess(cmd, 124, "", f"git {args[0]}: {e}")


def git(root, *args):
    """CompletedProcess (returncode 124 nếu quá hạn); luôn không hỏi mật khẩu."""
    return _run_git(args, cwd=root, quote_path=False)


def severities(spec):
    sev = {k: v[0] for k, v in RULES.items()}
    for part in (spec or "").split(","):
        if "=" in part:
            k, v = (x.strip() for x in part.split("=", 1))
            if k.upper() in sev and v.lower() in ("fail", "warn", "off"):
                sev[k.upper()] = v.lower()
    return sev


def _string_close(text, i):
    """Chuỗi Dart mở bằng dấu nháy tại text[i] → (q, j): q là dấu đóng (một hoặc ba dấu nháy) và j là vị trí nó bắt đầu (hoặc chỗ
    dòng/EOF kết thúc chuỗi chưa đóng). Hiểu raw `r'…'`, triple-quote, escape và nội suy `${…}` lồng nháy/chuỗi khác."""
    n, c = len(text), text[i]
    raw = i > 0 and text[i - 1] == "r" and not (i > 1 and (text[i - 2].isalnum() or text[i - 2] == "_"))
    triple = text[i:i + 3] == c * 3
    q = c * 3 if triple else c
    j = i + len(q)
    while j < n:
        ch = text[j]
        if ch == "\\" and not raw:
            j += 2
            continue
        if ch == "$" and not raw and text.startswith("{", j + 1):
            j = _interp_end(text, j + 2)
            continue
        if text.startswith(q, j) or (not triple and ch == "\n"):
            break
        j += 1
    return q, min(j, n)


def _interp_end(text, k):
    """k = ngay sau `${` → vị trí ngay sau `}` khớp (chuỗi lồng bên trong được bỏ qua trọn vẹn); len(text) nếu không khớp."""
    n, depth = len(text), 1
    while k < n:
        ch = text[k]
        if ch in "'\"":
            q, j = _string_close(text, k)
            k = j + len(q) if text.startswith(q, j) else j
            continue
        if ch == "{":
            depth += 1
        elif ch == "}":
            depth -= 1
            if depth == 0:
                return k + 1
        k += 1
    return n


def _paren_end(text, open_pos):
    """Vị trí `)` khớp với `(` tại open_pos (bỏ qua chuỗi – kể cả nội suy lồng nháy – và comment dòng); -1 nếu không thấy."""
    depth, i, n = 0, open_pos, len(text)
    while i < n:
        c = text[i]
        if c == "/" and text[i:i + 2] == "//":
            i = text.find("\n", i)
            if i < 0:
                return -1
            continue
        if c in "'\"":
            q, j = _string_close(text, i)
            i = j + len(q) if text.startswith(q, j) else j
            continue
        if c == "(":
            depth += 1
        elif c == ")":
            depth -= 1
            if depth == 0:
                return i
        i += 1
    return -1


def mask_code(text):
    """Bản sao CÙNG ĐỘ DÀI: comment (// và /* */) và ruột chuỗi (gồm cả `${…}` lồng nháy) thay bằng khoảng trắng (giữ xuống dòng, giữ dấu nháy).
    Để dò lời gọi test(…)/assert theo vị trí mà không bị chữ trong chuỗi/comment đánh lạc."""
    out, i, n = [], 0, len(text)

    def blank(seg):
        return "".join(c if c == "\n" else " " for c in seg)

    while i < n:
        c = text[i]
        if c == "/" and text[i:i + 2] == "//":
            j = text.find("\n", i)
            j = n if j < 0 else j
            out.append(blank(text[i:j]))
            i = j
        elif c == "/" and text[i:i + 2] == "/*":
            j = text.find("*/", i + 2)
            j = n if j < 0 else j + 2
            out.append(blank(text[i:j]))
            i = j
        elif c in "'\"":
            q, j = _string_close(text, i)
            out.append(q + blank(text[i + len(q):j]))
            if text.startswith(q, j):
                out.append(q)
                j += len(q)
            i = j
        else:
            out.append(c)
            i += 1
    return "".join(out)


def fake_async_lines(masked):
    """Số dòng (từ 1) nằm trong thân `fakeAsync(…)` của bản đã che (`mask_code`). Ở đó Future.delayed/Timer chạy theo đồng hồ giả
    (`async.elapse`), không chờ thật → TS002 và `dev test audit` (fixed_delay) bỏ qua."""
    lines = set()
    for m in FAKE_ASYNC_RE.finditer(masked):
        end = _paren_end(masked, m.end() - 1)
        if end > 0:
            lines.update(range(masked.count("\n", 0, m.start()) + 1, masked.count("\n", 0, end) + 2))
    return lines


def _arg_expr(masked, start, end):
    """Biểu thức bắt đầu tại start tới dấu `,` (hoặc đóng ngoặc) ở độ sâu 0, không vượt end."""
    depth, i = 0, start
    while i < end:
        c = masked[i]
        if c in "([{":
            depth += 1
        elif c in ")]}":
            if depth == 0:
                break
            depth -= 1
        elif c == "," and depth == 0:
            break
        i += 1
    return masked[start:i]


def named_skips(masked, open_pos, end):
    """[(vị trí, biểu thức)] của `skip:` là ĐỐI SỐ TRỰC TIẾP của lời gọi (độ sâu 1, không nằm trong thân closure)."""
    out, depth = [], 0
    for i in range(open_pos, end):
        c = masked[i]
        if c in "([{":
            depth += 1
        elif c in ")]}":
            depth -= 1
        elif depth == 1 and c == "s":
            m = SKIP_NAMED_RE.match(masked, i)
            if m and (i == 0 or not (masked[i - 1].isalnum() or masked[i - 1] in "_.$")):
                out.append((i, _arg_expr(masked, m.end(), end)))
    return out


def skip_without_reason(expr):
    """True nếu biểu thức `skip:` không cho thấy lý do: không phải chuỗi literal không rỗng (hay biểu thức chứa một chuỗi như vậy)
    và cũng không phải false/null. Biểu thức rỗng (giá trị xuống dòng sau `skip:`) → không kết luận."""
    v = expr.strip()
    if not v or v in ("false", "null") or NONEMPTY_STR_RE.search(v):
        return False
    return True


def _defs(masked):
    """[(vị trí bắt đầu, vị trí sau phần mở đầu, tên, vị trí `(` của tham số)] của mọi khai báo hàm (có/không có kiểu trả về), theo thứ tự file."""
    out = [(m.start(), m.end(), m.group(1), m.end() - 1) for m in HELPER_DEF_RE.finditer(masked)]
    out += [(m.start(), m.end(), m.group(1), m.start() + m.group(0).index("(")) for m in UNTYPED_DEF_RE.finditer(masked)
            if m.group(1) not in NOT_A_DEF]
    return sorted(out)


def _def_regions(masked):
    """[(tên, thân xấp xỉ: từ sau khai báo tới khai báo kế tiếp)]."""
    defs = _defs(masked)
    return [(name, masked[end:defs[k + 1][0] if k + 1 < len(defs) else len(masked)]) for k, (_, end, name, _) in enumerate(defs)]


def _calls_any(text, names):
    return any(re.search(r"(?<![\w.])" + re.escape(h) + r"\s*\(", text) for h in names)


def assert_helpers(masked, extra=(), regions=None):
    """Tên hàm khai báo trong file mà thân (tới khai báo tiếp theo) có assert → test gọi chúng coi như có assert.
    `extra`: tên hàm đã biết là có assert ở file khác (helper gọi chúng cũng tính – lặp tới khi không tăng thêm)."""
    regions = _def_regions(masked) if regions is None else regions
    names = set()
    while True:
        grown = False
        for name, region in regions:
            if name != "main" and name not in names and (ASSERT_RE.search(region) or ASSERT_HELPER_NAME_RE.search(region)
                                                         or _calls_any(region, names | set(extra))):
                names.add(name)
                grown = True
        if not grown:
            return names


def has_assert(body, helpers):
    if ASSERT_RE.search(body) or ASSERT_HELPER_NAME_RE.search(body):
        return True
    return _calls_any(body, helpers)


def external_helpers(root, pkg, cache=None):
    """Tên hàm CÔNG KHAI có assert, khai báo trong file .dart KHÔNG phải `*_test.dart` dưới test/ + integration_test/ của package `pkg`
    ('' = gốc; vd test/helpers/*.dart). Quét một lần cho mỗi package (cache = dict dùng chung trong một lần chạy)."""
    if cache is not None and pkg in cache:
        return cache[pkg]
    regions = []
    for t in TEST_DIRS:
        d = Path(root, pkg, t) if pkg else Path(root, t)
        if not d.is_dir():
            continue
        for p in sorted(d.rglob("*.dart")):
            if p.name.endswith("_test.dart") or GENERATED.search(p.name):
                continue
            try:
                masked = mask_code(p.read_text(encoding="utf-8", errors="replace"))
            except OSError:
                continue
            regions.append((masked, _def_regions(masked)))
    names = set()
    for _ in range(4):          # helper gọi helper ở file khác: lặp vài vòng cho tới khi không tăng thêm
        grown = {n for masked, reg in regions for n in assert_helpers(masked, names, reg) if not n.startswith("_")} - names
        if not grown:
            break
        names |= grown
    if cache is not None:
        cache[pkg] = names
    return names


def _brace_end(masked, pos):
    """Vị trí `}` khớp với `{` tại pos (masked đã che chuỗi/comment); -1 nếu không thấy."""
    depth = 0
    for i in range(pos, len(masked)):
        if masked[i] == "{":
            depth += 1
        elif masked[i] == "}":
            depth -= 1
            if depth == 0:
                return i
    return -1


def _body_span(masked, open_paren):
    """(đầu, cuối) thân hàm có `(` tham số tại open_paren: `{…}` hoặc `=> …;`; None nếu không có thân (khai báo trừu tượng)."""
    pe = _paren_end(masked, open_paren)
    if pe < 0:
        return None
    m = re.compile(r"\s*(?:(?:async|sync)\*?\s*)?").match(masked, pe + 1)
    k = m.end()
    if masked.startswith("{", k):
        e = _brace_end(masked, k)
        return (k, e) if e > 0 else None
    if masked.startswith("=>", k):
        depth = 0
        for i in range(k + 2, len(masked)):
            c = masked[i]
            if c in "([{":
                depth += 1
            elif c in ")]}":
                depth -= 1
            elif c == ";" and depth <= 0:
                return (k, i)
    return None


def _param_names(text):
    """Tên các tham số trong `text` (phần giữa dấu ngoặc của khai báo hàm): từ cuối của mỗi đối số ở độ sâu 0, bỏ giá trị mặc định."""
    parts, depth, cur = [], 0, []
    for c in text:
        if c in "([{<":
            depth += 1
        elif c in ")]}>":
            depth -= 1
        if c == "," and depth <= 0:
            parts.append("".join(cur))
            cur = []
        else:
            cur.append(c)
    parts.append("".join(cur))
    names = set()
    for part in parts:
        words = re.findall(r"\w+", part.split("=")[0])
        if words:
            names.add(words[-1])
    return names


def wrapper_defs(masked):
    """[(đầu thân, cuối thân, tên tham số, text tham số)] của hàm (không phải main) có tham số – ứng viên 'wrapper test tự định nghĩa'."""
    out = []
    for _, _, name, op in _defs(masked):
        if name == "main":
            continue
        pe = _paren_end(masked, op)
        span = _body_span(masked, op)
        if pe < 0 or not span or not masked[op + 1:pe].strip():
            continue
        out.append((span[0], span[1], _param_names(masked[op + 1:pe]), masked[op + 1:pe]))
    return out


def is_wrapper_call(masked, wrappers, call_start, open_pos, end):
    """True nếu lời gọi test(…) nằm trong thân một hàm tự định nghĩa mà trông như wrapper: có tham số kiểu callback (Function/Callback),
    hoặc mô tả test lấy thẳng từ một tham số, hoặc thân test gọi một tham số – assert nằm ở nơi gọi wrapper, không phải ở đây."""
    inner = [w for w in wrappers if w[0] < call_start < w[1]]
    if not inner:
        return False
    _, _, params, ptext = min(inner, key=lambda w: w[1] - w[0])
    if re.search(r"\bFunction\b|Callback\b", ptext):
        return True
    if _arg_expr(masked, open_pos + 1, end).strip() in params:
        return True
    return _calls_any(masked[open_pos + 1:end], params)


def workspace_pkgs(root):
    """Monorepo Flutter (pubspec gốc có `workspace:` hoặc có melos.yaml) → thư mục các package con (tương đối gốc, posix) có
    pubspec.yaml; [] nếu không phải monorepo. Cùng cách nhận với test_gate.workspace_dirs (git ls-files; không có git thì duyệt thư mục).
    Chỉ thư viện chuẩn – file này chạy độc lập trong CI (`.ci/test_lint.py`)."""
    root = Path(root)
    try:
        text = (root / "pubspec.yaml").read_text(encoding="utf-8", errors="replace")
    except OSError:
        text = ""
    if not (re.search(r"(?m)^workspace:", text) or (root / "melos.yaml").is_file()):
        return []
    files = set()
    for args in (("ls-files", "--", "*pubspec.yaml"), ("ls-files", "--others", "--exclude-standard", "--", "*pubspec.yaml")):
        r = git(root, *args)
        if r.returncode == 0:
            files |= {f for f in r.stdout.splitlines() if f}
    if not files:       # không phải git repo / chưa có gì được theo dõi → duyệt thư mục (bỏ thư mục sinh ra)
        skip = {".git", ".dart_tool", "build", "node_modules", ".symlinks", "Pods", ".fvm", ".pub-cache"}
        for d, subdirs, names in os.walk(root):
            subdirs[:] = [x for x in subdirs if x not in skip]
            if "pubspec.yaml" in names:
                files.add(Path(d, "pubspec.yaml").relative_to(root).as_posix())
    return sorted({os.path.dirname(f) for f in files if os.path.basename(f) == "pubspec.yaml" and os.path.dirname(f)})


def scan_dirs(pkgs=()):
    """Thư mục test cần quét (tương đối gốc): gốc + từng package."""
    return [f"{p}/{t}" if p else t for p in ("", *pkgs) for t in TEST_DIRS]


def split_test_rel(rel):
    """'packages/a/test/x/y_test.dart' → (parts_package, 'test', parts_còn_lại); None nếu không nằm dưới test/ hay integration_test/."""
    parts = Path(rel).parts
    for i, p in enumerate(parts[:-1]):
        if p in TEST_DIRS:
            return parts[:i], p, parts[i + 1:]
    return None


def group_spans(text):
    spans = []
    for m in GROUP_RE.finditer(text):
        end = _paren_end(text, m.end() - 1)
        if end > 0:
            spans.append((m.end() - 1, end))
    return spans


def mirror_ok(root, rel):
    """test/a/b_test.dart (hoặc _widget_test/_golden_test) ↔ lib/a/b.dart; monorepo: <package>/test/a/b_test.dart ↔ <package>/lib/a/b.dart.
    True nếu không áp dụng hoặc có file lib tương ứng."""
    sp = split_test_rel(rel)
    if sp is None or sp[1] != "test" or any(p in SUPPORT_DIRS for p in sp[2][:-1]):
        return True
    pkg, _, rest = sp
    name = re.sub(r"_(widget_|golden_)?test\.dart$", "", rest[-1])
    if name == rest[-1]:
        return True
    lib = Path(root, *pkg, "lib")
    if Path(lib, *rest[:-1], name + ".dart").exists():
        return True
    # cũng chấp nhận file lib cùng tên ở thư mục khác trong lib/ (cấu trúc test gom khác) → chỉ cảnh báo khi KHÔNG tìm thấy ở đâu
    return any(lib.rglob(name + ".dart")) if lib.is_dir() else True


def mirror_ratio_by_package(root, pkgs=()):
    """{package: (số file test có lib/ tương ứng, tổng)} – package '' là gốc; chỉ gồm package có test/ (bỏ thư mục hỗ trợ).
    Dùng để nhận ra bố cục phẳng THEO TỪNG package (package này phản chiếu lib/ không kéo luật cho package khác)."""
    root = Path(root)
    out = {}
    for pkg in ("", *pkgs):
        tdir = root / pkg / "test" if pkg else root / "test"
        if not tdir.is_dir():
            continue
        ok = total = 0
        for p in tdir.rglob("*_test.dart"):
            rel = p.relative_to(root).as_posix()
            sp = split_test_rel(rel)
            if sp and any(part in SUPPORT_DIRS for part in sp[2][:-1]):
                continue
            total += 1
            ok += 1 if mirror_ok(root, rel) else 0
        out[pkg] = (ok, total)
    return out


def mirror_ratio(root, pkgs=()):
    """(số file test có lib/ tương ứng, tổng) cộng dồn mọi package (gốc + package con). Dự án đơn: đúng tỉ lệ của dự án."""
    ratios = mirror_ratio_by_package(root, pkgs).values()
    return sum(ok for ok, _ in ratios), sum(total for _, total in ratios)


def package_of(rel):
    """'packages/a/test/x_test.dart' → 'packages/a'; file của gốc → ''."""
    sp = split_test_rel(rel)
    return "/".join(sp[0]) if sp else ""


def lib_symbols(root, pkg, cache=None):
    """(tên lớp, tên provider) định nghĩa trong lib/ của package `pkg` ('' = gốc); None nếu không có lib/ (không dò được)."""
    key = ("lib", pkg)
    if cache is not None and key in cache:
        return cache[key]
    d = Path(root, pkg, "lib") if pkg else Path(root, "lib")
    res = None
    if d.is_dir():
        classes, provs = set(), set()
        for p in d.rglob("*.dart"):
            try:
                t = mask_code(p.read_text(encoding="utf-8", errors="replace"))
            except OSError:
                continue
            classes |= set(LIB_CLASS_RE.findall(t))
            provs |= set(LIB_PROVIDER_RE.findall(t))
        res = (classes, provs | {c[:1].lower() + c[1:] + "Provider" for c in classes})
    if cache is not None:
        cache[key] = res
    return res


def clock_boundary_class(code):
    """True nếu dòng khai báo MỘT lớp giờ ở ranh giới (tên kết thúc bằng Clock/DateTimeProvider/TimeProvider/NowProvider) không dựa Mock/Fake."""
    return bool(CLOCK_CLASS_RE.search(code)) and not MOCK_MACHINERY_RE.search(code)


def ts009_hit(code, symbols):
    """True nếu dòng code (đã bỏ comment) vi phạm TS009. symbols = lib_symbols(...) (None → chỉ dựa dấu hiệu tên)."""
    if clock_boundary_class(code):
        return False
    if any(r.search(code) for r in TS009_NAME_RES):
        return True
    classes, provs = symbols if symbols else (set(), set())
    m = IMPLEMENTS_RE.search(code)
    if m and classes and any(n in classes for n in re.findall(r"(?<![\w.])([A-Z]\w*)\b(?!\.)", m.group(1))):
        return True
    m = EXTENDS_RE.search(code)
    if m and m.group(1) in classes:
        return True
    for m in OVERRIDE_RE.finditer(code):
        if not symbols or m.group(1) in provs or m.group(1).endswith(("Provider", "provider")):
            return True
    return False


def lint_file(root, rel, text, lines_to_check, sev, cache=None):
    """[(rule, line, snippet)] cho các dòng trong lines_to_check (None = mọi dòng). cache: dict dùng chung cho cả lần chạy (chỉ mục helper theo package)."""
    if IGNORE_FILE.search(text) or GENERATED.search(rel):
        return []
    real_file_ok = bool(REAL_IGNORE_FILE.search(text))
    src = text.splitlines()
    want = set(range(1, len(src) + 1)) if lines_to_check is None else lines_to_check
    out = []

    def ignored(rule, ln):
        for k in (ln, ln - 1):
            if 1 <= k <= len(src):
                m = IGNORE.search(src[k - 1])
                if m and rule in m.group(1):
                    return True
        return False

    def real_ignored(ln):
        if 1 <= ln <= len(src) and NETWORK_MOCK_RE.search(src[ln - 1]):
            return False        # HTTP giả không được miễn (xem NETWORK_MOCK_RE)
        return real_file_ok or any(1 <= k <= len(src) and REAL_IGNORE.search(src[k - 1]) for k in (ln, ln - 1))

    def add(rule, ln, snippet):
        if sev.get(rule, "off") != "off" and ln in want and not ignored(rule, ln) and not (rule == "TS009" and real_ignored(ln)):
            out.append((rule, ln, snippet.strip()[:90]))

    starts = [0] + [i + 1 for i, c in enumerate(text) if c == "\n"]

    def line_of(pos):
        lo, hi = 0, len(starts) - 1
        while lo < hi:
            mid = (lo + hi + 1) // 2
            if starts[mid] <= pos:
                lo = mid
            else:
                hi = mid - 1
        return lo + 1

    spans = group_spans(text)
    sp = split_test_rel(rel)
    is_unit_dir = bool(sp) and sp[1] == "test"       # TS002 chỉ cho test/ (theo từng package), không cho integration_test/
    masked = mask_code(text)
    for m in SETUP_RE.finditer(masked):
        if not any(a < m.start() < b for a, b in spans):
            add("TS001", line_of(m.start()), src[line_of(m.start()) - 1])
    nocomment = re.sub(r"//.*$", "", text, flags=re.M)
    for m in CREATE_EXISTING_RE.finditer(nocomment):
        add("TS006", line_of(m.start()), src[line_of(m.start()) - 1])
    if not DISPOSE_RE.search(nocomment):
        for m in PROVIDER_CONTAINER_RE.finditer(nocomment):
            add("TS007", line_of(m.start()), src[line_of(m.start()) - 1])
    masked_lines = masked.splitlines()
    fake_async = fake_async_lines(masked) if is_unit_dir else set()
    symbols = lib_symbols(root, package_of(rel), cache) if sev.get("TS009", "off") != "off" and sp else None
    for ln, line in enumerate(src, 1):
        if ln not in want:
            continue
        code = re.sub(r"//.*$", "", line)
        if is_unit_dir and ln not in fake_async and not RUN_ASYNC_RE.search(code) and (DELAY_RE.search(code) or SLEEP_RE.search(code)):
            add("TS002", ln, line)
        if sp and sev.get("TS009", "off") != "off" and ts009_hit(masked_lines[ln - 1] if ln <= len(masked_lines) else code, symbols):
            add("TS009", ln, line)
        if SKIP_TRUE_RE.search(code):
            add("TS003", ln, line)
        if COMMENTED_TEST_RE.match(line) and ln < len(src) and COMMENT_LINE_RE.match(src[ln]):
            add("TS008", ln, line)
    for m in SKIP_CALL_RE.finditer(masked):             # skip: <biến/biểu thức không có chuỗi lý do> (đối số trực tiếp của test/group…)
        end = _paren_end(masked, m.end() - 1)
        if end > 0:
            for pos, expr in named_skips(masked, m.end() - 1, end):
                if skip_without_reason(expr):
                    add("TS003", line_of(pos), src[line_of(pos) - 1])
    n_tests = 0
    if rel.endswith("_test.dart"):
        regions = _def_regions(masked)
        helpers = assert_helpers(masked, (), regions)
        wrappers = None
        suspects = []
        for m in TEST_CALL_RE.finditer(masked):         # TS005 theo TỪNG test, không theo cả file
            end = _paren_end(masked, m.end() - 1)
            if end < 0:
                continue
            n_tests += 1
            body = masked[m.end():end]
            if has_assert(body, helpers) or named_skips(masked, m.end() - 1, end):    # test bị skip: TS003 lo, không báo thêm
                continue
            if wrappers is None:
                wrappers = wrapper_defs(masked)
            if is_wrapper_call(masked, wrappers, m.start(), m.end() - 1, end):        # thân wrapper: assert ở nơi gọi wrapper
                continue
            suspects.append((m, body))
        if suspects:                                    # chỉ lúc này mới quét helper ở file khác của package (chậm hơn)
            ext = external_helpers(root, package_of(rel), cache)
            if ext:
                helpers = assert_helpers(masked, ext, regions) | ext
            for m, body in suspects:
                if not has_assert(body, helpers):
                    add("TS005", line_of(m.start()), src[line_of(m.start()) - 1])
    if want and rel.endswith("_test.dart"):
        first = min(want) if lines_to_check is not None else 1
        if not n_tests and not has_assert(masked, ()):
            add("TS005", first, f"{rel}: không có assert")
        if not mirror_ok(root, rel):
            add("TS004", first, f"{rel}: không có lib/…/{re.sub(r'_(widget_|golden_)?test.dart$', '.dart', Path(rel).name)} tương ứng")
    return sorted(set(out), key=lambda r: (r[1], r[0]))


def added_lines(root, base, dirs=TEST_DIRS):
    """{file: set(số dòng mới thêm)} cho **.dart dưới các thư mục test (gốc + từng package), gồm thay đổi chưa commit và file untracked."""
    out = {}
    diff = git(root, "diff", "-U0", "--no-color", base, "--", *dirs).stdout
    cur = None
    for line in diff.splitlines():
        if line.startswith("+++ "):
            p = line[4:]
            cur = p[2:] if p.startswith("b/") else None
        elif line.startswith("@@") and cur:
            m = re.search(r"\+(\d+)(?:,(\d+))?", line)
            start, count = int(m.group(1)), int(m.group(2) or 1)
            out.setdefault(cur, set()).update(range(start, start + count))
    for f in git(root, "ls-files", "--others", "--exclude-standard", "--", *dirs).stdout.splitlines():
        try:
            n = len((Path(root) / f).read_text(encoding="utf-8", errors="replace").splitlines())
        except OSError:
            continue
        out[f] = set(range(1, n + 1))
    return {f: ls for f, ls in out.items() if f.endswith(".dart")}


def run(root, base=None, all_files=False, sev_spec=None):
    """→ (ok, report, counts)."""
    root = Path(root)
    sev = severities(sev_spec)
    adaptive = ""
    pkgs = workspace_pkgs(root)
    dirs = scan_dirs(pkgs)
    flat = {}       # package → (ok, total) của package có bố cục riêng (TS004 tắt cho package đó, không phải cho cả workspace)
    if sev["TS004"] != "off" and "TS004" not in (sev_spec or "").upper():
        for pkg, (ok_n, total_n) in mirror_ratio_by_package(root, pkgs).items():
            if total_n >= 3 and ok_n * 2 < total_n:    # package có bố cục riêng → giữ, không ép phản chiếu lib/
                flat[pkg] = (ok_n, total_n)
    if flat:
        if pkgs:
            detail = "; ".join(f"chỉ {ok_n}/{total_n} file test của {pkg or 'gốc'} phản chiếu lib/" for pkg, (ok_n, total_n) in sorted(flat.items()))
            adaptive = f"(TS004 tự tắt: {detail} – các package còn lại vẫn kiểm; đặt TEST_LINT_RULES=TS004=warn để ép cho tất cả)"
        else:
            ok_n, total_n = flat[""]
            adaptive = f"(TS004 tự tắt: chỉ {ok_n}/{total_n} file test hiện có phản chiếu lib/ – đặt TEST_LINT_RULES=TS004=warn để ép)"
    sev_off = {**sev, "TS004": "off"}
    if all_files:
        targets = {p.relative_to(root).as_posix(): None for d in dirs if (root / d).is_dir() for p in (root / d).rglob("*.dart")}
    else:
        targets = added_lines(root, base or "HEAD", dirs)
    findings = []
    cache = {}          # chỉ mục helper assert theo package, dùng chung cả lần chạy
    for f, lines in sorted(targets.items()):
        p = root / f
        if not p.exists():
            continue
        sev_f = sev_off if package_of(f) in flat else sev
        for rule, ln, snip in lint_file(root, f, p.read_text(encoding="utf-8", errors="replace"), lines, sev_f, cache):
            findings.append((sev_f[rule], rule, f, ln, snip))
    fails = [x for x in findings if x[0] == "fail"]
    warns = [x for x in findings if x[0] == "warn"]
    if not findings:
        scope = "toàn bộ test/" if all_files else f"{len(targets)} file test đổi"
        if pkgs:
            scope += f", gốc + {len(pkgs)} package"
        return True, f"Test lint: OK ({scope}). {adaptive}".rstrip(), {"fail": 0, "warn": 0}
    lines = [f"Test lint: {len(fails)} FAIL, {len(warns)} WARN" + ("" if all_files else " (chỉ dòng mới thêm)") + ":"]
    for level, rule, f, ln, snip in fails[:60] + warns[:40]:
        lines.append(f"  {level.upper():<4} {rule} {f}:{ln}  {snip}")
        lines.append(f"         → {RULES[rule][1]}")
    if adaptive:
        lines.append(adaptive)
    lines.append("Sai vì có lý do: `// test-lint: ignore TS00x <lý do>` (TS009: `// real-stack: ignore <lý do ≥ 8 ký tự>`). Đổi mức: TEST_LINT_RULES=TS002=fail,TS004=off · tắt: TEST_LINT=off")
    return not fails, "\n".join(lines), {"fail": len(fails), "warn": len(warns)}


def main(argv=None):
    ap = argparse.ArgumentParser(prog="test-lint")
    ap.add_argument("--root", default=os.getcwd())
    ap.add_argument("--base", help="so với ref này (mặc định merge-base với origin/develop|main)")
    ap.add_argument("--all", action="store_true", help="quét toàn bộ test/")
    ap.add_argument("--rules", default=os.environ.get("TEST_LINT_RULES", ""))
    a = ap.parse_args(argv)
    if (os.environ.get("TEST_LINT", "on") or "on").lower() in ("off", "false", "0", "no"):
        print("Test lint: tắt (TEST_LINT=off)")
        return 0
    base = a.base
    if not a.all and not base:
        for ref in ("origin/develop", "develop", "origin/main", "main"):
            r = git(a.root, "merge-base", "HEAD", ref)
            if r.returncode == 0:
                base = r.stdout.strip()
                break
        else:
            base = "HEAD"
            print("Test lint: không tìm thấy merge-base với develop/main (clone nông?) – chỉ xét thay đổi chưa commit; "
                  "CI nên fetch đủ lịch sử (fetch-depth: 0).", file=sys.stderr)
    ok, report, _ = run(a.root, base, a.all, a.rules)
    print(report)
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main())
