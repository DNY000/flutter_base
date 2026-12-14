#!/usr/bin/env python3
"""
pubdev_check: tra nhanh "sức khoẻ" của package trên pub.dev trước khi đề xuất dùng – API công khai, chỉ thư viện chuẩn, chạy độc lập.

  python3 pubdev_check.py <package> [<package>…] [--max-age-months 12] [--min-points 130] [--flutter 3.32.8] [--json] [--strict]

In mỗi package: phiên bản, ngày publish (tuổi), publisher, likes, pub points, nền tảng, license, ràng buộc SDK, và CỜ cảnh báo:
  DISCONTINUED / REPLACED_BY  – đã ngừng / có bản thay thế        STALE  – publish quá --max-age-months
  UNVERIFIED_PUBLISHER        – không có publisher verified       LOW_POINTS – pub points < --min-points
  NOT_DART3 / NOT_NULL_SAFE   – không tương thích Dart 3 / null safety
  NO_ANDROID / NO_IOS         – thiếu nền tảng di động            LICENSE_UNKNOWN – license không rõ (xem README/LICENSE)
  FLUTTER_TOO_OLD             – package đòi Flutter cao hơn bản của dự án (--flutter, mặc định đọc `.fvmrc` ở thư mục hiện tại)
  NO_SCORE                    – chưa có dữ liệu điểm/nền tảng (package mới)
Mã thoát: 0 = chạy xong (kể cả có cờ); 1 = có tên package không hợp lệ/không tồn tại, hoặc (`--strict`) có cờ nặng (DISCONTINUED, STALE, NOT_DART3,
NO_ANDROID, NO_IOS, FLUTTER_TOO_OLD); 2 = lỗi mạng/HTTP tạm thời (429, 5xx) hoặc tham số sai (vd. --flutter không phải số phiên bản).
NO_SCORE = pub.dev chưa có điểm/nền tảng của package (mới đăng) nên các cờ dựa trên điểm không kiểm được.
Chứng chỉ TLS luôn được kiểm tra: SSL_CA_BUNDLE=/đường/dẫn/ca.pem, certifi, CA mặc định, rồi /etc/ssl/cert.pem (macOS).
"""

import argparse
import json
import os
import re
import ssl
import sys
import urllib.error
import urllib.request
from datetime import datetime, timezone

API = "https://pub.dev/api/packages/"
NAME_RE = re.compile(r"^[a-z][a-z0-9_]*$")      # tên package pub.dev hợp lệ – không ghép URL từ chuỗi tuỳ ý
HEAVY = {"DISCONTINUED", "STALE", "NOT_DART3", "NO_ANDROID", "NO_IOS", "FLUTTER_TOO_OLD"}


def ssl_context():
    bundle = os.environ.get("SSL_CA_BUNDLE")
    if bundle:
        return ssl.create_default_context(cafile=os.path.expanduser(bundle))
    try:
        import certifi  # type: ignore
        return ssl.create_default_context(cafile=certifi.where())
    except ImportError:
        pass
    ctx = ssl.create_default_context()
    if not ctx.get_ca_certs() and os.path.exists("/etc/ssl/cert.pem"):
        ctx = ssl.create_default_context(cafile="/etc/ssl/cert.pem")
    return ctx


def fetch_json(url):
    req = urllib.request.Request(url, headers={"User-Agent": "dev-tools-pubdev-check", "Accept": "application/json"})
    with urllib.request.urlopen(req, timeout=20, context=ssl_context()) as r:   # noqa: S310 – URL cố định pub.dev
        return json.load(r)


def parse_version(text):
    m = re.search(r"(\d+)\.(\d+)(?:\.(\d+))?", text or "")
    return tuple(int(x or 0) for x in m.groups()) if m else None


def lower_bound(constraint):
    """Cận dưới của ràng buộc kiểu '>=3.38.1 <4.0.0' hoặc '^3.7.0'; None nếu không đọc được."""
    if not constraint:
        return None
    m = re.search(r">=\s*(\d+\.\d+(?:\.\d+)?)", constraint) or re.search(r"\^\s*(\d+\.\d+(?:\.\d+)?)", constraint)
    return parse_version(m.group(1)) if m else None


def project_flutter_version(cwd="."):
    try:
        with open(os.path.join(cwd, ".fvmrc"), encoding="utf-8") as f:
            return json.load(f).get("flutter")
    except (OSError, ValueError):
        return None


def months_between(then, now):
    return (now.year - then.year) * 12 + (now.month - then.month) - (1 if now.day < then.day else 0)


def analyze(name, api, score, now, max_age_months=12, min_points=130, flutter_version=None):
    """Trả dict gọn + danh sách cờ. api = /api/packages/<n>, score = /score (có thể None)."""
    latest = api.get("latest") or {}
    env = (latest.get("pubspec") or {}).get("environment") or {}
    tags = (score or {}).get("tags") or []
    published = latest.get("published")
    age = None
    if published:
        age = months_between(datetime.strptime(published[:19], "%Y-%m-%dT%H:%M:%S").replace(tzinfo=timezone.utc), now)
    publisher = next((t.split(":", 1)[1] for t in tags if t.startswith("publisher:")), None)
    platforms = sorted(t.split(":", 1)[1] for t in tags if t.startswith("platform:"))
    # package có thể ghi nhiều license (vd. apache-2.0 + bsd-3-clause); fsf-libre/osi-approved là nhãn phân loại, không phải license
    licenses = [x for x in (t.split(":", 1)[1] for t in tags if t.startswith("license:")) if x not in ("fsf-libre", "osi-approved")]
    license_ = ", ".join(licenses) or None
    flags = []
    if api.get("isDiscontinued") or "is:discontinued" in tags:
        flags.append("DISCONTINUED")
    if api.get("replacedBy"):
        flags.append("REPLACED_BY " + str(api["replacedBy"]))
    if age is not None and age > max_age_months:
        flags.append("STALE")
    if not publisher:
        flags.append("UNVERIFIED_PUBLISHER")
    if score and score.get("grantedPoints") is not None and score["grantedPoints"] < min_points:
        flags.append("LOW_POINTS")
    if score and "is:dart3-compatible" not in tags:
        flags.append("NOT_DART3")
    if score and "is:null-safe" not in tags:
        flags.append("NOT_NULL_SAFE")
    if score and "platform:android" not in tags:
        flags.append("NO_ANDROID")
    if score and "platform:ios" not in tags:
        flags.append("NO_IOS")
    if not licenses or all(x in ("unknown", "unrecognized") for x in licenses):
        flags.append("LICENSE_UNKNOWN")
    if score is None:
        flags.append("NO_SCORE")
    need, have = lower_bound(env.get("flutter")), parse_version(flutter_version)
    if need and have and need > have:
        flags.append(f"FLUTTER_TOO_OLD (cần >= {'.'.join(map(str, need))}, dự án {flutter_version})")
    return {"package": name, "version": latest.get("version"), "published": (published or "")[:10], "age_months": age,
            "publisher": publisher, "likes": (score or {}).get("likeCount"),
            "points": f"{(score or {}).get('grantedPoints')}/{(score or {}).get('maxPoints')}" if score else None,
            "platforms": platforms, "license": license_, "dart": env.get("sdk"), "flutter": env.get("flutter"), "flags": flags}


def render(r):
    age = f"{r['age_months']} tháng trước" if r["age_months"] is not None else "?"
    lines = [f"{r['package']} {r['version']} · publish {r['published']} ({age}) · publisher {r['publisher'] or 'KHÔNG verified'} · "
             f"{r['likes']} likes · {r['points']} pts · license {r['license'] or '?'}",
             f"    nền tảng: {', '.join(p for p in r['platforms'] if p in ('android', 'ios', 'web', 'windows', 'macos', 'linux')) or '?'}"
             f" · dart {r['dart'] or '?'} · flutter {r['flutter'] or '(không ràng buộc)'}"]
    lines.append("    cờ: " + (", ".join(r["flags"]) if r["flags"] else "không") + f"   https://pub.dev/packages/{r['package']}")
    return "\n".join(lines)


def main(argv=None, now=None):
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("packages", nargs="+")
    ap.add_argument("--max-age-months", type=int, default=12)
    ap.add_argument("--min-points", type=int, default=130)
    ap.add_argument("--flutter", help="phiên bản Flutter của dự án (mặc định đọc .fvmrc)")
    ap.add_argument("--json", action="store_true")
    ap.add_argument("--strict", action="store_true")
    a = ap.parse_args(argv)
    if a.flutter and not parse_version(a.flutter):
        ap.error(f"--flutter '{a.flutter}' không phải số phiên bản (vd. 3.32.8)")
    now = now or datetime.now(timezone.utc)
    flutter = a.flutter or project_flutter_version()
    results, failed = [], False
    for name in a.packages:
        if not NAME_RE.match(name):
            print(f"{name}: không phải tên package hợp lệ (chỉ a-z, 0-9, _; bắt đầu bằng chữ)", file=sys.stderr)
            failed = True
            continue
        try:
            api = fetch_json(API + name)
            try:
                score = fetch_json(API + name + "/score")
            except urllib.error.HTTPError as e:
                if e.code != 404:
                    raise                       # 429/5xx: lỗi tạm thời, không coi là "chưa có điểm"
                score = None
            results.append(analyze(name, api, score, now, a.max_age_months, a.min_points, flutter))
        except urllib.error.HTTPError as e:
            if e.code != 404:
                print(f"{name}: pub.dev trả lỗi tạm thời (HTTP {e.code}) – thử lại sau", file=sys.stderr)
                return 2
            print(f"{name}: không có trên pub.dev (HTTP {e.code})", file=sys.stderr)
            failed = True
        except (urllib.error.URLError, OSError, ValueError) as e:
            print(f"{name}: lỗi mạng/đọc dữ liệu: {e}", file=sys.stderr)
            return 2
    if a.json:
        print(json.dumps(results, ensure_ascii=False, indent=2))
    else:
        if flutter:
            print(f"(Flutter của dự án: {flutter})")
        print("\n".join(render(r) for r in results))
    heavy = any(f.split(" ")[0] in HEAVY for r in results for f in r["flags"])
    return 1 if (failed or (a.strict and heavy)) else 0


if __name__ == "__main__":
    sys.exit(main())
