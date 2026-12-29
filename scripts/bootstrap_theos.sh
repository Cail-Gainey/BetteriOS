#!/usr/bin/env bash
# 下载并验证固定 Theos 与 SDK；只写入专用缓存，不改系统设置。
set -euo pipefail
BI_CACHE="${BETTERIOS_TOOLCHAIN_DIR:-$HOME/.cache/betterios-toolchain}"
BI_THEOS="${THEOS:-$BI_CACHE/theos}"
BI_COMMIT=1d4b7190cead5f9ae7130724b8d435f449af506f
BI_SDK_SHA=5e0fd3f01266cce4ce012d4a99b38eb56578fca40d09edc81cd83dee958202fb
mkdir -p "$BI_CACHE"
if [[ ! -d "$BI_THEOS/.git" ]]; then
    if [[ -d "$BI_THEOS" ]] && [[ -n "$(ls -A "$BI_THEOS")" ]]; then
        echo "Theos 路径不是空目录或 Git 工程：$BI_THEOS" >&2
        exit 1
    fi
    mkdir -p "$BI_THEOS"
    git -C "$BI_THEOS" init
    git -C "$BI_THEOS" remote add origin https://github.com/roothide/theos.git
    git -C "$BI_THEOS" fetch --depth=1 origin "$BI_COMMIT"
    git -C "$BI_THEOS" checkout --detach FETCH_HEAD
fi
[[ "$(git -C "$BI_THEOS" rev-parse HEAD)" == "$BI_COMMIT" ]] || {
    echo "Theos 提交不匹配，期望 $BI_COMMIT：$BI_THEOS" >&2
    exit 1
}
git -C "$BI_THEOS" submodule update --init --recursive --depth=1 --jobs=4
if [[ ! -d "$BI_THEOS/sdks/iPhoneOS16.5.sdk" ]]; then
    BI_ARCHIVE="$BI_CACHE/iPhoneOS16.5.sdk.tar.xz"
    if [[ ! -f "$BI_ARCHIVE" ]]; then
        curl --fail --location --retry 2 --connect-timeout 20 --max-time 600 \
            --output "$BI_ARCHIVE.download" \
            https://github.com/theos/sdks/releases/download/master-146e41f/iPhoneOS16.5.sdk.tar.xz
        printf '%s  %s\n' "$BI_SDK_SHA" "$BI_ARCHIVE.download" | shasum -a 256 -c -
        mv "$BI_ARCHIVE.download" "$BI_ARCHIVE"
    fi
    printf '%s  %s\n' "$BI_SDK_SHA" "$BI_ARCHIVE" | shasum -a 256 -c -
    mkdir -p "$BI_THEOS/sdks"
    tar -xf "$BI_ARCHIVE" -C "$BI_THEOS/sdks"
fi
test -f "$BI_THEOS/sdks/iPhoneOS16.5.sdk/SDKSettings.plist"
command -v dpkg-deb >/dev/null || { echo '缺少 dpkg-deb，请安装打包工具。' >&2; exit 1; }
command -v ldid >/dev/null || { echo '缺少 ldid，请安装签名工具。' >&2; exit 1; }
echo "PASS: 固定 Theos 与 iOS 16.5 SDK 就绪：$BI_THEOS"
