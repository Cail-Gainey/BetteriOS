"""校验项目版本与发布 tag，并向 GitHub Actions 提供可信版本输出。"""
import argparse
import os
from pathlib import Path
import plistlib
import re


def main():
    """Args: 无。Returns: None: 检查版本和可选 tag，不一致时终止发布。"""
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--tag", default="", help="允许 vX.Y.Z 或 X.Y.Z；空值仅检查项目版本")
    args = parser.parse_args()
    root = Path(__file__).resolve().parents[1]
    versions = re.findall(r"^Version: (\S+)$", (root / "control").read_text(), re.MULTILINE)
    if len(versions) != 1 or not re.fullmatch(r"[0-9]+\.[0-9]+\.[0-9]+", versions[0]):
        parser.error("control 必须包含唯一的三段数字版本")
    version = versions[0]
    info = plistlib.loads((root / "Prefs/Resources/Info.plist").read_bytes())
    if info.get("CFBundleShortVersionString") != version:
        parser.error("设置 bundle 版本与 control 不一致")
    if args.tag and args.tag not in (version, "v" + version):
        parser.error(f"发布 tag 必须为 {version} 或 v{version}")
    if os.environ.get("GITHUB_OUTPUT"):
        with open(os.environ["GITHUB_OUTPUT"], "a") as output:
            output.write(f"version={version}\n")
    print(f"PASS: project version {version}" + (f", release tag {args.tag}" if args.tag else ""))


if __name__ == "__main__":
    main()
