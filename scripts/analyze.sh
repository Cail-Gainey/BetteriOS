#!/usr/bin/env bash
# 使用真实 iOS SDK 分析生产 Objective-C 文件；不链接、不执行系统 Hook。
set -euo pipefail
BI_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
BI_THEOS="${THEOS:-${BETTERIOS_TOOLCHAIN_DIR:-$HOME/.cache/betterios-toolchain}/theos}"
BI_SDK="$BI_THEOS/sdks/iPhoneOS16.5.sdk"
test -d "$BI_SDK" || { echo '请先执行 scripts/bootstrap_theos.sh' >&2; exit 1; }
BI_OUTPUT="$(mktemp -d "${TMPDIR:-/tmp}/betterios-analysis.XXXXXX")"
trap 'rm -rf "$BI_OUTPUT"' EXIT
cd "$BI_ROOT"
BI_COUNT=0
while IFS= read -r source; do
    clang --analyze -target arm64-apple-ios15.0 -isysroot "$BI_SDK" \
        -fobjc-arc -fblocks -Wall -Wextra -Wno-unused-parameter \
        -DFC_SCHEME_ROOTLESS=1 -I "$BI_THEOS/include" -I "$BI_THEOS/vendor/include" \
        -Xanalyzer -analyzer-output=text "$source" \
        -o "$BI_OUTPUT/$BI_COUNT.plist" 2> "$BI_OUTPUT/$BI_COUNT.log"
    if [[ -s "$BI_OUTPUT/$BI_COUNT.log" ]]; then
        cat "$BI_OUTPUT/$BI_COUNT.log" >&2
        exit 1
    fi
    BI_COUNT=$((BI_COUNT + 1))
done < <(find Common Prefs Modules -type f -name '*.m' ! -path '*/Tests/*' | sort)
echo "PASS: clang static analysis of $BI_COUNT production Objective-C files"
