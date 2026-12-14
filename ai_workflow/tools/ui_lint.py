#!/usr/bin/env python3
"""
ui-lint: bắt các lỗi quen tay của AI (và người) trong code Flutter – UI, vòng đời/rò rỉ bộ nhớ, hiệu năng, sai lớp kiến trúc –
chạy bằng máy, không dựa vào agent nhớ lời dặn.
Chỉ xét DÒNG MỚI THÊM so với merge-base (code cũ không chặn), file `lib/**.dart` (bỏ file generated và file định nghĩa theme/token).
Monorepo (pubspec gốc có `workspace:` hoặc có melos.yaml): quét `lib/` của gốc VÀ của TỪNG package; đường dẫn báo lỗi có tiền tố package
(`packages/ui/lib/a.dart:3`); l10n, tên package (luật AR*), file theme/token tính riêng từng package.

  python3 ui_lint.py [--base REF] [--all] [--root DIR]     (hoặc: dev workflow ui-lint)
Thoát 1 nếu có lỗi FAIL. Bỏ qua 1 chỗ có lý do: comment `// ui-lint: ignore LC001 <lý do>` cùng dòng hoặc dòng ngay trên;
cả file: `// ui-lint: ignore-file <lý do>`.

Luật (mức mặc định; đổi bằng UI_LINT_RULES="UI003=fail,UI007=off"):
  UI001 fail  Màu literal Color(0x…)/Color.fromARGB/fromRGBO → token theme (colorScheme / ThemeExtension / AppColors)
  UI002 warn  Colors.<tên> (trừ transparent) → token theme; Colors.* hay sai ở dark mode
  UI003 warn  fontSize: <số> → textTheme / style chung của dự án
  UI004 fail  fontFamily: '…' → khai ở ThemeData/TextTheme một lần
  UI005 fail  String hiển thị hardcode (Text('…'), hintText/labelText/tooltip/semanticLabel: '…') – chỉ khi dự án có l10n
  UI006 warn  IconButton không có tooltip → TalkBack/VoiceOver đọc "button" trơn
  UI007 warn  GestureDetector có onTap → nút tự chế thiếu ripple/Semantics/vùng chạm; dùng InkWell/*Button hoặc bọc Semantics
  UI008 off   (testability, bật bằng UI_LINT_RULES="UI008=warn") nút/ô nhập chính (*Button, FloatingActionButton, TextField/TextFormField,
              InkWell/GestureDetector có onTap) không có Semantics(identifier: …) bọc ngoài trực tiếp hay bên trong → Maestro không chọn được
  UI009 warn  spacing/radius/size số literal: EdgeInsets.all/symmetric/only/fromLTRB(12), SizedBox(height: 16), BorderRadius.circular(8),
              Radius.circular, Gap(8), spacing:/runSpacing:/mainAxisSpacing: 8 → token của dự án. CHỈ áp khi lib/ có class token khoảng
              cách/bo góc (AppSpacing, Gaps, AppDimens, AppRadius, *Insets…); miễn 0, 1, double.infinity, biểu thức (16.h, x * 2)
  UI010 warn  widget mới (class … extends StatelessWidget/StatefulWidget/Consumer*/Hook*) trùng widget đã có trong lib/: cùng tên ở file khác,
              gần cùng tên (PrimaryButton2, NewPrimaryButton, PrimaryButtonWidget, _PrimaryButton ≈ PrimaryButton), hoặc cùng loại
              (từ cuối: Button/Card…) + cùng bộ ≥ 3 tham số constructor → tái dùng/mở rộng widget có sẵn. Widget private cùng tên ở
              file khác (_Header) và dãy đánh số (Step1/Step2) không tính
 Vòng đời / rò rỉ bộ nhớ
  LC001 fail  Controller/FocusNode/StreamController/ValueNotifier tạo ra nhưng file không gọi .dispose()/.close() cho nó
  LC002 fail  StreamSubscription (= x.listen(…)) / Timer lưu vào biến nhưng không .cancel()
  LC003 warn  .listen(…) không giữ subscription → không cancel được khi màn đóng (trừ ref.listen của Riverpod)
  LC004 warn  addListener không có removeListener cùng đối tượng
  LC005 fail  Tạo controller/FocusNode/GlobalKey/StreamController trong build() → tạo mới mỗi lần rebuild, mất state, rò rỉ
 Hiệu năng
  PF001 warn  FutureBuilder/StreamBuilder gọi hàm ngay trong future:/stream: → gọi lại API mỗi lần rebuild
  PF002 warn  MediaQuery.of(context).size/padding/… → MediaQuery.sizeOf(context)… (chỉ rebuild khi giá trị đó đổi)
  PF003 warn  shrinkWrap: true → layout toàn bộ item; dùng CustomScrollView + Sliver
  PF004 warn  ListView/GridView(children: …map / List.generate / for) → dựng hết item; dùng .builder
  PF005 warn  Image.network / CachedNetworkImage thiếu cacheWidth / memCacheWidth → giải mã ảnh full size, tốn RAM
  PF006 warn  SvgPicture.asset/network/string/file/memory → flutter_svg parse lúc chạy, optimizer tắt: <mask>/clip-path thành saveLayer MỖI frame;
              biên dịch lúc build (vector_graphics_compiler + SvgPicture(AssetBytesLoader(…))) hoặc PNG/WebP cho icon nhỏ
  PF007 warn  Opacity(opacity: <không phải hằng 0/1>) → saveLayer; FadeTransition/AnimatedOpacity, hoặc đưa alpha vào màu
  PF008 warn  ShaderMask / BackdropFilter / ColorFiltered → mỗi cái là saveLayer; tránh phủ cây con lớn/list, bake màu vào asset
  PF009 warn  DecorationImage có colorFilter:, hoặc Image(.asset/.network/…) có CẢ color: lẫn colorBlendMode: → blend/filter áp lại mỗi frame
              (kèm repeat: ImageRepeat.repeat thì áp TỪNG Ô mỗi frame – tệ hơn); bake màu vào asset
  PF010 warn  (cấp dự án, chỉ báo không chặn) có MaterialApp + ThemeData( nhưng không có pageTransitionsTheme → Android mặc định
              FadeForwards fade cả hai trang full-screen; đặt PageTransitionsTheme(builders: {TargetPlatform.android: CupertinoPageTransitionsBuilder()})
 Kiến trúc (chỉ khi file nằm trong thư mục lớp: domain/ · data/ · presentation|ui|screens|pages|views|widgets/)
  AR001 fail  domain/ import Flutter UI hoặc data/ / presentation/ → domain phải thuần Dart
  AR002 fail  presentation import HTTP/storage (dio, http, retrofit, shared_preferences, hive, sqflite, firestore…) → qua repository
  AR003 warn  presentation import data/ trực tiếp khi dự án có lớp domain/ → phụ thuộc interface/use case
  AR004 fail  data/ import presentation → phụ thuộc ngược chiều
Ngoài luật trên: báo (không chặn) analysis_options.yaml thiếu luật analyzer chống rò rỉ/async (lint_rules_audit; monorepo: của gốc VÀ của
từng package có file riêng – package `include:` về gốc thì tính theo gốc) và PF010 (theme_transition_audit).
UI009/UI010 mới, mức warn – chưa đo độ ồn trên app thật; ồn thì UI_LINT_RULES="UI009=off". Token (UI009) và danh sách widget (UI010)
tính trên cả dự án (monorepo: mọi package – design system thường là package riêng).
Quy ước dự án (UI_LINT_CONVENTION_MIN) đếm theo TỪNG package: quy ước của package này không hạ luật cho package khác.
Ý tưởng "linter chống lỗi quen tay của model" lấy từ hallmark (MIT, github.com/Nutlope/hallmark) – luật viết lại cho Flutter.
"""

import argparse
import fnmatch
import os
import re
import subprocess
import sys
from pathlib import Path

RULES = {
    "UI001": ("fail", "màu literal – dùng token theme (Theme.of(context).colorScheme / ThemeExtension / AppColors)"),
    "UI002": ("warn", "Colors.* – dùng token theme (Colors.* thường sai ở dark mode / khi đổi brand)"),
    "UI003": ("warn", "fontSize số – dùng textTheme / text style chung của dự án"),
    "UI004": ("fail", "fontFamily literal – khai một lần trong ThemeData/TextTheme"),
    "UI005": ("fail", "string hiển thị hardcode – thêm key l10n (skill flutter-i18n)"),
    "UI006": ("warn", "IconButton thiếu tooltip – screen reader chỉ đọc 'button' (skill flutter-accessibility)"),
    "UI007": ("warn", "GestureDetector onTap – nút tự chế thiếu ripple/Semantics/vùng chạm ≥48dp; dùng InkWell/*Button"),
    "UI008": ("off", "nút/ô nhập thiếu Semantics(identifier: …) – Maestro chỉ thấy identifier, không thấy Key/semanticsLabel; "
                     "bọc Semantics(identifier: 'tên_màn_hành_động') (skill flutter-testing, tool-maestro-selectors)"),
    "UI009": ("warn", "spacing/radius/size số literal – dự án đã có token khoảng cách/bo góc: dùng token (0, 1, double.infinity được "
                      "miễn); giá trị chưa có token → thêm vào file token, đừng rải số"),
    "UI010": ("warn", "widget mới trùng/gần trùng widget đã có (≈ tên ghi ở trên) – tái dùng hoặc mở rộng widget đó; thứ tự tìm: "
                      "token/theme → ui-catalog → widget built-in → package → viết mới (ghi lý do / `// ui-lint: ignore UI010 <lý do>`)"),
    "LC001": ("fail", "tạo ra nhưng không dispose()/close() – rò rỉ bộ nhớ; dispose trong State.dispose() (skill flutter-architecture, classic-bugs)"),
    "LC002": ("fail", "StreamSubscription/Timer không cancel() – chạy tiếp sau khi màn đóng, setState sau dispose"),
    "LC003": ("warn", ".listen() không giữ subscription – không cancel được; lưu vào biến và cancel trong dispose()/close()"),
    "LC004": ("warn", "addListener không có removeListener – listener sống lâu hơn widget"),
    "LC005": ("fail", "tạo trong build() – mỗi lần rebuild tạo mới (mất text/vị trí cuộn/focus, rò rỉ); tạo trong initState/State"),
    "PF001": ("warn", "future:/stream: gọi hàm trong build – mỗi rebuild gọi lại API; tạo Future trong initState/state rồi truyền biến"),
    "PF002": ("warn", "MediaQuery.of(context).x → MediaQuery.xOf(context) (sizeOf, paddingOf…) – chỉ rebuild khi x đổi"),
    "PF003": ("warn", "shrinkWrap: true – layout toàn bộ item mỗi lần; dùng CustomScrollView + SliverList hoặc Expanded"),
    "PF004": ("warn", "ListView/GridView(children: …) dựng hết item – dùng ListView.builder / GridView.builder cho list động"),
    "PF005": ("warn", "ảnh mạng thiếu cacheWidth/cacheHeight (CachedNetworkImage: memCacheWidth) – giải mã full size, tốn RAM"),
    "PF006": ("warn", "SvgPicture.asset/network/string – runtime parse, <mask>/clip-path thành saveLayer mỗi frame; precompile "
                      "vector_graphics_compiler + SvgPicture(AssetBytesLoader(…)) hoặc PNG/WebP cho icon nhỏ (G-018)"),
    "PF007": ("warn", "Opacity(opacity: …) – mỗi widget là một saveLayer; dùng FadeTransition/AnimatedOpacity, alpha trong màu, "
                      "hoặc không phủ cây con lớn (chỉ 0/1 hằng là miễn)"),
    "PF008": ("warn", "ShaderMask/BackdropFilter/ColorFiltered – saveLayer (offscreen pass) mỗi frame; tránh phủ cây con lớn/trong list, "
                      "bake màu/hiệu ứng vào asset"),
    "PF009": ("warn", "DecorationImage có colorFilter, hoặc Image(…) có color: + colorBlendMode: – blend áp lại mỗi frame; kèm "
                      "`repeat: ImageRepeat.repeat` thì filter áp TỪNG Ô mỗi frame (tệ hơn, nhất là trong list); bake màu vào asset (G-020)"),
    "PF010": ("warn", "có ThemeData nhưng không có pageTransitionsTheme – Android mặc định FadeForwards fade cả hai trang full-screen (G-019); "
                      "đặt PageTransitionsTheme(builders: {TargetPlatform.android: CupertinoPageTransitionsBuilder()})"),
    "AR001": ("fail", "domain phải thuần Dart: không import Flutter UI, data/ hay presentation/ (folder-structure.md)"),
    "AR002": ("fail", "UI gọi thẳng HTTP/storage – đi qua repository/use case (folder-structure.md)"),
    "AR003": ("warn", "UI import data/ trực tiếp – dự án có domain/: phụ thuộc interface repository/use case"),
    "AR004": ("fail", "data/ import presentation/ – phụ thuộc ngược chiều (data không biết UI)"),
}
UI_RULES = {k for k in RULES if k.startswith("UI")}
PATTERNS = {
    "UI001": re.compile(r"\bColor\(\s*0x|\bColor\.from(?:ARGB|RGBO)\s*\("),
    "UI002": re.compile(r"\bColors\.(?!transparent\b)[a-z]\w*"),
    "UI003": re.compile(r"\bfontSize\s*:\s*\d"),
    "UI004": re.compile(r"""\bfontFamily\s*:\s*['"]"""),
}
STR_ARG = re.compile(r"""\b(?:Text|SelectableText)\(\s*(['"])((?:\\.|(?!\1).)*)\1""")
STR_NAMED = re.compile(r"""\b(?:hintText|labelText|helperText|errorText|tooltip|semanticLabel|semanticsLabel)\s*:\s*(['"])((?:\\.|(?!\1).)*)\1""")
INTERP = re.compile(r"\$\{[^}]*\}|\$\w+")
IGNORE = re.compile(r"//\s*ui-lint:\s*ignore\s+((?:(?:UI|LC|PF|AR)\d{3}[ ,]*)+)")
IGNORE_FILE = re.compile(r"//\s*ui-lint:\s*ignore-file")
GENERATED = re.compile(r"\.(g|freezed|gr|config|mocks|pb|pbenum|pbjson)\.dart$|/(generated|l10n|gen)/")
# File định nghĩa token: được phép chứa màu/font literal
TOKEN_FILE = re.compile(r"(^|/)(themes?|design_system|tokens?|styles?)/|(^|/)(app_)?(colou?rs?|palette|themes?|tokens?|typography|"
                        r"styles?|text_styles?|dimens|spacing)(_[a-z0-9]+)?\.dart$|_(colou?rs?|palette|themes?|tokens?|styles?)\.dart$", re.I)
UI_FILE = re.compile(r"_(screen|page|widget|dialog|view|picker|sheet|tile|card|item|button|bar)\.dart$")  # màn hình/widget: không miễn
TR_AFTER = re.compile(r"\s*\.\s*(?:tr|plural|trParams|trPlural|i18n)\b")  # 'key'.tr() = đã qua l10n


def git(root, *args):
    try:
        import proc_util
    except ImportError:  # chạy độc lập ngoài dev-tools
        return subprocess.run(["git", *args], cwd=root, capture_output=True, text=True, timeout=600)
    return proc_util.run_git(args, cwd=root)


def has_l10n(root):
    root = Path(root)
    if (root / "l10n.yaml").exists():
        return True
    pub = root / "pubspec.yaml"
    text = pub.read_text(encoding="utf-8", errors="replace") if pub.exists() else ""
    if re.search(r"^\s*(easy_localization|flutter_translate|intl_utils|slang)\s*:", text, re.M):
        return True
    return any((root / d).is_dir() for d in ("assets/langs", "assets/translations", "assets/i18n", "assets/l10n", "lib/l10n"))


def package_name(root):
    try:
        m = re.search(r"^name:\s*([\w]+)", (Path(root) / "pubspec.yaml").read_text(encoding="utf-8", errors="replace"), re.M)
        return m.group(1) if m else None
    except OSError:
        return None


# Luật analyzer bắt rò rỉ / async mà flutter_lints (6.x) KHÔNG bật sẵn; very_good_analysis có đủ.
RECOMMENDED_LINTS = ("cancel_subscriptions", "close_sinks", "unawaited_futures", "use_build_context_synchronously",
                     "prefer_const_constructors")
PROVIDED_BY = {"very_good_analysis": set(RECOMMENDED_LINTS),
               "flutter_lints": {"use_build_context_synchronously"}}


INCLUDE_RE = re.compile(r"(?m)^\s*include\s*:\s*['\"]?([^'\"\s#]+)")


def _analysis_text(path, stop=None, depth=0):
    """(nội dung analysis_options.yaml + các file `include:` đường dẫn tương đối, có chạm tới `stop` không). `include: package:…` giữ
    nguyên trong nội dung (PROVIDED_BY tự nhận). Tối đa 5 cấp include, chống vòng lặp."""
    text = _read_text(path)
    reached = False
    if depth < 5:
        for inc in INCLUDE_RE.findall(text):
            if inc.startswith("package:"):
                continue
            target = (Path(path).parent / inc).resolve()
            if stop is not None and target == Path(stop).resolve():
                reached = True
            elif target.is_file():
                sub, sub_reached = _analysis_text(target, stop, depth + 1)
                text += "\n" + sub
                reached = reached or sub_reached
    return text, reached


def _missing_lints(text):
    on = set()
    for pkg, rules in PROVIDED_BY.items():
        if re.search(rf"^\s*include\s*:\s*package:{pkg}/", text, re.M):
            on |= rules
    for r in RECOMMENDED_LINTS:
        if re.search(rf"^\s*-\s*{r}\s*$|^\s*{r}\s*:\s*(true|warning|error|info)\s*$", text, re.M):
            on.add(r)
        if re.search(rf"^\s*{r}\s*:\s*(false|ignore)\s*$", text, re.M):
            on.discard(r)
    return [r for r in RECOMMENDED_LINTS if r not in on]


def lint_rules_audit(root):
    """Luật khuyến nghị chưa bật trong analysis_options.yaml của `root` (đọc include + linter.rules, không cần pyyaml)."""
    if not (Path(root) / "pubspec.yaml").exists():
        return []
    return _missing_lints(_analysis_text(Path(root) / "analysis_options.yaml")[0])


def lint_rules_audit_packages(root):
    """Monorepo: {package: luật còn thiếu} cho package CÓ analysis_options.yaml riêng (analyzer dùng file gần nhất, không gộp với gốc).
    Package không có file → dùng file gốc (đã kiểm ở lint_rules_audit); package có `include:` đường dẫn tương đối trỏ về file gốc
    → tính theo gốc, không báo lại. Package include file trung gian khác thì gộp nội dung chuỗi include rồi mới kiểm."""
    root = Path(root)
    root_opts = root / "analysis_options.yaml"
    out = {}
    for rel in workspace_members(root):
        opts = root / rel / "analysis_options.yaml"
        if not opts.is_file():
            continue
        text, reached_root = _analysis_text(opts, root_opts if root_opts.is_file() else None)
        if reached_root:
            continue
        missing = _missing_lints(text)
        if missing:
            out[rel] = missing
    return out


THEME_DEF = re.compile(r"\bThemeData\s*(?:\.\s*(?:light|dark|from)\s*)?\(")
THEME_TRANSITION = re.compile(r"\bpageTransitionsTheme\b|\bPageTransitionsTheme\b")
APP_ROOT = re.compile(r"\b(?:MaterialApp|CupertinoApp)\s*[.(]")


def _strip_comments(text):
    return re.sub(r"//[^\n]*|/\*.*?\*/", lambda m: re.sub(r"[^\n]", " ", m.group(0)), text, flags=re.S)


def theme_transition_audit(texts):
    """PF010 (cấp dự án): app có MaterialApp + ThemeData( nhưng không nơi nào đặt pageTransitionsTheme → "" hoặc thông báo.
    `texts` = {đường_dẫn: nội dung} của lib/. Bỏ qua file generated; `// ui-lint: ignore PF010` cùng dòng/dòng trên ThemeData( là bỏ qua."""
    is_app = has_theme = False
    for path, text in texts.items():
        if GENERATED.search(path) or IGNORE_FILE.search(text):
            continue
        code = _strip_comments(text)
        if THEME_TRANSITION.search(code):
            return ""
        is_app = is_app or bool(APP_ROOT.search(code))
        src = text.splitlines()
        for m in THEME_DEF.finditer(code):
            ln = code.count("\n", 0, m.start()) + 1
            near = [src[k - 1] for k in (ln, ln - 1) if 1 <= k <= len(src)]
            if not any((i := IGNORE.search(x)) and "PF010" in i.group(1) for x in near):
                has_theme = True
    if not (is_app and has_theme):
        return ""
    return ("PF010: có ThemeData nhưng không có pageTransitionsTheme – Android mặc định (FadeForwards) fade cả hai trang full-screen "
            "mỗi lần chuyển màn, nặng cho máy yếu. Gợi ý: ThemeData(pageTransitionsTheme: PageTransitionsTheme(builders: "
            "{TargetPlatform.android: CupertinoPageTransitionsBuilder()})) (skill flutter-performance, G-019). "
            "Bỏ qua có lý do: `// ui-lint: ignore PF010 <lý do>` trên dòng ThemeData(; tắt: UI_LINT_RULES=PF010=off")


def severities(spec):
    sev = {k: v[0] for k, v in RULES.items()}
    for part in (spec or "").split(","):
        if "=" in part:
            k, v = (x.strip() for x in part.split("=", 1))
            if k.upper() in sev and v.lower() in ("fail", "warn", "off"):
                sev[k.upper()] = v.lower()
    return sev


def added_lines(root, base):
    """{file: set(số dòng mới thêm)} cho lib/**.dart (đường dẫn tương đối `root`), gồm thay đổi chưa commit và file untracked
    (toàn bộ dòng). `--relative`: root có thể là package con của monorepo (git toplevel ở trên) – đường dẫn vẫn tương đối root."""
    out = {}
    diff = git(root, "diff", "-U0", "--no-color", "--relative", base, "--", "lib").stdout
    cur = None
    for line in diff.splitlines():
        if line.startswith("+++ "):
            p = line[4:]
            cur = p[2:] if p.startswith("b/") else None
        elif line.startswith("@@") and cur:
            m = re.search(r"\+(\d+)(?:,(\d+))?", line)
            start, count = int(m.group(1)), int(m.group(2) or 1)
            out.setdefault(cur, set()).update(range(start, start + count))
    for f in git(root, "ls-files", "--others", "--exclude-standard", "--", "lib").stdout.splitlines():
        try:
            n = len((Path(root) / f).read_text(encoding="utf-8", errors="replace").splitlines())
        except OSError:
            continue
        out[f] = set(range(1, n + 1))
    return {f: ls for f, ls in out.items() if f.endswith(".dart")}


def _yaml_top_list(text, key):
    """Danh sách `key:` ở cấp cao nhất của YAML (mỗi dòng `- a` hoặc `[a, b]`) – chỉ thư viện chuẩn, không cần PyYAML."""
    m = re.search(rf"(?m)^{re.escape(key)}:[ \t]*(\[[^\]\n]*\])?[ \t]*(?:#.*)?$", text)
    if not m:
        return []
    if m.group(1):
        raw = m.group(1).strip("[]").split(",")
    else:
        raw = []
        for line in text[m.end():].splitlines():
            if not line.strip() or line.lstrip().startswith("#"):
                continue
            item = re.match(r"^[ \t]+-[ \t]*(.*)$", line)
            if not item:
                break
            raw.append(item.group(1))
    return [r for r in (re.sub(r"[ \t]+#.*$", "", x).strip().strip("'\"").strip() for x in raw) if r]


def _read_text(p):
    try:
        return Path(p).read_text(encoding="utf-8", errors="replace")
    except OSError:
        return ""


def _expand_member(base, pattern):
    """Đường dẫn/glob trong `workspace:` → thư mục có pubspec.yaml (bỏ thư mục ẩn như .dart_tool)."""
    pattern = pattern.strip().rstrip("/")
    if not pattern:
        return []
    found = sorted(base.glob(pattern)) if any(c in pattern for c in "*?[") else [base / pattern]
    out = []
    for p in found:
        try:
            parts = p.relative_to(base).parts
        except ValueError:
            continue
        if p.is_dir() and (p / "pubspec.yaml").is_file() and not any(x.startswith(".") for x in parts):
            out.append(p)
    return out


def workspace_members(root):
    """Package con của monorepo (đường dẫn posix tương đối root); [] nếu không phải workspace. Nguồn: `workspace:` trong pubspec.yaml
    (cả workspace lồng nhau), không có thì `packages:`/`ignore:` của melos.yaml. Bản gọn của coverage_tool.workspace_members –
    file này chạy độc lập trong CI (.ci/ui_lint.py) nên không import được."""
    root = Path(root)
    out = []

    def add(path):
        try:
            rel = path.relative_to(root).as_posix()
        except ValueError:
            return False
        if rel in out or rel == ".":
            return False
        out.append(rel)
        return True

    def walk(base):
        for pat in _yaml_top_list(_read_text(base / "pubspec.yaml"), "workspace"):
            for p in _expand_member(base, pat):
                if add(p):
                    walk(p)

    walk(root)
    if not out and (root / "melos.yaml").is_file():
        text = _read_text(root / "melos.yaml")
        ignore = _yaml_top_list(text, "ignore")
        for pat in _yaml_top_list(text, "packages"):
            for p in _expand_member(root, pat):
                if not any(fnmatch.fnmatch(p.relative_to(root).as_posix(), ig) for ig in ignore):
                    add(p)
    return out


def package_units(root):
    """[(tiền_tố, thư_mục)] cần quét: gốc (nếu có lib/) rồi từng package của workspace có lib/. Tiền tố '' hoặc 'packages/ui/'."""
    root = Path(root)
    units = [("", root)] if (root / "lib").is_dir() else []
    for rel in workspace_members(root):
        if (root / rel / "lib").is_dir():
            units.append((rel + "/", root / rel))
    return units


def _call_span(text, start):
    """Nội dung trong ngoặc của lời gọi bắt đầu ở `start` (vị trí dấu '(')."""
    depth, i = 0, start
    while i < len(text):
        c = text[i]
        if c == "(":
            depth += 1
        elif c == ")":
            depth -= 1
            if depth == 0:
                return text[start:i + 1]
        i += 1
    return text[start:]


def _user_text(s):
    s = INTERP.sub("", s)
    return len(re.findall(r"[^\W\d_]", s)) >= 2  # ít nhất 2 chữ cái thật (bỏ '$count', '•', ':')


DISPOSABLE = (r"TextEditingController|AnimationController|ScrollController|PageController|TabController|FocusNode|"
              r"FocusScopeNode|StreamController|ValueNotifier|ChangeNotifier|TransformationController|SearchController")
CREATE_FIELD = re.compile(rf"\b(_?[a-zA-Z]\w*)\s*=\s*(?:new\s+)?({DISPOSABLE})\s*(?:<[^>;]*>)?\s*[.(]")
CREATE_ANY = re.compile(rf"\b(?:{DISPOSABLE}|GlobalKey)\s*(?:<[^>;]*>)?\s*[.(]")
SUB_ASSIGN = re.compile(r"\b(_?[a-zA-Z]\w*)\s*=\s*(?:await\s+)?[\w.()\[\]?!<>\s]*?\.listen\s*\(")
TIMER_ASSIGN = re.compile(r"\b(_?[a-zA-Z]\w*)\s*=\s*Timer(?:\.periodic)?\s*\(")
LISTEN = re.compile(r"\.listen\s*\(")
ADD_LISTENER = re.compile(r"([\w.]+)\s*\.\s*addListener\s*\(")
BUILD = re.compile(r"\bWidget\s+build\s*\(\s*BuildContext\s+\w+\s*\)\s*\{")
MQ_OF = re.compile(r"\bMediaQuery\.of\s*\(\s*\w+\s*\)\s*\.\s*(size|padding|viewInsets|viewPadding|orientation|textScaler|"
                   r"textScaleFactor|platformBrightness|devicePixelRatio)\b")
IMPORT = re.compile(r"""^\s*import\s+['"]([^'"]+)['"]""")
LAYER_SEGS = {"domain": "domain", "data": "data", "presentation": "presentation", "ui": "presentation",
              "screens": "presentation", "pages": "presentation", "views": "presentation", "widgets": "presentation"}
IO_PACKAGES = {"dio", "http", "retrofit", "chopper", "graphql", "graphql_flutter", "shared_preferences", "hive", "hive_flutter",
               "hive_ce", "sqflite", "drift", "isar", "objectbox", "flutter_secure_storage", "cloud_firestore",
               "firebase_database", "supabase_flutter", "web_socket_channel"}


def _brace_span(text, open_pos):
    """(start, end) của khối {...} bắt đầu ở open_pos."""
    depth = 0
    for i in range(open_pos, len(text)):
        if text[i] == "{":
            depth += 1
        elif text[i] == "}":
            depth -= 1
            if depth == 0:
                return open_pos, i
    return open_pos, len(text)


def layer_of(rel_path):
    """Lớp kiến trúc theo thư mục sâu nhất có tên lớp (lib/features/x/presentation/widgets/a.dart → presentation)."""
    layer = None
    for seg in Path(rel_path).parts[:-1]:
        layer = LAYER_SEGS.get(seg, layer)
    return layer


def import_target(rel_path, imp, pkg):
    """→ (loại, giá trị): ("layer", lớp trong app) | ("flutter", thư viện) | ("package", tên) | (None, None)."""
    if imp.startswith("dart:"):
        return None, None
    if imp.startswith("package:"):
        name, _, rest = imp[len("package:"):].partition("/")
        if name == "flutter":
            return "flutter", rest
        if pkg and name == pkg:
            return "layer", layer_of("lib/" + rest)
        return "package", name
    target = os.path.normpath(os.path.join(os.path.dirname(rel_path), imp))
    return "layer", layer_of(target)


def _released(text, name):
    """File có dispose()/close()/cancel() cho `name` (kể cả name?.dispose(), widget.name.dispose())."""
    return bool(re.search(rf"\b{re.escape(name)}\s*[?!]?\s*\.\s*(dispose|close|cancel)\s*\(", text))


def _lifecycle_rules(code, hit):
    """LC001–LC005: controller/subscription/listener tạo ra mà không giải phóng. `code` = nguồn đã bỏ comment, hit(rule, vị_trí)."""
    build_spans = [_brace_span(code, m.end() - 1) for m in BUILD.finditer(code)]
    for m in CREATE_FIELD.finditer(code):
        name = m.group(1)
        if any(a <= m.start() <= b for a, b in build_spans):
            continue
        if not re.search(rf"\b{re.escape(name)}\s*[?!]?\s*\.\s*(dispose|close)\s*\(|\.\.\s*(dispose|close)\s*\(\s*\)", code):
            hit("LC001", m.start())
    for a, b in build_spans:
        for m in CREATE_ANY.finditer(code, a, b):
            hit("LC005", m.start())
    for pat in (SUB_ASSIGN, TIMER_ASSIGN):
        for m in pat.finditer(code):
            if not re.search(rf"\b{re.escape(m.group(1))}\s*[?!]?\s*\.\s*cancel\s*\(", code):
                hit("LC002", m.start())
    for m in LISTEN.finditer(code):
        # Câu lệnh chứa .listen: từ dấu ; { } gần nhất phía trước
        start = max(code.rfind(c, 0, m.start()) for c in ";{}") + 1
        stmt = code[start:m.start()]
        if re.search(r"(?<![=!<>])=(?![=>])|\.add\s*\(|\baddAll\s*\(|\breturn\b|=>|\bref\s*\.?\s*$|\bawait\s+for\b", stmt):
            continue
        owner = re.match(r"\s*(?:widget\s*\.\s*)?(\w+)", stmt)
        if owner and _released(code, owner.group(1)):
            continue                     # stream của object được dispose/close (player, controller) → đóng theo object
        hit("LC003", m.start())
    for m in ADD_LISTENER.finditer(code):
        recv = m.group(1)
        handler = re.match(r"\s*([\w.]+)\s*\)", code[m.end():])
        removed = re.search(rf"{re.escape(recv)}\s*[?!]?\s*\.\s*removeListener\s*\(", code) or (
            handler and re.search(rf"\.\s*removeListener\s*\(\s*{re.escape(handler.group(1))}\s*\)", code))
        if not removed and not _released(code, recv.split(".")[-1]):
            hit("LC004", m.start())


def _in_string(code, pos):
    """`pos` nằm trong chuỗi '…'/"…" cùng dòng (đếm quote từ đầu dòng; chuỗi nhiều dòng không xét)."""
    q, i = None, code.rfind("\n", 0, pos) + 1
    while i < pos:
        c = code[i]
        if q:
            if c == "\\":
                i += 1
            elif c == q:
                q = None
        elif c in "'\"":
            q = c
        i += 1
    return q is not None


def _named_arg(span, name):
    """Biểu thức của tham số `name:` ở cấp ngoài cùng của lời gọi `span` (bắt đầu bằng '('); None nếu không có."""
    r = _named_arg_range(span, name)
    return None if r is None else span[r[0]:r[1]].strip()


def _named_arg_range(span, name):
    """(đầu, cuối) của biểu thức tham số `name:` trong `span` (chưa strip); None nếu không có."""
    depth, i, n = 0, 0, len(span)
    while i < n:
        c = span[i]
        if c in "([{":
            depth += 1
        elif c in ")]}":
            depth -= 1
        elif depth == 1 and re.match(rf"\b{name}\s*:", span[i:]) and not (i and (span[i - 1].isalnum() or span[i - 1] in "_$")):
            j, d = span.index(":", i) + 1, 0
            k = j
            while k < n:
                ch = span[k]
                if ch in "([{":
                    d += 1
                elif ch in ")]}":
                    if d == 0:
                        break
                    d -= 1
                elif ch == "," and d == 0:
                    break
                k += 1
            return j, k
        i += 1
    return None


TESTABLE_WIDGET = re.compile(
    r"(?<![\w$.])(?:ElevatedButton|FilledButton|OutlinedButton|TextButton|IconButton|FloatingActionButton|TextField|TextFormField|"
    r"InkWell|GestureDetector)\s*(?:\.\s*\w+\s*)?(?:<[^>(]*>)?\(")
TAP_ONLY = ("InkWell", "GestureDetector")     # chỉ tính khi có onTap (không có onTap = trang trí, không phải nút)
SEMANTICS_CALL = re.compile(r"(?<![\w$.])Semantics\s*\(")


def _has_identifier(span):
    return _named_arg(span, "identifier") is not None


def _testability_rules(code, hit):
    """UI008: nút/ô nhập chính không có Semantics(identifier:) bọc ngoài trực tiếp (là `child:`) hay đặt bên trong nó. Chỉ `identifier`
    tính – semanticsLabel/label/Key không giúp Maestro. Semantics tổ tiên xa (bọc cả màn hình) không tính."""
    wrapped = set()      # vị trí đầu của widget là `child:` trực tiếp của Semantics(identifier: …)
    for m in SEMANTICS_CALL.finditer(code):
        span = _call_span(code, m.end() - 1)
        rng = _named_arg_range(span, "child") if _has_identifier(span) else None
        if rng:
            child = span[rng[0]:rng[1]]
            lead = len(child) - len(child.lstrip())
            const = re.match(r"const\s+", child.lstrip())
            wrapped.add(m.end() - 1 + rng[0] + lead + (const.end() if const else 0))
    for m in TESTABLE_WIDGET.finditer(code):
        name = re.match(r"\w+", code[m.start():]).group(0)
        span = _call_span(code, m.end() - 1)
        if name in TAP_ONLY and not re.search(r"\bonTap\s*:", span):
            continue
        if _in_string(code, m.start()) or m.start() in wrapped:
            continue
        if any(_has_identifier(_call_span(span, im.end() - 1)) for im in SEMANTICS_CALL.finditer(span)):
            continue
        hit("UI008", m.start())


SVG_RUNTIME = re.compile(r"\bSvgPicture\s*\.\s*(?:asset|network|string|file|memory)\s*[(<]")
IMAGE_CTOR = re.compile(r"(?<![\w$.])Image\s*(?:\.\s*(?:asset|network|file|memory)\s*)?(?:<[^>(]*>)?\(")
SAVELAYER_WIDGET = re.compile(r"\b(?:ShaderMask|BackdropFilter|ColorFiltered)\s*\(")


def _performance_rules(code, hit):
    """PF001–PF009: dựng lại/giải mã thừa mỗi lần rebuild; vẽ đắt phía raster (saveLayer)."""
    for m in re.finditer(r"\b(?:FutureBuilder|StreamBuilder)\s*(?:<[^>(]*>)?\s*\(", code):
        span = _call_span(code, m.end() - 1)
        if re.search(r"\b(?:future|stream)\s*:\s*(?!null\b)[\w.!?]+(?:<[^>]*>)?\s*\(", span):
            hit("PF001", m.start())
    for m in MQ_OF.finditer(code):
        hit("PF002", m.start())
    for m in re.finditer(r"\bshrinkWrap\s*:\s*true\b", code):
        hit("PF003", m.start())
    for m in re.finditer(r"\b(?:ListView|GridView)\s*\(", code):
        span = _call_span(code, m.end() - 1)
        if re.search(r"\bchildren\s*:", span) and re.search(r"\.map\s*\(|List\.generate\s*\(|\bfor\s*\(", span):
            hit("PF004", m.start())
    for m in re.finditer(r"\b(Image\.network|CachedNetworkImage)\s*\(", code):
        span = _call_span(code, m.end() - 1)
        if not re.search(r"\b(cacheWidth|cacheHeight|memCacheWidth|memCacheHeight)\s*:", span):
            hit("PF005", m.start())

    def raster_hit(rule, pos):
        if not _in_string(code, pos):      # tên widget nằm trong chuỗi (log, tài liệu) không phải lời gọi
            hit(rule, pos)

    for m in SVG_RUNTIME.finditer(code):
        raster_hit("PF006", m.start())
    for m in re.finditer(r"\bOpacity\s*\(", code):
        value = _named_arg(_call_span(code, m.end() - 1), "opacity")
        if value is not None and value not in ("0", "1", "0.0", "1.0"):
            raster_hit("PF007", m.start())
    for m in SAVELAYER_WIDGET.finditer(code):
        raster_hit("PF008", m.start())
    for m in re.finditer(r"\bDecorationImage\s*\(", code):
        if _named_arg(_call_span(code, m.end() - 1), "colorFilter") is not None:
            raster_hit("PF009", m.start())
    for m in IMAGE_CTOR.finditer(code):    # Image(...)/Image.asset(...): chỉ báo khi có CẢ color: lẫn colorBlendMode: (color đơn thuần rẻ)
        span = _call_span(code, m.end() - 1)
        if _named_arg(span, "color") is not None and _named_arg(span, "colorBlendMode") is not None:
            raster_hit("PF009", m.start())


# ---------------------------------------------------------------------------- UI009: spacing/radius/size literal
SPACING_TOKEN_CLASS = re.compile(r"\b(?:class|extension|enum)\s+(\w*(?:Spacing|Spacings|Spaces|Gaps?|Dimens|Dimensions|Radius|Radii|"
                                 r"Insets|Paddings|Sizes|Sizing)\w*)\b(?!\s+extends\s+\w*Widget\b)")
STATIC_CONST = re.compile(r"\bstatic\s+(?:const|final)\b")
SPACING_CALL = re.compile(r"(?<![\w$.])(EdgeInsets(?:Directional)?\s*\.\s*(?:all|symmetric|only|fromLTRB|fromSTEB)|SizedBox(?:\s*\.\s*square)?|"
                          r"(?:BorderRadius(?:Directional)?|Radius)\s*\.\s*circular|Gap|SliverGap)\s*\(")
SPACING_NAMED = re.compile(r"(?<![\w$.])(?:spacing|runSpacing|mainAxisSpacing|crossAxisSpacing)\s*:\s*(\d+(?:\.\d+)?)\s*(?=[,)\]}\n])")
SIZE_ARGS = {"width", "height", "dimension"}      # SizedBox: chỉ xét kích thước, không xét child/key
NUM_LIT = re.compile(r"\d+(?:\.\d+)?")


def spacing_token_classes(texts):
    """Tên class token khoảng cách/bo góc trong lib/ (không phải widget; file có `static const/final` hoặc là file token);
    [] = dự án chưa có token → UI009 không áp."""
    found = set()
    for path, text in texts.items():
        if GENERATED.search(path) or not (STATIC_CONST.search(text) or TOKEN_FILE.search(path)):
            continue
        found.update(m.group(1) for m in SPACING_TOKEN_CLASS.finditer(_strip_comments(text)))
    return sorted(found)


def _top_args(span):
    """Các tham số cấp ngoài cùng của lời gọi `span` (bắt đầu bằng '(')."""
    out, depth, start = [], 0, 1
    for i in range(1, len(span)):
        c = span[i]
        if c in "([{":
            depth += 1
        elif c in ")]}":
            if depth == 0:
                out.append(span[start:i])
                break
            depth -= 1
        elif c == "," and depth == 0:
            out.append(span[start:i])
            start = i + 1
    return [a.strip() for a in out if a.strip()]


def _magic_number(val):
    return bool(NUM_LIT.fullmatch(val)) and float(val) not in (0.0, 1.0)


def _spacing_rules(code, hit):
    """UI009: số literal làm khoảng cách/bo góc/kích thước (mỗi lời gọi báo tối đa một lần)."""
    for m in SPACING_CALL.finditer(code):
        if _in_string(code, m.start()):
            continue
        is_box = m.group(1).startswith("SizedBox")
        for arg in _top_args(_call_span(code, m.end() - 1)):
            named = re.match(r"(\w+)\s*:(?!:)(.*)$", arg, re.S)
            name, val = (named.group(1), named.group(2).strip()) if named else (None, arg)
            if is_box and name not in SIZE_ARGS:
                continue
            if _magic_number(val):
                hit("UI009", m.start())
                break
    for m in SPACING_NAMED.finditer(code):
        if _magic_number(m.group(1)) and not _in_string(code, m.start()):
            hit("UI009", m.start())


# ---------------------------------------------------------------------------- UI010: widget trùng widget đã có
WIDGET_CLASS = re.compile(r"^[ \t]*(?:(?:abstract|final|base|sealed)\s+)*class\s+(\w+)(?:<[^>{]*>)?\s+extends\s+"
                          r"(?:StatelessWidget|StatefulWidget|ConsumerWidget|ConsumerStatefulWidget|HookWidget|HookConsumerWidget|"
                          r"StatelessHookWidget|GetView\s*<[^>]*>|GetWidget\s*<[^>]*>)(?!\w)", re.M)
DUP_PREFIX = re.compile(r"^(?:My|Custom|New|Common|Shared|Base|Reusable|Generic)(?=[A-Z])")
DUP_SUFFIX = re.compile(r"(?<=[a-z0-9])(?:V?\d+|New|Custom|Copy|Old|Alt|Temp|Tmp|Widget)$")
MIN_SIG_PARAMS = 3


def _norm_widget(name):
    """Tên chuẩn hoá để so trùng: bỏ `_`, tiền tố My/Custom/New…, hậu tố số/V2/New/Copy/Widget… (còn ≥ 4 ký tự)."""
    n = name.lstrip("_")
    prev = None
    while n != prev:
        prev = n
        n = DUP_SUFFIX.sub("", DUP_PREFIX.sub("", n)) or n
    return (n if len(n) >= 4 else name.lstrip("_")).lower()


def _kind(name):
    """Từ cuối của tên (Button, Card, Tile…) – loại widget."""
    words = re.findall(r"[A-Z][a-z0-9]*", DUP_SUFFIX.sub("", name.lstrip("_")) or name)
    return words[-1] if words else ""


def _widget_decls(code):
    """[(tên, vị_trí, frozenset tham số constructor)] widget khai báo trong `code` (đã bỏ comment)."""
    out = []
    for m in WIDGET_CLASS.finditer(code):
        name = m.group(1)
        brace = code.find("{", m.end())
        body = code[brace:_brace_span(code, brace)[1]] if brace >= 0 else ""
        ctor = re.search(rf"(?<![\w.$])(?:const\s+)?{re.escape(name)}\s*\(", body)
        params = set()
        if ctor:
            params = set(re.findall(r"\b(?:this|super)\s*\.\s*(\w+)", _call_span(body, ctor.end() - 1))) - {"key"}
        out.append((name, m.start(), frozenset(params)))
    return out


def widget_index(texts):
    """Chỉ mục widget PUBLIC của dự án: theo tên, tên chuẩn hoá, (loại, bộ tham số). texts = {đường dẫn: nội dung}."""
    idx = {"name": {}, "norm": {}, "sig": {}}
    for path, text in texts.items():
        if GENERATED.search(path) or IGNORE_FILE.search(text):
            continue
        for name, _pos, params in _widget_decls(_strip_comments(text)):
            if name.startswith("_"):
                continue
            idx["name"].setdefault(name, []).append(path)
            idx["norm"].setdefault(_norm_widget(name), []).append((name, path))
            if len(params) >= MIN_SIG_PARAMS:
                idx["sig"].setdefault((_kind(name), params), []).append((name, path))
    return idx


def similar_widget(name, params, path, idx):
    """(tên, file) của widget đã có mà widget `name` (khai báo ở `path`) gần như trùng; None nếu không có."""
    bare = name.lstrip("_")
    for other in idx["name"].get(bare, []):
        if other != path:
            return bare, other                                  # cùng tên ở file khác (hoặc _X ≈ X)
    for other, opath in idx["norm"].get(_norm_widget(name), []):
        if other == bare:
            continue                                            # chính nó / cùng tên đã xét ở trên
        if bare[-1:].isdigit() and other[-1:].isdigit():
            continue                                            # dãy đánh số Step1/Step2: không phải bản sao
        return other, opath
    if len(params) >= MIN_SIG_PARAMS:
        for other, opath in idx["sig"].get((_kind(name), params), []):
            if other != bare:
                return other, opath                             # cùng loại + cùng bộ tham số constructor
    return None


def _reuse_rules(code, path, idx, hit):
    """UI010: mỗi widget khai báo trong file so với chỉ mục widget của dự án."""
    for name, pos, params in _widget_decls(code):
        dup = similar_widget(name, params, path, idx)
        if dup:
            hit("UI010", pos, f"  ≈ {dup[0]} ({dup[1]})")


def _architecture_rules(path, src, add, pkg, has_domain):
    """AR001–AR004: import sai chiều giữa các lớp domain/data/presentation (chỉ khi file nằm trong thư mục lớp)."""
    layer = layer_of(path)
    if not layer:
        return
    for ln, line in enumerate(src, 1):
        m = IMPORT.match(line)
        if not m:
            continue
        kind, val = import_target(path, m.group(1), pkg)
        if layer == "domain" and ((kind == "flutter" and not val.startswith(("foundation", "services")))
                                  or (kind == "layer" and val in ("data", "presentation"))):
            add("AR001", ln, line)
        elif layer == "presentation" and kind == "package" and val in IO_PACKAGES:
            add("AR002", ln, line)
        elif layer == "presentation" and kind == "layer" and val == "data" and has_domain:
            add("AR003", ln, line)
        elif layer == "data" and kind == "layer" and val == "presentation":
            add("AR004", ln, line)


def _code_rules(path, text, src, add, line_of, pkg, has_domain):
    # bỏ comment // và /* */ nhưng giữ nguyên độ dài/xuống dòng để vị trí → số dòng vẫn đúng (một lần quét: `/*` trong `//` không ăn code)
    code = re.sub(r"//[^\n]*|/\*.*?\*/", lambda m: re.sub(r"[^\n]", " ", m.group(0)), text, flags=re.S)

    def hit(rule, pos):
        ln = line_of(pos)
        add(rule, ln, src[ln - 1])

    _lifecycle_rules(code, hit)
    _performance_rules(code, hit)
    _testability_rules(code, hit)
    _architecture_rules(path, src, add, pkg, has_domain)


def lint_file(path, text, lines_to_check, sev, l10n=True, pkg=None, has_domain=False, spacing_tokens=(), widgets=None,
              widget_path=None):
    """[(rule, line, snippet)] cho các dòng trong lines_to_check (None = mọi dòng).
    spacing_tokens: class token khoảng cách của dự án (rỗng → bỏ UI009); widgets: widget_index() của dự án (None → bỏ UI010);
    widget_path: đường dẫn của file này trong chỉ mục (mặc định `path`)."""
    if IGNORE_FILE.search(text) or GENERATED.search(path):
        return []
    ui_ok = not (TOKEN_FILE.search(path) and not UI_FILE.search(path))   # file theme/token: được phép màu/font literal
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

    def add(rule, ln, snippet, extra=""):
        if rule in UI_RULES and not ui_ok:
            return
        if sev.get(rule, "off") != "off" and ln in want and not ignored(rule, ln):
            out.append((rule, ln, snippet.strip()[:90] + extra))

    for ln, line in enumerate(src, 1):
        if ln not in want:
            continue
        code = re.sub(r"//.*$", "", line)
        for rule, pat in PATTERNS.items():
            if pat.search(code):
                add(rule, ln, line)
        if l10n:
            for m in list(STR_ARG.finditer(code)) + list(STR_NAMED.finditer(code)):
                if _user_text(m.group(2)) and not TR_AFTER.match(code, m.end()):
                    add("UI005", ln, line)
                    break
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

    for m in re.finditer(r"\bIconButton\s*\(", text):
        span = _call_span(text, m.end() - 1)
        if not re.search(r"\btooltip\s*:", span):
            add("UI006", line_of(m.start()), src[line_of(m.start()) - 1])
    for m in re.finditer(r"\bGestureDetector\s*\(", text):
        span = _call_span(text, m.end() - 1)
        if re.search(r"\bonTap\s*:", span):
            add("UI007", line_of(m.start()), src[line_of(m.start()) - 1])
    _code_rules(path, text, src, add, line_of, pkg, has_domain)
    want_spacing = bool(spacing_tokens) and sev.get("UI009", "off") != "off"
    want_reuse = widgets is not None and sev.get("UI010", "off") != "off"
    if ui_ok and (want_spacing or want_reuse):
        code = _strip_comments(text)

        def hit(rule, pos, extra=""):
            ln = line_of(pos)
            add(rule, ln, src[ln - 1], extra)

        if want_spacing:
            hint = f"  → {', '.join(list(spacing_tokens)[:3])}"
            _spacing_rules(code, lambda rule, pos: hit(rule, pos, hint))
        if want_reuse:
            _reuse_rules(code, widget_path or path, widgets, hit)
    return sorted(set(out), key=lambda r: (r[1], r[0]))


def run(root, base=None, all_files=False, sev_spec=None, conv_min=None):
    """Trả về (ok, report, counts). Monorepo: quét lib/ của gốc và từng package (đường dẫn báo có tiền tố package)."""
    root = Path(root)
    sev = severities(sev_spec)
    units = []      # mỗi package một ngữ cảnh riêng: l10n, tên package (AR*), có domain/ hay không, file theme/token (đường dẫn tương đối package)
    for prefix, d in package_units(root):
        files = sorted(str(p.relative_to(d)) for p in (d / "lib").rglob("*.dart"))
        units.append({"prefix": prefix, "dir": d, "l10n": has_l10n(d), "pkg": package_name(d), "files": files,
                      "has_domain": any(layer_of(f) == "domain" for f in files)})
    is_ws = len(units) > 1 or any(u["prefix"] for u in units)
    # Quy ước dự án thắng (AGENTS.md #3): kiểu viết đã dùng ≥ UI_LINT_CONVENTION_MIN chỗ → hạ 1 mức (fail→warn, warn→off).
    # Đếm và hạ theo TỪNG package: quy ước của package này không kéo luật cho package khác (dự án đơn = một package duy nhất).
    texts = {}      # {đường dẫn báo cáo: nội dung}
    for u in units:
        for f in u["files"]:
            texts[u["prefix"] + f] = (u["dir"] / f).read_text(encoding="utf-8", errors="replace")
    # UI009/UI010 cần ngữ cảnh cả dự án (monorepo: design system thường là package riêng)
    tokens = spacing_token_classes(texts) if sev["UI009"] != "off" else []
    widgets = widget_index(texts) if sev["UI010"] != "off" else None

    def lint(u, f, text, lines, level):
        return lint_file(f, text, lines, level, u["l10n"], u["pkg"], u["has_domain"], tokens, widgets, u["prefix"] + f)

    min_conv = conv_min or int(os.environ.get("UI_LINT_CONVENTION_MIN", "50") or 50)
    lowered = []
    for u in units:
        u["sev"] = dict(sev)
        count = {k: 0 for k in RULES}
        for f in u["files"]:
            for rule, _ln, _s in lint(u, f, texts[u["prefix"] + f], None, sev):
                count[rule] += 1
        if not all_files:
            for rule, n in count.items():
                if n >= min_conv and u["sev"][rule] != "off" and not re.search(rf"{rule}\s*=", sev_spec or ""):
                    u["sev"][rule] = "warn" if u["sev"][rule] == "fail" else "off"
                    lowered.append(f"{rule} ({n} chỗ" + (f", {u['prefix'].rstrip('/') or 'gốc'})" if is_ws else ")"))
    findings = []
    n_files = 0
    for u in units:
        targets = {f: None for f in u["files"]} if all_files else added_lines(u["dir"], base)
        n_files += len(targets)
        for f, lines in sorted(targets.items()):
            if not (u["dir"] / f).exists():
                continue
            shown = u["prefix"] + f
            text = texts.get(shown)
            if text is None:
                text = (u["dir"] / f).read_text(encoding="utf-8", errors="replace")
            for rule, ln, snip in lint(u, f, text, lines, u["sev"]):
                findings.append((u["sev"][rule], rule, shown, ln, snip))
    findings.sort(key=lambda x: (x[2], x[3]))
    fails = [x for x in findings if x[0] == "fail"]
    warns = [x for x in findings if x[0] == "warn"]
    notes = []      # báo không chặn cấp dự án
    members = workspace_members(root)
    if not members or (root / "analysis_options.yaml").is_file() or any(
            not (root / m / "analysis_options.yaml").is_file() for m in members):     # gốc không áp cho ai (mọi package có file riêng) → khỏi kiểm
        missing = lint_rules_audit(root)
        if missing:
            notes.append(f"analysis_options.yaml thiếu luật analyzer: {', '.join(missing)} – thêm vào linter.rules "
                         "(skill flutter-architecture, references/classic-bugs.md)")
    by_pkg = lint_rules_audit_packages(root) if members else {}
    if by_pkg:
        listing = "; ".join(f"{pkg} ({', '.join(m)})" for pkg, m in sorted(by_pkg.items()))
        notes.append(f"analysis_options.yaml riêng của package thiếu luật analyzer: {listing} – thêm vào linter.rules của package đó, "
                     "hoặc `include: ../../analysis_options.yaml` để dùng luật của gốc")
    if sev["PF010"] != "off":
        pf010 = theme_transition_audit(texts)
        if pf010:
            notes.append(pf010)
    audit = "\n".join(notes)
    if not findings:
        scope = ("toàn bộ lib/" if all_files else f"{n_files} file đổi") + (f", {len(units)} package" if is_ws else "")
        note = f" Hạ mức theo quy ước dự án: {', '.join(lowered)}." if lowered else ""
        return True, f"UI lint: OK ({scope}).{note}" + (f"\n{audit}" if audit else ""), {"fail": 0, "warn": 0}
    lines = [f"UI lint: {len(fails)} FAIL, {len(warns)} WARN" + ("" if all_files else " (chỉ dòng mới thêm)") + ":"]
    for level, rule, f, ln, snip in fails[:60] + warns[:40]:
        lines.append(f"  {level.upper():<4} {rule} {f}:{ln}  {snip}")
        lines.append(f"         → {RULES[rule][1]}")
    if lowered:
        lines.append(f"Hạ mức vì dự án đã dùng nhiều (quy ước): {', '.join(lowered)} – ép lại: UI_LINT_RULES=UI00x=fail")
    lines.append("Sai vì có lý do (vd màu thương hiệu của đối tác): `// ui-lint: ignore UI00x <lý do>`. "
                 "Đổi mức: UI_LINT_RULES=UI003=fail,PF003=off · tắt: UI_LINT=off")
    if audit:
        lines.append(audit)
    return not fails, "\n".join(lines), {"fail": len(fails), "warn": len(warns)}


def main(argv=None):
    ap = argparse.ArgumentParser(prog="ui-lint")
    ap.add_argument("--root", default=os.getcwd())
    ap.add_argument("--base", help="so với ref này (mặc định merge-base với origin/develop)")
    ap.add_argument("--all", action="store_true", help="quét toàn bộ lib/ (monorepo: của mọi package; dùng cho /ui-audit, không dùng trong gate)")
    ap.add_argument("--rules", default=os.environ.get("UI_LINT_RULES", ""))
    a = ap.parse_args(argv)
    base = a.base
    if not a.all and not base:
        for ref in ("origin/develop", "develop", "origin/main", "main"):
            r = git(a.root, "merge-base", "HEAD", ref)
            if r.returncode == 0:
                base = r.stdout.strip()
                break
        else:
            base = "HEAD"
    ok, report, _ = run(a.root, base, a.all, a.rules)
    print(report)
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main())
