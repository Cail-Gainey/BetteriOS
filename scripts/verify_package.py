"""校验 CI 产物的路径、注入范围、架构、签名与唯一设置入口。"""
import argparse
import os
from pathlib import Path
import plistlib
import struct
import subprocess
import tempfile

parser = argparse.ArgumentParser()
parser.add_argument("scheme", choices=["rootless", "roothide"])
parser.add_argument("--empty", action="store_true")
parser.add_argument("--modules", nargs="*", choices=["Clipboard", "AppJump", "Reachability"],
                    default=["Clipboard", "AppJump", "Reachability"])
args = parser.parse_args()
modules = [] if args.empty else args.modules
expected_arch = "iphoneos-arm64" if args.scheme == "rootless" else "iphoneos-arm64e"
packages = list(Path("packages").glob(f"*_{expected_arch}.deb"))
assert len(packages) == 1, f"Expected exactly one {expected_arch} package: {packages}"
deb = packages[0]
assert subprocess.check_output(["dpkg-deb", "-f", str(deb), "Architecture"], text=True).strip() == expected_arch
if os.environ.get("PACKAGE_VERSION"):
    assert subprocess.check_output(["dpkg-deb", "-f", str(deb), "Version"], text=True).strip() == os.environ["PACKAGE_VERSION"], "Tag and package version differ"
with tempfile.TemporaryDirectory(prefix="betterios-package-") as temporary:
    extracted = Path(temporary)
    subprocess.run(["dpkg-deb", "-x", str(deb), temporary], check=True)
    subprocess.run(["dpkg-deb", "--control", str(deb), str(extracted / "DEBIAN")], check=True)
    postinst = extracted / "DEBIAN/postinst"
    assert postinst.stat().st_mode & 0o111, "Post-install script is not executable"
    assert postinst.read_bytes() == (Path(__file__).resolve().parents[1] / "layout/DEBIAN/postinst").read_bytes(), "Package contains an outdated post-install script"
    base = extracted / "var/jb" if args.scheme == "rootless" else extracted
    assert not (base / "var/jb").exists(), "Duplicated or invalid jailbreak prefix"
    copyright_file = base / "usr/share/doc/com.gainey.betterios/copyright"
    assert copyright_file.read_bytes() == (Path(__file__).resolve().parents[1] / "LICENSE").read_bytes(), "Package license is missing or outdated"
    library = base / "Library"
    bundles = list(library.glob("PreferenceBundles/*.bundle"))
    assert [p.name for p in bundles] == ["BetteriOSPrefs.bundle"]
    entries = list(library.glob("PreferenceLoader/Preferences/*.plist"))
    assert [p.name for p in entries] == ["BetteriOSPrefs.plist"]
    entry = plistlib.loads(subprocess.check_output(["plutil", "-convert", "xml1", "-o", "-", str(entries[0])]))["entry"]
    assert entry["icon"] == "icon.png", "Settings entry does not reference the bundled icon"
    for filename, dimension in (("icon.png", 29), ("icon@2x.png", 58), ("icon@3x.png", 87)):
        data = (bundles[0] / filename).read_bytes()
        assert data[:8] == b"\x89PNG\r\n\x1a\n" and data[12:16] == b"IHDR", f"Invalid icon: {filename}"
        assert struct.unpack_from(">II", data, 16) == (dimension, dimension), f"Wrong icon dimensions: {filename}"
    binaries = [bundles[0] / "BetteriOSPrefs"]
    tweaks = list(library.glob("MobileSubstrate/DynamicLibraries/*.dylib"))
    module_binaries = {"Clipboard": ["BetteriOSClipboardDaemon.dylib", "BetteriOSClipboardUI.dylib"],
                       "AppJump": ["BetteriOSAppJump.dylib"], "Reachability": ["BetteriOSReachability.dylib"]}
    expected = {name for module in modules for name in module_binaries[module]}
    assert {p.name for p in tweaks} == expected, f"Unexpected tweaks: {[p.name for p in tweaks]}"
    for binary in tweaks:
        filtering = plistlib.loads(binary.with_suffix(".plist").read_bytes())["Filter"]
        if "Daemon" in binary.name:
            assert filtering == {"Executables": ["pasted"]}
            linkage = subprocess.check_output(["otool", "-L", str(binary)], text=True)
            assert "UIKit.framework" not in linkage
        else:
            assert filtering == {"Bundles": ["com.apple.springboard"]}
    binaries += tweaks
    for binary in binaries:
        raw = binary.read_bytes()
        magic, count = struct.unpack_from(">II", raw)
        assert magic == 0xCAFEBABE and count == 2, f"Expected universal arm64/arm64e: {binary}"
        subtypes = set()
        for index in range(count):
            cpu, subtype, offset, size, alignment = struct.unpack_from(">IIIII", raw, 8 + index * 20)
            assert cpu == 0x0100000C
            subtypes.add(subtype)
        assert subtypes == {0, 0x80000002}, f"Unexpected ABI: {subtypes}"
        subprocess.run(["codesign", "--verify", "--strict", "--verbose=2", str(binary)], check=True)
        metadata = subprocess.run(["codesign", "-d", "--verbose=4", str(binary)], capture_output=True, text=True, check=True).stderr
        assert "Signature=adhoc" in metadata and "sha256" in metadata
print(f"PASS: {args.scheme} {'empty' if args.empty else '+'.join(modules)} package")
