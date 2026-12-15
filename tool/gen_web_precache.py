"""Write build/web/precache.json: every file of the built web app with its
size, so web/sw.js can store the complete app on the phone for offline use.

Run after `flutter build web`:  python tool/gen_web_precache.py
"""
import hashlib
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent / "build" / "web"
SKIP = {"sw.js", "precache.json", "_headers", ".last_build_id", "flutter_service_worker.js"}


def needed(rel: str) -> bool:
    """web/flutter_bootstrap.js pins the "full" CanvasKit variant, so the
    other renderers (chromium, webparagraph, skwasm, wimp) are never loaded;
    *.symbols files are debug-only."""
    if rel in SKIP or rel.endswith(".symbols"):
        return False
    if rel.startswith("canvaskit/"):
        return rel in ("canvaskit/canvaskit.js", "canvaskit/canvaskit.wasm")
    return True

files, digest = [], hashlib.sha256()
for p in sorted(ROOT.rglob("*")):
    if not p.is_file():
        continue
    rel = p.relative_to(ROOT).as_posix()
    if not needed(rel):
        continue
    data = p.read_bytes()
    digest.update(rel.encode() + b"\0" + hashlib.sha256(data).digest())
    files.append({"url": rel, "size": len(data)})

files.insert(0, {"url": "./", "size": 0})  # start page (same as index.html)
man = {"version": digest.hexdigest()[:12], "files": files}
(ROOT / "precache.json").write_text(json.dumps(man), "utf-8")
total = sum(f["size"] for f in files)
print(f"precache: {len(files)} files, {total / 1e6:.1f} MB, version {man['version']}")
