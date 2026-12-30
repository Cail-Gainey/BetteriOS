#!/usr/bin/env bash
# 默认构建完整功能包；独立模块与空包验证通过第二个参数显式选择。
set -euo pipefail
BI_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
BI_SCHEME="${1:-both}"
BI_VARIANT="${2:-full}"
case "$BI_SCHEME" in
    both) BI_SCHEMES=(rootless roothide) ;;
    rootless|roothide) BI_SCHEMES=("$BI_SCHEME") ;;
    *) echo '用法：bash scripts/build.sh [both|rootless|roothide] [full|all|clipboard|appjump|reachability|empty]' >&2; exit 2 ;;
esac
case "$BI_VARIANT" in
    full|clipboard|appjump|reachability|empty) BI_VARIANTS=("$BI_VARIANT") ;;
    all) BI_VARIANTS=(empty clipboard appjump reachability full) ;;
    *) echo '包类型必须为 full、all、clipboard、appjump、reachability 或 empty。' >&2; exit 2 ;;
esac
[[ $# -le 2 ]] || { echo '最多接受打包方案与包类型两个参数。' >&2; exit 2; }
export THEOS="${THEOS:-${BETTERIOS_TOOLCHAIN_DIR:-$HOME/.cache/betterios-toolchain}/theos}"
# 当前宿主的 Xcode 可能无法运行，CLT clang 配合固定 iOS SDK 同样可编译。
if [[ -z "${DEVELOPER_DIR:-}" ]]; then
    export DEVELOPER_DIR="$(xcode-select -p)"
fi
cd "$BI_ROOT"
bash scripts/bootstrap_theos.sh
python3 scripts/check_project.py
for scheme in "${BI_SCHEMES[@]}"; do
    for variant in "${BI_VARIANTS[@]}"; do
        case "$variant" in
            empty) modules='' ;;
            clipboard) modules='Clipboard' ;;
            appjump) modules='AppJump' ;;
            reachability) modules='Reachability' ;;
            full) modules='Clipboard AppJump Reachability' ;;
        esac
        make clean "FI_MODULES=$modules" "THEOS_PACKAGE_SCHEME=$scheme"
        make package FINALPACKAGE=1 "FI_MODULES=$modules" "THEOS_PACKAGE_SCHEME=$scheme"
        BI_PACKAGE="$(find packages -maxdepth 1 -type f -name '*.deb' -print)"
        [[ -n "$BI_PACKAGE" && "$BI_PACKAGE" != *$'\n'* ]] || {
            echo "构建后应只有一个待校验包：$scheme/$variant" >&2; exit 1;
        }
        if [[ "$variant" == empty ]]; then
            python3 scripts/verify_package.py "$scheme" --empty
        elif [[ "$variant" == full ]]; then
            python3 scripts/verify_package.py "$scheme"
        else
            python3 scripts/verify_package.py "$scheme" --modules "$modules"
        fi
        BI_PACKAGE_NAME="${BI_PACKAGE##*/}"
        BI_FINAL_NAME="${BI_PACKAGE_NAME%.deb}_${scheme}.deb"
        mkdir -p "packages/$scheme/$variant"
        # 校验后追加环境后缀；归档旧版本及旧命名，当前目录只展示本次产物。
        for previous in "packages/$scheme/$variant/"*.deb; do
            [[ -f "$previous" && "${previous##*/}" != "$BI_FINAL_NAME" ]] || continue
            mkdir -p "packages/archive/$scheme/$variant"
            mv "$previous" "packages/archive/$scheme/$variant/"
        done
        mv "$BI_PACKAGE" "packages/$scheme/$variant/$BI_FINAL_NAME"
    done
done
