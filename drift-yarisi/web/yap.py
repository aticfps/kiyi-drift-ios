#!/usr/bin/env python3
"""Tarayıcıda açılan deneme sürümünü build/web içine kurar.
   python3 web/yap.py <godot> [hedef]     (Godot 4.8 dışa aktarma şablonları kurulu olmalı)"""
import pathlib, shutil, subprocess, sys
home = pathlib.Path(__file__).resolve().parent.parent
out = pathlib.Path(sys.argv[2] if len(sys.argv) > 2 else home / "build/web").resolve()
tmp = out / "ham"
tmp.mkdir(parents=True, exist_ok=True)
subprocess.run([sys.argv[1], "--headless", "--path", str(home), "--export-release", "Web", str(tmp / "game.html")], check=True)
js = (tmp / "game.js").read_text()
# Telefon dikken sayfa tuvali çevirir; parmağın yeri de onunla döner.
old = "const x=(evt.clientX-rect.x)*rw;const y=(evt.clientY-rect.y)*rh;return[x,y]"
assert js.count(old) == 1, "godot.js değişmiş: computePosition"
js = js.replace(old, "if(window.turned)return[(evt.clientY-rect.y)*canvas.width/rect.height,(rect.right-evt.clientX)*canvas.height/rect.width];" + old)
(out / "game.js").write_text(js)
for name in ["game.audio.worklet.js", "game.audio.position.worklet.js"]: shutil.copy(tmp / name, out / name)
shutil.copy(tmp / "game.wasm", out / "game.wasm")
shutil.copy(tmp / "game.pck", out / "game.bin")
page = (home / "web/index.html").read_text()
for name in ["game.wasm", "game.bin"]:
    page = page.replace("{%s}" % name, str((out / name).stat().st_size))
(out / "index.html").write_text(page)
shutil.copy(home / "web/kapak.jpg", out / "kapak.jpg")
shutil.rmtree(tmp)
for f in sorted(out.iterdir()): print(f.name, f.stat().st_size)
