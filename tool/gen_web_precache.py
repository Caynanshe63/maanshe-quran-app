"""Write build/web/precache.json: every file of the built web app with its
size and sha256, so web/offline.js can store the complete app on the phone for offline use.

Run after `flutter build web`:  python tool/gen_web_precache.py
  --copy DIR     also copy the listed files to DIR (for the mirror branch)
  --mirror URL   extra download source, repeatable (same files; checked by sha256)
"""
import argparse
import hashlib
import json
import shutil
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent / "build" / "web"
SKIP = {"flutter.js", "flutter.js.map", "sw.js", "precache.json", "_headers", "assets/NOTICES", ".last_build_id", "flutter_service_worker.js"}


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
    sha = hashlib.sha256(data).hexdigest()
    digest.update(f"{rel}\0{sha}\n".encode())
    files.append({"url": rel, "size": len(data), "sha256": sha})

args = argparse.ArgumentParser()
args.add_argument("--copy")
args.add_argument("--mirror", action="append")
args = args.parse_args()
if args.copy:
    for f in files:
        dst = Path(args.copy) / f["url"]
        dst.parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(ROOT / f["url"], dst)

man = {"version": digest.hexdigest()[:12], "files": files}
if args.mirror:
    man["mirrors"] = args.mirror
(ROOT / "precache.json").write_text(json.dumps(man), "utf-8")
total = sum(f["size"] for f in files)
print(f"precache: {len(files)} files, {total / 1e6:.1f} MB, version {man['version']}")
