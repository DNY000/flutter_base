#!/usr/bin/env python3
"""
Kiểm tra file dịch của dự án Flutter (JSON của easy_localization/flutter_translate, hoặc ARB của gen-l10n):
  - key có ở ngôn ngữ gốc nhưng thiếu ở ngôn ngữ khác (và ngược lại)
  - giá trị rỗng
  - placeholder lệch giữa các ngôn ngữ ({name}, {})
  - key dùng trong lib/**.dart nhưng không có trong file gốc

  python3 check_l10n_keys.py [--dir assets/langs] [--base en] [--lib lib] [--no-code]
Thoát 1 nếu có lỗi (thiếu key, placeholder lệch, key trong code không tồn tại); cảnh báo không làm fail.
Chỉ dùng thư viện chuẩn Python.
"""

import argparse
import json
import re
import sys
from collections import Counter
from pathlib import Path

CANDIDATE_DIRS = ["assets/langs", "assets/translations", "assets/i18n", "assets/l10n", "lib/l10n", "l10n"]
PLACEHOLDER_RE = re.compile(r"\{[A-Za-z0-9_]*\}")
KEY_CHARS = r"[A-Za-z][A-Za-z0-9_.\-]*"
JSON_CODE_PATTERNS = [
    re.compile(rf"""['"]({KEY_CHARS})['"]\s*\.\s*(?:tr|plural|trParams|trPlural)\b"""),   # 'key'.tr() / .tr / .plural()
    re.compile(rf"""\b(?:tr|plural|translate|translatePlural)\(\s*['"]({KEY_CHARS})['"]"""),  # tr('key') / translate('key')
]
ARB_CODE_PATTERN = re.compile(r"(?:AppLocalizations\.of\([^)]*\)!?|\b(?:context\.)?l10n)\s*\.\s*([a-z][A-Za-z0-9_]*)")


def flatten(data, prefix=""):
    out = {}
    for k, v in data.items():
        key = f"{prefix}.{k}" if prefix else k
        if isinstance(v, dict):
            out.update(flatten(v, key))
        else:
            out[key] = "" if v is None else str(v)
    return out


def locale_of(path):
    stem = path.stem
    if path.suffix == ".arb" and "_" in stem:
        stem = stem.split("_", 1)[1]           # app_en.arb → en, intl_sv_SE.arb → sv_SE
    return stem


def load(path):
    data = json.loads(path.read_text(encoding="utf-8"))
    if path.suffix == ".arb":
        return {k: str(v) for k, v in data.items() if not k.startswith("@")}
    return flatten(data)


def find_dir(root):
    for rel in CANDIDATE_DIRS:
        d = root / rel
        if d.is_dir() and (any(d.glob("*.json")) or any(d.glob("*.arb"))):
            return d
    return None


def placeholders(value, arb):
    found = PLACEHOLDER_RE.findall(value)
    return frozenset(found) if arb else Counter(found)   # ARB: ICU plural lặp placeholder ở nhiều nhánh


def code_keys(lib, arb):
    patterns = [ARB_CODE_PATTERN] if arb else JSON_CODE_PATTERNS
    used = {}
    for f in sorted(lib.rglob("*.dart")):
        if f.name.endswith((".g.dart", ".freezed.dart")) or "l10n" in f.parts and f.name.startswith("app_localizations"):
            continue
        for n, line in enumerate(f.read_text(encoding="utf-8", errors="ignore").splitlines(), 1):
            for pat in patterns:
                for m in pat.finditer(line):
                    used.setdefault(m.group(1), f"{f.relative_to(lib.parent).as_posix()}:{n}")
    return used


def main(argv=None):
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    p.add_argument("--dir", help="thư mục chứa file dịch (mặc định: tự tìm)")
    p.add_argument("--base", help="ngôn ngữ gốc (mặc định: en nếu có, không thì file đầu tiên)")
    p.add_argument("--lib", default="lib")
    p.add_argument("--no-code", action="store_true", help="bỏ qua quét key dùng trong code")
    p.add_argument("--json", action="store_true", help="in JSON {errors:[{id,msg}], warnings:[...]} – id ổn định để so sánh 2 phiên bản")
    a = p.parse_args(argv)

    root = Path.cwd()
    d = Path(a.dir) if a.dir else find_dir(root)
    if not d or not d.is_dir():
        print(f"Không tìm thấy thư mục file dịch (đã thử: {', '.join(CANDIDATE_DIRS)}). Dùng --dir.")
        return 1
    files = sorted(list(d.glob("*.arb")) or list(d.glob("*.json")))
    arb = bool(files) and files[0].suffix == ".arb"
    try:
        langs = {locale_of(f): load(f) for f in files}
    except (ValueError, OSError) as e:
        print(f"Lỗi đọc file dịch: {e}")
        return 1
    if not langs:
        print(f"{d}: không có file .json/.arb.")
        return 1
    base = a.base or ("en" if "en" in langs else next(iter(langs)))
    if base not in langs:
        print(f"Không có ngôn ngữ gốc '{base}' trong {d} (có: {', '.join(langs)}).")
        return 1

    errors, warnings, ids = [], [], []      # ids: định danh từng lỗi (kind:lang:key) để so sánh trước/sau
    ref = langs[base]
    for lang, data in langs.items():
        if lang == base:
            continue
        missing = sorted(set(ref) - set(data))
        extra = sorted(set(data) - set(ref))
        ids += [f"missing:{lang}:{k}" for k in missing]
        if missing:
            errors.append(f"[{lang}] thiếu {len(missing)} key so với {base}: " + ", ".join(missing[:30])
                          + (" …" if len(missing) > 30 else ""))
        if extra:
            warnings.append(f"[{lang}] thừa {len(extra)} key không có ở {base}: " + ", ".join(extra[:30]))
        for k in sorted(set(ref) & set(data)):
            if placeholders(ref[k], arb) != placeholders(data[k], arb):
                ids.append(f"placeholder:{lang}:{k}")
                errors.append(f"[{lang}] placeholder lệch ở '{k}': {base}={ref[k]!r} / {lang}={data[k]!r}")
    for lang, data in langs.items():
        empty = sorted(k for k, v in data.items() if not v.strip())
        if empty:
            warnings.append(f"[{lang}] {len(empty)} giá trị rỗng: " + ", ".join(empty[:30]))

    lib = root / a.lib
    if not a.no_code and lib.is_dir():
        for key, where in sorted(code_keys(lib, arb).items()):
            known = key in ref or any(k.startswith(key + ".") for k in ref)   # plural/gender lồng: key.one, key.other
            if not known:
                ids.append(f"code::{key}")
                errors.append(f"key '{key}' dùng ở {where} nhưng không có trong {base}")

    if a.json:
        print(json.dumps({"dir": str(d), "base": base, "errors": ids, "messages": errors, "warnings": warnings},
                         ensure_ascii=False))
        return 1 if errors else 0
    print(f"File dịch: {d} · gốc: {base} · ngôn ngữ: {', '.join(langs)} · {len(ref)} key")
    for w in warnings:
        print("CẢNH BÁO " + w)
    for e in errors:
        print("LỖI     " + e)
    if not errors:
        print("OK – không thiếu key, placeholder khớp" + ("" if a.no_code else ", key trong code đều tồn tại") + ".")
    return 1 if errors else 0


if __name__ == "__main__":
    sys.exit(main())
