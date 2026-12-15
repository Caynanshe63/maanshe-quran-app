"""Render tool/app_icon.svg into every icon the app uses (web, Android, iOS).
Needs: pip install playwright, and Google Chrome.   python tool/gen_icons.py"""
import re
from pathlib import Path
from playwright.sync_api import sync_playwright

ROOT = Path(__file__).resolve().parent.parent
SVG = (ROOT / "tool/app_icon.svg").read_text("utf-8")
out = {}
for n in (192, 512):
    out[f"web/icons/Icon-{n}.png"] = out[f"web/icons/Icon-maskable-{n}.png"] = n
out["web/icons/apple-touch-icon.png"] = 180
out["web/favicon.png"] = 48
out["assets/icons/icon-512.png"] = 512
for d, n in dict(mdpi=48, hdpi=72, xhdpi=96, xxhdpi=144, xxxhdpi=192).items():
    out[f"android/app/src/main/res/mipmap-{d}/ic_launcher.png"] = n
for p in (ROOT / "ios/Runner/Assets.xcassets/AppIcon.appiconset").glob("*.png"):
    m = re.search(r"-([\d.]+)x[\d.]+@(\d)x", p.name)
    out[p.relative_to(ROOT).as_posix()] = round(float(m[1]) * int(m[2]))
with sync_playwright() as pw:
    b = pw.chromium.launch(channel="chrome")
    for rel, n in out.items():
        pg = b.new_page(viewport={"width": n, "height": n})
        pg.set_content(f"<style>body{{margin:0}}svg{{display:block;width:{n}px;height:{n}px}}</style>{SVG}")
        pg.screenshot(path=str(ROOT / rel)); pg.close()
    # Android 8+: the book alone, small enough for every launcher's mask
    # (the background is drawable/ic_launcher_background.xml).
    book = SVG.replace('<rect width="1024" height="1024" fill="url(#bg)"/>',
                       '<g transform="translate(512 512) scale(.73) translate(-511 -512)">')
    assert book != SVG
    book = book.replace("</svg>", "</g></svg>")
    for d, n in dict(mdpi=108, hdpi=162, xhdpi=216, xxhdpi=324, xxxhdpi=432).items():
        pg = b.new_page(viewport={"width": n, "height": n})
        pg.set_content(f"<style>body{{margin:0}}svg{{display:block;width:{n}px;height:{n}px}}</style>{book}")
        pg.screenshot(path=str(ROOT / f"android/app/src/main/res/mipmap-{d}/ic_launcher_foreground.png"),
                      omit_background=True)
        pg.close()
    b.close()
print(len(out), "icons")
