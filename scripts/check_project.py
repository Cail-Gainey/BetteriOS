"""校验分层、真实导入依赖、循环引用、模块隔离、注入范围与工程语法。"""
from pathlib import Path
import plistlib
import re
import subprocess

root = Path(__file__).resolve().parents[1]
sources = [p for directory in ("Common", "Prefs", "Modules")
           for p in (root / directory).rglob("*") if p.suffix in {".h", ".m", ".xm"}]
graph = {p.resolve(): [] for p in sources}


def layer(path):
    """Args: path (Path): 源码路径。Returns: int: 越大表示越接近入口。"""
    parts = path.relative_to(root).parts
    if parts[0] == "Common" or "Shared" in parts:
        return 0
    if "Infrastructure" in parts:
        return 1
    if "Business" in parts:
        return 2
    return 3


for path in sources:
    if "Tests" in path.parts:
        continue
    content = path.read_text()
    assert not re.search(r"\b(?:TODO|FIXME)\b", content), f"未完成标记：{path}"
    assert "FuckiOS" not in content and "fuckios" not in content and "FuckClip" not in content, f"旧命名残留：{path}"
    if path.suffix == ".h":
        for index, line in enumerate(content.splitlines()):
            if not re.match(r"^(?:[-+]\s*\(|@interface\s)", line):
                continue
            comments = []
            for earlier in reversed(content.splitlines()[:index]):
                if not earlier.strip() or not earlier.lstrip().startswith(("/*", "*", "//")):
                    break
                comments.append(earlier)
            assert re.search(r"[\u4e00-\u9fff]", " ".join(comments)), f"公共声明缺少中文注释：{path}:{index + 1}"
    for relative in re.findall(r'^\s*#(?:import|include)\s+"([^"]+)"', content, re.M):
        target = (path.parent / relative).resolve()
        assert target.is_file(), f"导入不存在：{path} -> {relative}"
        assert target in graph, f"导入超出目标工程：{path} -> {relative}"
        assert layer(path) >= layer(target), f"反向依赖：{path} -> {target}"
        path_parts, target_parts = path.relative_to(root).parts, target.relative_to(root).parts
        if path_parts[0] == "Modules" and target_parts[0] == "Modules":
            assert path_parts[1] == target_parts[1], f"模块互相引用：{path} -> {target}"
        if path_parts[0] == "Common":
            assert target_parts[0] == "Common", f"公共层反向引用：{path}"
        graph[path.resolve()].append(target)

visiting, complete = set(), set()


def visit(path):
    """Args: path (Path): 待检查文件。Returns: None: 有循环时抛出断言。"""
    assert path not in visiting, f"循环导入：{path}"
    if path in complete:
        return
    visiting.add(path)
    for dependency in graph[path]:
        visit(dependency)
    visiting.remove(path)
    complete.add(path)


for path in graph:
    visit(path)
for directory in ("Prefs", "Modules"):
    for path in (root / directory).rglob("*.plist"):
        subprocess.run(["plutil", "-lint", str(path)], check=True)
for path in list((root / "scripts").glob("*.sh")) + list((root / "Tests").glob("*.sh")) + list((root / "Modules").rglob("run.sh")):
    subprocess.run(["bash", "-n", str(path)], check=True)
subprocess.run(["sh", "-n", str(root / "layout/DEBIAN/postinst")], check=True)
for module, binary in (("Clipboard", "BetteriOSClipboardUI"), ("AppJump", "BetteriOSAppJump"),
                       ("Reachability", "BetteriOSReachability")):
    path = root / f"Modules/{module}/Entry/SpringBoard/{binary}.plist"
    parsed = subprocess.check_output(["plutil", "-convert", "xml1", "-o", "-", str(path)])
    assert plistlib.loads(parsed)["Filter"] == {"Bundles": ["com.apple.springboard"]}
daemon = (root / "Modules/Clipboard/Entry/Daemon/Makefile").read_text()
assert "UIKit" not in daemon.split("_FRAMEWORKS =", 1)[1]
print("PASS: imports, acyclic layers, module isolation, naming, plist/shell syntax and headless daemon")
