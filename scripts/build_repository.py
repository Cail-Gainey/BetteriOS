"""从两种完整安装包生成可由 Sileo 访问的静态软件源。"""
import argparse
import bz2
from datetime import datetime, timezone
from email.utils import format_datetime
import gzip
import hashlib
from html import escape
from pathlib import Path
import re
import shutil
from string import Template
import subprocess
from urllib.parse import quote, urlsplit


def read_packages(root, packages_dir, version):
    """Args: root (Path): 工程目录；packages_dir (Path): 产物目录；version (str): 发布版本。Returns: list: 已核对的完整包及控制字段。"""
    control = (root / "control").read_text()
    configured = re.search(r"^Version: (.+)$", control, re.MULTILINE)
    if not re.fullmatch(r"[0-9]+\.[0-9]+\.[0-9]+", version) or not configured or configured[1] != version:
        raise ValueError("发布版本必须为三段数字，且与 control 的 Version 一致")
    packages = []
    for scheme, architecture in (("rootless", "iphoneos-arm64"), ("roothide", "iphoneos-arm64e")):
        candidates = sorted((packages_dir / scheme / "full").glob("*.deb"))
        if len(candidates) != 1:
            raise ValueError(f"{scheme}/full 必须恰好包含一个 deb，实际为 {len(candidates)}")
        package = candidates[0]
        if package.is_symlink() or not package.is_file():
            raise ValueError(f"安装包必须为普通文件：{package}")
        text = subprocess.check_output(["dpkg-deb", "--field", str(package)], text=True)
        fields = {}
        current = None
        for line in text.splitlines():
            if line.startswith((" ", "\t")) and current:
                fields[current] += "\n" + line
                continue
            key, separator, value = line.partition(":")
            if not separator or not re.fullmatch(r"[A-Za-z0-9][A-Za-z0-9-]*", key) or key in fields:
                raise ValueError(f"安装包控制字段无效：{package}")
            current = key
            fields[key] = value.lstrip()
        if fields.get("Package") != "com.gainey.betterios" or fields.get("Version") != version:
            raise ValueError(f"安装包标识或版本与发布不一致：{package}")
        if fields.get("Architecture") != architecture:
            raise ValueError(f"{scheme} 安装包架构必须为 {architecture}")
        expected_name = f"com.gainey.betterios_{version}_{architecture}.deb"
        if package.name != expected_name:
            raise ValueError(f"安装包文件名与控制字段不一致：{package.name}")
        packages.append((scheme, architecture, package, fields))
    return packages


def write_repository(root, output, base_url, version, packages):
    """Args: root (Path): 工程目录；output (Path): 空输出目录；base_url (str): 部署地址；version (str): 版本；packages (list): 已校验的安装包。Returns: None: 写入页面、安装包与 APT 索引。"""
    home_template = Template((root / "repository/index.html").read_text())
    package_template = Template((root / "repository/package.html").read_text())
    icon = (root / "assets/icon.png").read_bytes()
    license_text = (root / "LICENSE").read_bytes()
    output.mkdir(parents=True, exist_ok=True)
    (output / ".nojekyll").touch()
    (output / "icon.png").write_bytes(icon)
    (output / "LICENSE").write_bytes(license_text)
    shutil.copyfile(root / "repository/style.css", output / "style.css")
    home = {"version": escape(version)}
    date = format_datetime(datetime.now(timezone.utc), usegmt=True)
    for scheme, architecture, source, fields in packages:
        destination = output / scheme
        (destination / "debs").mkdir(parents=True)
        package = destination / "debs" / source.name
        shutil.copyfile(source, package)
        data = package.read_bytes()
        repository_url = f"{base_url}/{scheme}/"
        sileo_url = "sileo://source/" + repository_url
        home[scheme + "_url"] = escape(repository_url, quote=True)
        home[scheme + "_sileo"] = escape(sileo_url, quote=True)
        fields = dict(fields)
        fields.update({
            "Filename": "./debs/" + source.name,
            "Size": str(len(data)),
            "MD5sum": hashlib.md5(data).hexdigest(),
            "SHA1": hashlib.sha1(data).hexdigest(),
            "SHA256": hashlib.sha256(data).hexdigest(),
            "Depiction": repository_url,
            "Icon": base_url + "/icon.png",
        })
        index = ("\n".join(f"{key}: {value}" for key, value in fields.items()) + "\n\n").encode()
        indexes = {"Packages": index, "Packages.gz": gzip.compress(index, mtime=0),
                   "Packages.bz2": bz2.compress(index)}
        for filename, payload in indexes.items():
            (destination / filename).write_bytes(payload)
        release = ["Origin: BetteriOS", f"Label: BetteriOS {scheme}", "Suite: stable",
                   f"Codename: {scheme}", f"Version: {version}", f"Architectures: {architecture}",
                   f"Date: {date}", f"Description: BetteriOS packages for {scheme}"]
        for label, algorithm in (("MD5Sum", "md5"), ("SHA1", "sha1"), ("SHA256", "sha256"), ("SHA512", "sha512")):
            release.append(label + ":")
            for filename, payload in indexes.items():
                digest = hashlib.new(algorithm, payload).hexdigest()
                release.append(f" {digest} {len(payload)} {filename}")
        (destination / "Release").write_text("\n".join(release) + "\n")
        (destination / "CydiaIcon.png").write_bytes(icon)
        (destination / "index.html").write_text(package_template.substitute(
            version=escape(version), scheme="RootHide" if scheme == "roothide" else "rootless",
            architecture=escape(architecture), sileo_url=escape(sileo_url, quote=True),
            source_url=escape(repository_url, quote=True), package_url="debs/" + quote(source.name)))
    (output / "index.html").write_text(home_template.substitute(home))


def main():
    """Args: 无。Returns: None: 校验命令行输入并生成全新静态源目录。"""
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--packages-dir", type=Path, default=Path("packages"))
    parser.add_argument("--output-dir", type=Path, required=True)
    parser.add_argument("--base-url", required=True, help="公开 HTTPS 站点根地址")
    parser.add_argument("--version", required=True, help="与 control 和两种 deb 完全一致的版本")
    args = parser.parse_args()
    url = urlsplit(args.base_url)
    if (url.scheme != "https" or not url.hostname or url.username or url.password or url.query or url.fragment
            or re.search(r"\s", args.base_url) or any(part in (".", "..") for part in url.path.split("/"))):
        parser.error("--base-url 必须为没有凭据、查询参数或片段的 HTTPS 地址")
    output = args.output_dir
    if output.is_symlink() or (output.exists() and (not output.is_dir() or any(output.iterdir()))):
        parser.error("--output-dir 必须不存在或为空目录，不会覆盖已有文件")
    root = Path(__file__).resolve().parents[1]
    try:
        packages = read_packages(root, args.packages_dir, args.version)
        write_repository(root, output, args.base_url.rstrip("/"), args.version, packages)
    except (OSError, ValueError, subprocess.CalledProcessError) as error:
        parser.exit(1, f"生成软件源失败：{error}\n")
    print(f"PASS: Sileo rootless/roothide repositories for {args.version}: {output.resolve()}")


if __name__ == "__main__":
    main()
