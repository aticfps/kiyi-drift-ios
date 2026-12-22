"""Encrypts the game files inside the app, with a key made for one build only.

The official iOS engine library keeps its key in an object of its own, and an
unencrypted build leaves it empty. A definition in the app's own dummy.cpp is
found first by the linker, so the engine needs no compiling.

  seal.py preset export_presets.cfg     turn encryption on in a staged preset
  seal.py key PROJECT_DIR               write GODOT_SCRIPT_ENCRYPTION_KEY into the app's source
  seal.py check PROJECT_DIR APPS_DIR    prove that the built app can open its own pack

The key is never printed or kept: it goes with the runner. It slows copying
down but does not make it impossible, since the app has to carry the key.
"""
from pathlib import Path
import hashlib, os, plistlib, re, struct, subprocess, sys

NAME = "script_encryption_key"
WANT = {"encryption_include_filters": '"*"', "encrypt_pck": "true", "encrypt_directory": "true"}


def preset(path):
    text = Path(path).read_text()
    for name, value in WANT.items():
        text, n = re.subn(rf"(?m)^{name}=.*$", f"{name}={value}", text)
        if n != 1:
            sys.exit(f"Expected one {name} in the preset, found {n}")
    Path(path).write_text(text)


def source(project):
    found = list(Path(project).glob("*/dummy.cpp"))
    if len(found) != 1:
        sys.exit(f"Expected one dummy.cpp in the exported project, found {len(found)}")
    return found[0]


def key(project):
    raw = bytes.fromhex(os.environ["GODOT_SCRIPT_ENCRYPTION_KEY"])
    if len(raw) != 32 or not any(raw):
        sys.exit("The key must be 32 bytes")
    path = source(project)
    text = path.read_text()
    if NAME in text:
        sys.exit("This project already has a key")
    path.write_text(f"{text}\n#include <cstdint>\nextern uint8_t {NAME}[32];\nuint8_t {NAME}[32] = {{{', '.join(map(str, raw))}}};\n")
    print("Wrote the key for this build")


def check(project, folder):
    raw = re.search(rf"{NAME}\[32\] = {{([\d, ]+)}}", source(project).read_text())
    if not raw:
        sys.exit("The project has no key")
    raw = bytes(map(int, raw[1].split(",")))
    apps = list(Path(folder).glob("*.app"))
    if len(apps) != 1:
        sys.exit(f"Expected one app, found {len(apps)}")
    app = apps[0]
    binary = app / plistlib.loads((app / "Info.plist").read_bytes())["CFBundleExecutable"]
    if binary.read_bytes().count(raw) != 1:
        sys.exit("The app does not carry the key: it could not open its own files")
    packs = list(app.glob("*.pck"))
    if len(packs) != 1:
        sys.exit(f"Expected one pack in the app, found {len(packs)}")
    data = packs[0].read_bytes()
    magic, form, _, _, _, flags, _, at = struct.unpack_from("<4s5IQQ", data)
    if magic != b"GDPC" or form != 4:
        sys.exit(f"Unknown pack format {form}")
    if not flags & 1:
        sys.exit("The list of files is not encrypted")
    if b"res://" in data or b"game.gd" in data:
        sys.exit("The pack still shows file names")
    count, md5, size, iv = struct.unpack_from("<I16sQ16s", data, at)
    body = data[at + 44:at + 44 + (size + 15) // 16 * 16]
    plain = subprocess.run(["openssl", "enc", "-d", "-aes-256-cfb", "-nopad", "-K", raw.hex(), "-iv", iv.hex()],
                           input=body, stdout=subprocess.PIPE, check=True).stdout[:size]
    if hashlib.md5(plain).digest() != md5:
        sys.exit("The key does not open the pack")
    # Every file has its own flag, bit 0 when encrypted.
    pos, bare = 0, []
    for _ in range(count):
        n, = struct.unpack_from("<I", plain, pos)
        name = plain[pos + 4:pos + 4 + n].rstrip(b"\0").decode()
        flag, = struct.unpack_from("<I", plain, pos + 4 + n + 32)
        pos += 4 + n + 36
        if not flag & 1:
            bare.append(name)
    if bare or pos != size:
        sys.exit(f"{len(bare)} files are not encrypted: {bare[:5]}")
    print(f"KIYI_SEALED {count} files, opened with the key in the app")


if __name__ == "__main__":
    {"preset": preset, "key": key, "check": check}[sys.argv[1]](*sys.argv[2:])
