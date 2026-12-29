"""在串行发布阶段保护正式 Release，并维护最新版本标记。"""
import argparse
import os
from pathlib import Path
import re


def main():
    """Args: 无。Returns: None: 根据现有 Release 生成发布与最新版本标记决策。"""
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--tag", required=True)
    parser.add_argument("--version", required=True)
    parser.add_argument("--releases-file", type=Path, required=True, help="tag、draft、prerelease 三列 TSV")
    args = parser.parse_args()
    if not re.fullmatch(r"[0-9]+\.[0-9]+\.[0-9]+", args.version) or args.tag not in (args.version, "v" + args.version):
        parser.error("发布版本与 tag 不一致")
    already_published = False
    reserved_versions = []
    for line in args.releases_file.read_text().splitlines():
        fields = line.split("\t")
        if len(fields) != 3 or fields[1] not in ("true", "false") or fields[2] not in ("true", "false"):
            parser.error("Release 元数据格式无效")
        tag, draft, prerelease = fields
        if tag == args.tag and draft == "false":
            already_published = True
        match = re.fullmatch(r"v?([0-9]+)\.([0-9]+)\.([0-9]+)", tag)
        # 较新草稿占据发布顺序，避免并行版本将旧 Release 标记为最新。
        if match and prerelease == "false":
            reserved_versions.append(tuple(map(int, match.groups())))
    current = tuple(map(int, args.version.split(".")))
    newest = current >= max(reserved_versions, default=(0, 0, 0))
    decisions = {"publish_release": not already_published, "make_latest": newest}
    if os.environ.get("GITHUB_OUTPUT"):
        with open(os.environ["GITHUB_OUTPUT"], "a") as output:
            output.write("".join(f"{key}={str(value).lower()}\n" for key, value in decisions.items()))
    print(f"PASS: {args.tag}, publish_release={decisions['publish_release']}, make_latest={decisions['make_latest']}")


if __name__ == "__main__":
    main()
