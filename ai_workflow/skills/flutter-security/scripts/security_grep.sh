#!/usr/bin/env bash
# security_grep.sh - soát nhanh mẫu nguy hiểm trong lib/, android/, ios/, pubspec.yaml của dự án Flutter.
# CHỈ ĐỌC (không sửa file dự án). Chạy được trên macOS (bash 3.2, BSD grep) và Linux.
# Dùng:  bash security_grep.sh [--strict] [--no-color] [<thư mục dự án>]   (mặc định: thư mục hiện tại)
# Thoát: 0 = không có CRITICAL/HIGH · 1 = có CRITICAL/HIGH (--strict: kể cả MEDIUM) · 2 = sai cách dùng.
# Đây là bộ lọc regex nhanh: KHÔNG thay thế review bằng mắt, MobSF hay pentest. Không thấy gì ≠ an toàn.
# Bỏ qua một dòng đã được người duyệt: thêm comment `security-ignore: <lý do>` cùng dòng.
set -u

STRICT=0; COLOR=0; ROOT="."
[ -t 1 ] && COLOR=1
for a in "$@"; do
  case "$a" in
    --strict) STRICT=1 ;;
    --no-color) COLOR=0 ;;
    -h|--help) sed -n '2,8p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    -*) echo "Tuỳ chọn không hợp lệ: $a" >&2; exit 2 ;;
    *) ROOT="$a" ;;
  esac
done
[ -d "$ROOT" ] || { echo "Không thấy thư mục: $ROOT" >&2; exit 2; }
cd "$ROOT" || exit 2
if [ ! -f pubspec.yaml ] && [ ! -d lib ] && [ ! -d android ] && [ ! -d ios ]; then
  echo "Không giống dự án Flutter (không có pubspec.yaml/lib/android/ios) tại: $ROOT" >&2; exit 2
fi

TMP=$(mktemp -d "${TMPDIR:-/tmp}/secgrep.XXXXXX") || exit 2
trap 'rm -rf "$TMP"' EXIT
RES="$TMP/results"; : > "$RES"

# ---- danh sách file (NUL-separated) ----
find_list() { # $1=out  $2..=find args
  out="$1"; shift
  find "$@" -type f \
    ! -path '*/.dart_tool/*' ! -path '*/build/*' ! -path '*/.git/*' ! -path '*/Pods/*' ! -path '*/.gradle/*' \
    ! -path '*/.symlinks/*' ! -path '*/ephemeral/*' ! -path '*/.fvm/*' ! -path '*/node_modules/*' \
    -print0 2>/dev/null > "$out"
}
: > "$TMP/dart0"; : > "$TMP/android0"; : > "$TMP/ios0"
[ -d lib ] && find_list "$TMP/dart0" lib -name '*.dart' ! -name '*.g.dart' ! -name '*.freezed.dart' ! -name '*.gr.dart' ! -name '*.config.dart' ! -name '*.mocks.dart'
[ -d android ] && find_list "$TMP/android0" android \( -name '*.xml' -o -name '*.gradle' -o -name '*.kts' -o -name '*.properties' -o -name '*.kt' -o -name '*.java' \) ! -name 'local.properties' ! -name 'key.properties'
[ -d ios ] && find_list "$TMP/ios0" ios \( -name '*.plist' -o -name '*.xcconfig' -o -name '*.swift' -o -name '*.entitlements' \) ! -name 'Generated.xcconfig'

# ---- phát hiện ----
# emit SEV ID MASVS "thông điệp" [mask]  — đọc dòng grep (file:line:nội dung) từ stdin; bỏ comment và dòng security-ignore
emit() {
  sev="$1"; id="$2"; masvs="$3"; msg="$4"; mask="${5:-}"
  case "$sev" in CRITICAL) n=0;; HIGH) n=1;; MEDIUM) n=2;; *) n=3;; esac
  while IFS= read -r line; do
    loc=${line%%:*}; rest=${line#*:}; ln=${rest%%:*}; content=${rest#*:}
    case "$ln" in ''|*[!0-9]*) continue ;; esac
    case "$content" in *security-ignore*) continue ;; esac
    trimmed=$(printf '%s' "$content" | sed -E 's/^[[:space:]]+//')
    case "$trimmed" in //*|'*'*|'/*'*|'#'*|'<!--'*) continue ;; esac
    [ -n "$mask" ] && trimmed=$(printf '%s' "$trimmed" | sed -E "s/(['\"][^'\"]{0,4})[^'\"]*(['\"])/\1***\2/g")
    printf '%s|%s|%s|%s:%s|%s|%s\n' "$n" "$sev" "$id" "$loc" "$ln" "$msg [$masvs]" "$(printf '%s' "$trimmed" | cut -c1-110)" >> "$RES"
  done
}
# note SEV ID MASVS "thông điệp" "vị trí"  — phát hiện cấp file/dự án (không có dòng)
note() {
  case "$1" in CRITICAL) n=0;; HIGH) n=1;; MEDIUM) n=2;; *) n=3;; esac
  printf '%s|%s|%s|%s|%s|\n' "$n" "$1" "$2" "$5" "$4 [$3]" >> "$RES"
}
# g LISTFILE REGEX [-i]  — grep -E trên danh sách file (đã bỏ qua nếu danh sách rỗng)
g() {
  [ -s "$1" ] || return 0
  flags="-HnE"; [ "${3:-}" = "-i" ] && flags="-HnEi"
  xargs -0 grep $flags -e "$2" < "$1" 2>/dev/null
}
# file_has FILE REGEX
file_has() { grep -qE -e "$2" "$1" 2>/dev/null; }

D="$TMP/dart0"; A="$TMP/android0"; I="$TMP/ios0"

# === 1. Secret trong code (STORAGE-1 / CRYPTO-2) ===
KEYNAME='(api[_-]?key|apikey|secret|passwd|private[_-]?key|client[_-]?secret|access[_-]?token|auth[_-]?token|bearer)[A-Za-z0-9_]*'
g "$D" "${KEYNAME}[[:space:]]*[:=][[:space:]]*['\"][A-Za-z+/_=.-]*[0-9][A-Za-z0-9+/_=.-]{15,}['\"]" -i | emit CRITICAL SEC-01 MASVS-STORAGE-1 "Nghi hardcode secret/token trong mã Dart (coi như công khai)" mask
g "$D" "(password|passwd|pwd)[A-Za-z0-9_]*[[:space:]]*[:=][[:space:]]*['\"][^'\"\$[:space:]]*[0-9][^'\"\$[:space:]]{7,}['\"]" -i | emit CRITICAL SEC-02 MASVS-STORAGE-1 "Nghi hardcode mật khẩu" mask
g "$D" "fromEnvironment\([^)]*(KEY|SECRET|TOKEN|PASSWORD)[^)]*defaultValue:[[:space:]]*['\"][^'\"]{8,}['\"]" -i | emit HIGH SEC-03 MASVS-STORAGE-1 "defaultValue của --dart-define chứa giá trị giống secret (vẫn nằm trong binary)" mask
KNOWN='-----BEGIN [A-Z ]*PRIVATE KEY-----|AKIA[0-9A-Z]{16}|sk_live_[0-9A-Za-z]{16,}|xox[baprs]-[0-9A-Za-z-]{10,}|ghp_[0-9A-Za-z]{30,}|eyJ[A-Za-z0-9_-]{10,}\.eyJ[A-Za-z0-9_-]{10,}'
g "$D" "$KNOWN" | emit CRITICAL SEC-04 MASVS-STORAGE-1 "Chuỗi đúng định dạng credential (private key/AWS/Stripe live/Slack/GitHub/JWT)" mask
g "$A" "$KNOWN" | emit CRITICAL SEC-04 MASVS-STORAGE-1 "Chuỗi đúng định dạng credential trong android/" mask
g "$I" "$KNOWN" | emit CRITICAL SEC-04 MASVS-STORAGE-1 "Chuỗi đúng định dạng credential trong ios/" mask
g "$A" "AIza[0-9A-Za-z_-]{35}" | emit LOW SEC-05 MASVS-STORAGE-1 "Google API key (public theo thiết kế) - xác nhận đã restrict theo package/bundle + API" mask
g "$A" "(secret|password|passwd|token|api[_-]?key)[A-Za-z0-9_.]*[[:space:]]*=[[:space:]]*[A-Za-z0-9+/_=.-]*[0-9][A-Za-z0-9+/_=.-]{12,}[[:space:]]*$" -i | grep -E '\.(properties|gradle|kts):' | grep -vE '(getenv|\$\{|keystoreProperties|rootProject|project\.)' | emit HIGH SEC-06 MASVS-STORAGE-1 "Nghi secret ghi thẳng trong cấu hình Android (gradle/properties)" mask
g "$A" "(storePassword|keyPassword)[[:space:]]*[=:]?[[:space:]]*[\"'][^\"']+[\"']" | emit CRITICAL SEC-07 MASVS-CRYPTO-2 "Mật khẩu keystore ghi thẳng trong gradle (phải đọc từ key.properties/biến môi trường)" mask
if [ -f pubspec.yaml ]; then
  grep -nE '^[[:space:]]*-[[:space:]]*(assets/)?[A-Za-z0-9_./-]*(\.env|\.pem|\.p12|\.pfx|\.jks|secret[A-Za-z0-9_.-]*|credentials[A-Za-z0-9_.-]*)[[:space:]]*$' pubspec.yaml 2>/dev/null \
    | sed 's/^/pubspec.yaml:/' | emit HIGH SEC-08 MASVS-STORAGE-1 "Asset kiểu .env/khoá/secret được đóng gói vào app (ai cũng giải nén được)"
fi
# file nhạy cảm bị commit
SENS='*.jks *.keystore *.p12 *.pfx key.properties .env .env.local .env.production .env.prod'
if [ -d .git ] && command -v git >/dev/null 2>&1; then
  for p in $SENS; do
    git ls-files -- "$p" "**/$p" 2>/dev/null | while IFS= read -r f; do note CRITICAL SEC-09 MASVS-STORAGE-1 "File nhạy cảm đang được git theo dõi (kể cả lịch sử cần xoay khoá)" "$f"; done
  done
else
  for p in $SENS; do
    find . -maxdepth 4 -name "$p" ! -path '*/build/*' ! -path '*/.dart_tool/*' ! -path '*/Pods/*' 2>/dev/null | while IFS= read -r f; do
      note MEDIUM SEC-09 MASVS-STORAGE-1 "File nhạy cảm tồn tại; không có git để biết đã commit chưa - kiểm .gitignore" "$f"; done
  done
fi

# === 2. Network / TLS (NETWORK-1) ===
g "$D" "badCertificateCallback|onBadCertificate" | while IFS= read -r l; do
  f=${l%%:*}
  if file_has "$f" 'validateCertificate|sha256|fingerprint|pinned|SecurityContext\(' && ! printf '%s' "$l" | grep -qE '=>[[:space:]]*true|return[[:space:]]+true'; then continue; fi
  if printf '%s' "$l" | grep -qE '=>[[:space:]]*true|return[[:space:]]+true'; then
    if file_has "$f" 'validateCertificate'; then :  # mẫu pinning của dio: callback true + validateCertificate ở cùng file
    else printf '%s\n' "$l" | emit CRITICAL NET-01 MASVS-NETWORK-1 "Tắt kiểm tra chứng chỉ TLS (badCertificateCallback luôn true)"; fi
  else printf '%s\n' "$l" | emit HIGH NET-02 MASVS-NETWORK-1 "badCertificateCallback tự xử lý chứng chỉ - xác nhận chỉ dùng cho pinning"; fi
done
g "$D" "HttpOverrides\.global[[:space:]]*=" | emit HIGH NET-03 MASVS-NETWORK-1 "HttpOverrides.global đổi HttpClient toàn app - xác nhận không tắt verify TLS"
g "$D" "['\"]http://[^'\"]+" | grep -vE "http://(localhost|127\.0\.0\.1|10\.0\.2\.2|0\.0\.0\.0|www\.w3\.org|schemas\.|[^'\"/]*example\.)" | emit MEDIUM NET-04 MASVS-NETWORK-1 "URL http:// (cleartext) trong mã Dart"
g "$D" "['\"]https?://[^'\"]*[?&](token|access_token|api_?key|password|secret)=" -i | emit HIGH NET-05 MASVS-STORAGE-2 "Token/secret nằm trong query string của URL (lọt log, history, proxy)"
g "$D" "LogInterceptor\(|PrettyDioLogger\(" | while IFS= read -r l; do
  f=${l%%:*}; file_has "$f" 'kDebugMode|kReleaseMode|assert\(' || printf '%s\n' "$l" | emit MEDIUM LOG-02 MASVS-STORAGE-2 "Logger HTTP không gắn kDebugMode - header Authorization/body có thể ra log release"
done

# === 3. Log dữ liệu nhạy cảm (STORAGE-2) ===
g "$D" "(print|debugPrint|log|developer\.log|logger\.[a-z]+|_logger\.[a-z]+|Logger\.[a-z]+)\(.*(\\\$\{?[A-Za-z_.]*(token|password|otp|secret|authorization|cvv)|\+[[:space:]]*[A-Za-z_.]*(token|password|otp|secret)|\.(accessToken|refreshToken|idToken|password)\b)" -i | emit HIGH LOG-01 MASVS-STORAGE-2 "Log chứa giá trị token/mật khẩu/OTP (nội suy biến) - nếu log ở release là lộ dữ liệu"

# === 4. Lưu trữ không an toàn (STORAGE-1) ===
g "$D" "(setString|setStringList)\(.*(token|password|passwd|secret|otp|pin_?code)" -i | grep -v 'SecureStorage' | emit HIGH STO-01 MASVS-STORAGE-1 "Token/mật khẩu ghi vào SharedPreferences (không mã hoá) - dùng secure storage"
g "$D" "[Bb]ox[A-Za-z_]*\??\.put\(.*(token|password|passwd|secret)" -i | emit HIGH STO-02 MASVS-STORAGE-1 "Token/mật khẩu ghi vào Hive box thường"
g "$D" "(writeAsString|writeAsBytes)\(" | emit LOW STO-03 MASVS-STORAGE-1 "Ghi file - xác nhận không chứa dữ liệu nhạy cảm, không ở bộ nhớ chung"

# === 5. Crypto (CRYPTO-1/2) ===
g "$D" "AESMode\.ecb|AES/ECB|\becb\b" -i | emit HIGH CRY-01 MASVS-CRYPTO-1 "Chế độ ECB không an toàn - dùng GCM"
g "$D" "(Key|IV)\.fromUtf8\(['\"]|Key\.fromBase64\(['\"]|IV\.fromLength\(" | emit HIGH CRY-02 MASVS-CRYPTO-2 "Khoá/IV cố định hoặc IV không ngẫu nhiên trong mã (IV.fromLength là zero-IV)" mask
g "$D" "(md5|sha1)\.convert|Md5\(|Sha1\(" -i | emit MEDIUM CRY-03 MASVS-CRYPTO-1 "MD5/SHA-1 - không dùng cho mật khẩu/chữ ký/token (ổn với checksum không bảo mật)"
g "$D" "Random\(\).*(token|otp|password|nonce|salt|key|pin)|(token|otp|password|nonce|salt|key|pin).*Random\(\)" -i | emit MEDIUM CRY-04 MASVS-CRYPTO-1 "Random() không an toàn cho mục đích bảo mật - dùng Random.secure()"

# === 6. WebView (PLATFORM-2) ===
g "$D" "JavaScriptMode\.unrestricted" | while IFS= read -r l; do
  f=${l%%:*}
  if file_has "$f" 'onNavigationRequest|NavigationDelegate|shouldOverrideUrlLoading'; then printf '%s\n' "$l" | emit LOW WEB-01 MASVS-PLATFORM-2 "JavaScript bật - xác nhận cần thiết và URL whitelist"
  else printf '%s\n' "$l" | emit HIGH WEB-02 MASVS-PLATFORM-2 "WebView bật JavaScript nhưng file không có NavigationDelegate/whitelist URL"; fi
done
g "$D" "allowUniversalAccessFromFileURLs|allowFileAccessFromFileURLs|allowFileAccess:[[:space:]]*true" | emit HIGH WEB-03 MASVS-PLATFORM-2 "WebView cho phép truy cập file:// rộng"
g "$D" "addJavaScriptChannel|addJavaScriptHandler" | emit MEDIUM WEB-04 MASVS-PLATFORM-2 "JavaScript channel/handler - message phải validate như input không tin cậy"

# === 7. Android (PLATFORM-1, NETWORK-1, STORAGE-2, CODE) ===
for m in $(find android -name AndroidManifest.xml ! -path '*/build/*' 2>/dev/null | tr ' ' '?'); do
  m=$(printf '%s' "$m" | tr '?' ' ')
  dbg=0; case "$m" in */src/debug/*|*/src/profile/*) dbg=1;; esac
  if [ "$dbg" = 1 ]; then CS=LOW; else CS=HIGH; fi
  grep -nH 'usesCleartextTraffic="true"' "$m" | emit "$CS" AND-01 MASVS-NETWORK-1 "usesCleartextTraffic=true (cho phép HTTP)"
  grep -nH 'android:debuggable="true"' "$m" | emit CRITICAL AND-02 MASVS-RESILIENCE-3 "android:debuggable=true trong manifest"
  grep -nH 'android:allowBackup="true"' "$m" | emit MEDIUM AND-03 MASVS-STORAGE-2 "allowBackup=true - dữ liệu app (cả prefs chứa token) vào backup/device transfer"
  if [ "$dbg" = 0 ] && grep -q '<application' "$m" 2>/dev/null && ! grep -q 'android:allowBackup' "$m" && ! grep -q 'dataExtractionRules' "$m"; then
    note LOW AND-04 MASVS-STORAGE-2 "Không khai báo allowBackup/dataExtractionRules (mặc định = bật backup)" "$m"
  fi
  grep -nH -E 'android\.permission\.(READ_SMS|RECEIVE_SMS|SEND_SMS|SYSTEM_ALERT_WINDOW|MANAGE_EXTERNAL_STORAGE|REQUEST_INSTALL_PACKAGES|READ_PHONE_STATE|READ_CONTACTS|ACCESS_BACKGROUND_LOCATION|READ_CALL_LOG)' "$m" | emit MEDIUM AND-05 MASVS-PRIVACY-1 "Quyền nhạy cảm - xác nhận cần thiết (và khai báo Play)"
  grep -nH 'com.google.android.geo.API_KEY' "$m" | emit LOW AND-06 MASVS-STORAGE-1 "Maps API key trong manifest - xác nhận restrict theo package + SHA-1"
  awk -v F="$m" '
    function flush(   t,tag) {
      if (blk == "") return
      tag = kind
      if (blk ~ /android:exported="true"/) {
        if (tag == "provider") printf "1|HIGH|AND-07|%s:%d|provider exported=true - lộ dữ liệu cho app khác nếu thiếu permission/grantUriPermissions [MASVS-PLATFORM-1]|\n", F, start
        else if ((tag == "service" || tag == "receiver") && blk !~ /android:permission=/) printf "2|MEDIUM|AND-08|%s:%d|%s exported=true không có android:permission [MASVS-PLATFORM-1]|\n", F, start, tag
        else if (tag == "activity" && blk !~ /<intent-filter/) printf "2|MEDIUM|AND-09|%s:%d|activity exported=true không có intent-filter [MASVS-PLATFORM-1]|\n", F, start
      }
      if (tag == "activity" && blk ~ /android:scheme="[a-z0-9.+-]+"/ && blk !~ /android:scheme="https?"/ && blk ~ /BROWSABLE/) printf "3|LOW|AND-10|%s:%d|Custom URL scheme (không xác minh được chủ sở hữu) - không dùng cho OAuth/thao tác nhạy cảm, ưu tiên App Links [MASVS-PLATFORM-1]|\n", F, start
      blk = ""
    }
    /<(activity|activity-alias|service|receiver|provider)[ >\t]/ { flush(); match($0, /<(activity-alias|activity|service|receiver|provider)/); kind = substr($0, RSTART+1, RLENGTH-1); if (kind == "activity-alias") kind = "activity"; start = NR; blk = $0; if ($0 ~ /\/>[[:space:]]*$/ && $0 !~ /<intent-filter/) flush(); next }
    blk != "" { blk = blk "\n" $0; if ($0 ~ /<\/(activity|activity-alias|service|receiver|provider)>/ || (infilter==0 && $0 ~ /^[[:space:]]*\/>[[:space:]]*$/ && 0)) flush() }
    END { flush() }
  ' "$m" >> "$RES"
done
for x in $(find android -path '*/res/xml/*.xml' ! -path '*/build/*' 2>/dev/null | tr ' ' '?'); do
  x=$(printf '%s' "$x" | tr '?' ' ')
  grep -q '<network-security-config' "$x" 2>/dev/null || continue
  awk -v F="$x" '
    /<debug-overrides/ { dbg = 1 }
    /<pin-set/ { inpin = 1; pins = 0; pstart = NR }
    inpin && /<pin / { pins++ }
    /<\/pin-set>/ { inpin = 0; if (pins < 2) printf "2|MEDIUM|NSC-03|%s:%d|pin-set chỉ có %d pin - thiếu pin dự phòng, xoay chứng chỉ sẽ làm app mất mạng [MASVS-NETWORK-2]|\n", F, pstart, pins }
    /cleartextTrafficPermitted="true"/ && !dbg { printf "1|HIGH|NSC-01|%s:%d|network_security_config cho phép cleartext [MASVS-NETWORK-1]|\n", F, NR }
    /src="user"/ && !dbg { printf "1|HIGH|NSC-02|%s:%d|Tin CA do người dùng cài ngoài debug-overrides (mở cửa MITM) [MASVS-NETWORK-1]|\n", F, NR }
    /<\/debug-overrides>/ { dbg = 0 }
  ' "$x" >> "$RES"
done
g "$A" "signingConfig[[:space:]]*(=|\()?[[:space:]]*signingConfigs\.(getByName\(\"debug\"\)|debug)" | emit MEDIUM AND-11 MASVS-CODE-1 "Build release ký bằng debug key (mặc định của flutter create) - cấu hình ký thật trước khi phát hành (xem flutter-release)"
g "$A" "(isMinifyEnabled|minifyEnabled)[[:space:]]*(=)?[[:space:]]*false" | emit LOW AND-12 MASVS-RESILIENCE-3 "Minify/R8 tắt - xác nhận cố ý (Flutter obfuscate Dart bằng --obfuscate, không phải R8)"

# === 8. iOS (NETWORK-1, PRIVACY, PLATFORM-1) ===
for p in $(find ios -name Info.plist ! -path '*/Pods/*' ! -path '*/build/*' 2>/dev/null | tr ' ' '?'); do
  p=$(printf '%s' "$p" | tr '?' ' ')
  awk -v F="$p" '
    /<key>NSAllowsArbitraryLoads<\/key>/ { k = "ATS"; kl = NR; next }
    /<key>NSAllowsArbitraryLoadsInWebContent<\/key>/ { k = "ATSW"; kl = NR; next }
    /<key>NSExceptionAllowsInsecureHTTPLoads<\/key>/ { k = "EXC"; kl = NR; next }
    /<key>NS[A-Za-z]*UsageDescription<\/key>/ { k = "USE"; kl = NR; kn = $0; next }
    k != "" { if (k == "ATS" && $0 ~ /<true\/>/) printf "1|HIGH|IOS-01|%s:%d|NSAllowsArbitraryLoads=true - tắt ATS toàn app [MASVS-NETWORK-1]|\n", F, kl
      if (k == "ATSW" && $0 ~ /<true\/>/) printf "2|MEDIUM|IOS-02|%s:%d|NSAllowsArbitraryLoadsInWebContent=true [MASVS-NETWORK-1]|\n", F, kl
      if (k == "EXC" && $0 ~ /<true\/>/) printf "2|MEDIUM|IOS-03|%s:%d|NSExceptionAllowsInsecureHTTPLoads=true cho một domain - xác nhận cần thiết [MASVS-NETWORK-1]|\n", F, kl
      if (k == "USE" && ($0 ~ /<string>[[:space:]]*<\/string>/ || $0 ~ /<string>[[:space:]]*(TODO|todo|xxx|test|Camera|Location|Photos)[[:space:]]*<\/string>/)) printf "2|MEDIUM|IOS-04|%s:%d|Usage description rỗng/sơ sài - dễ bị App Review từ chối [MASVS-PRIVACY-3]|\n", F, kl
      k = "" }
  ' "$p" >> "$RES"
  grep -nH -A3 'CFBundleURLSchemes' "$p" | grep -E 'string>' | head -3 | emit LOW IOS-05 MASVS-PLATFORM-1 "Custom URL scheme - không xác minh chủ sở hữu; không dùng cho OAuth/thao tác nhạy cảm, ưu tiên Universal Links" 2>/dev/null
done
if [ -d ios/Runner ] && [ -z "$(find ios/Runner -name PrivacyInfo.xcprivacy 2>/dev/null | head -1)" ]; then
  note LOW IOS-06 MASVS-PRIVACY-3 "Không thấy ios/Runner/PrivacyInfo.xcprivacy - cần nếu app gọi API 'required reason' hoặc thu thập dữ liệu (xem references/privacy-and-compliance.md)" ios/Runner
fi
g "$I" "UIPasteboard\.general\.string[[:space:]]*=" | emit LOW IOS-07 MASVS-STORAGE-2 "Ghi clipboard - không để dữ liệu nhạy cảm"

# ---- báo cáo ----
n_c=$(grep -c '^0|' "$RES"); n_h=$(grep -c '^1|' "$RES"); n_m=$(grep -c '^2|' "$RES"); n_l=$(grep -c '^3|' "$RES")
if [ -s "$RES" ]; then
  sort -t'|' -k1,1n -k4,4 -s "$RES" | uniq | while IFS='|' read -r n sev id loc msg ex; do
    if [ "$COLOR" = 1 ]; then case "$sev" in CRITICAL|HIGH) c='\033[31m';; MEDIUM) c='\033[33m';; *) c='\033[36m';; esac; printf "${c}[%s]\033[0m" "$sev"; else printf '[%s]' "$sev"; fi
    printf ' %s %s\n' "$id" "$loc"; printf '    %s\n' "$msg"; [ -n "$ex" ] && printf '    > %s\n' "$ex"
  done
fi
echo "---"
echo "security_grep: CRITICAL=$n_c HIGH=$n_h MEDIUM=$n_m LOW=$n_l  (bộ lọc regex nhanh - không thấy gì không có nghĩa là an toàn)"
if [ $((n_c + n_h)) -gt 0 ]; then exit 1; fi
if [ "$STRICT" = 1 ] && [ "$n_m" -gt 0 ]; then exit 1; fi
exit 0
