"""يولّد كل أصول الهوية من الشعار الأصلي دون تغيير رسمه أو ألوانه.
التشغيل: python infra/scripts/make_branding.py   (يتطلب Pillow)"""
import json, math, shutil
from pathlib import Path
from PIL import Image, ImageChops, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "assets" / "branding"
ICONS = OUT / "generated-icons"
SRC = OUT / "assistant-engineer-logo.jpg"
WHITE = (255, 255, 255)
LANCZOS = Image.Resampling.LANCZOS

src = Image.open(SRC).convert("RGB")
assert src.size == (1024, 1024)

# قص الرمز فقط (دون النص الإنجليزي الذي يصبح غير مقروء في الأيقونات)
mark_rgb = src.crop((230, 90, 790, 750))

def cutout(im):
    """إزالة الخلفية الفاتحة المتصلة بالحواف فقط؛ الأبيض داخل الخطوط الداكنة يبقى."""
    r, g, b = im.split()
    lo = ImageChops.darker(ImageChops.darker(r, g), b)
    hi = ImageChops.lighter(ImageChops.lighter(r, g), b)
    bg = ImageChops.multiply(lo.point(lambda v: 255 if v > 225 else 0),
                             ImageChops.subtract(hi, lo).point(lambda v: 255 if v < 14 else 0))
    pad = Image.new("L", (im.width + 2, im.height + 2), 255)
    pad.paste(bg, (1, 1))
    ImageDraw.floodfill(pad, (0, 0), 128)
    alpha = pad.crop((1, 1, im.width + 1, im.height + 1)).point(lambda v: 0 if v == 128 else 255)
    out = im.convert("RGBA")
    out.putalpha(alpha.filter(ImageFilter.GaussianBlur(0.6)))
    return out

mark = cutout(mark_rgb)
mark = mark.crop(mark.getchannel("A").point(lambda v: 255 if v > 40 else 0).getbbox())

def radius(im):
    """أبعد بكسل مرئي عن مركز الرمز (لضمان منطقة الأمان الدائرية)."""
    cx, cy = im.width / 2, im.height / 2
    a = im.getchannel("A").load()
    return max(math.hypot(x - cx, y - cy)
               for y in range(im.height) for x in range(im.width) if a[x, y] > 40)

R = radius(mark)

def compose(size, safe_diameter_ratio, bg=WHITE):
    """يضع الرمز داخل دائرة قطرها نسبة من حجم اللوحة. bg=None خلفية شفافة."""
    base = 2048
    scale = (base * safe_diameter_ratio / 2) / R
    m = mark.resize((round(mark.width * scale), round(mark.height * scale)), LANCZOS)
    canvas = Image.new("RGBA", (base, base), (0, 0, 0, 0) if bg is None else bg + (255,))
    canvas.alpha_composite(m, ((base - m.width) // 2, (base - m.height) // 2))
    canvas = canvas.resize((size, size), LANCZOS)
    return canvas if bg is None else canvas.convert("RGB")

def save(im, path):
    path.parent.mkdir(parents=True, exist_ok=True)
    im.save(path, **({"quality": 95} if path.suffix in (".jpg", ".webp") else {}))

# 1) الأصل 1024 بالصيغ الثلاث
for ext in ("png", "jpg", "webp"):
    if ext == "jpg":
        shutil.copyfile(SRC, OUT / "original-1024.jpg")  # نسخة مطابقة بايت ببايت
    else:
        save(src, OUT / f"original-1024.{ext}")
# 2) البروفايل الدائري  3) مصدر الأيقونة
profile = compose(1024, 0.90)
save(profile, OUT / "profile-default.jpg"); save(profile, OUT / "profile-default.webp")
circ = profile.convert("RGBA")
m = Image.new("L", (4096, 4096), 0); ImageDraw.Draw(m).ellipse((0, 0, 4095, 4095), fill=255)
circ.putalpha(m.resize((1024, 1024), LANCZOS))
save(circ, OUT / "profile-circle.png")
icon = compose(1024, 0.94)
save(icon, OUT / "app-icon-source.jpg"); save(icon, OUT / "app-icon-source.png")
# 4) الأحجام المطلوبة
for s in (16, 32, 48, 72, 96, 144, 192, 512):
    im = compose(s, 0.96)
    for ext in ("png", "jpg", "webp"):
        save(im, ICONS / "sizes" / f"icon-{s}.{ext}")
# 5) أيقونات الويب القابلة للقص (المنطقة الآمنة 80%)
for s in (192, 512):
    save(compose(s, 0.78), ICONS / "web" / f"maskable-{s}.png")
compose(256, 0.96).save(ICONS / "web" / "favicon.ico", sizes=[(16, 16), (32, 32), (48, 48)])
save(compose(180, 0.90), ICONS / "web" / "apple-touch-icon.png")
# 6) أندرويد: لوحة 108dp والدائرة الآمنة 66dp
res = ICONS / "android" / "res"
for name, k in {"mdpi": 1, "hdpi": 1.5, "xhdpi": 2, "xxhdpi": 3, "xxxhdpi": 4}.items():
    d = res / f"mipmap-{name}"
    save(compose(round(108 * k), 64 / 108, None), d / "ic_launcher_foreground.png")
    legacy = compose(round(48 * k), 0.90)
    save(legacy, d / "ic_launcher.png"); save(legacy, d / "ic_launcher_round.png")
xml = ('<?xml version="1.0" encoding="utf-8"?>\n<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">\n'
       '    <background android:drawable="@color/ic_launcher_background"/>\n'
       '    <foreground android:drawable="@mipmap/ic_launcher_foreground"/>\n</adaptive-icon>\n')
(res / "mipmap-anydpi-v26").mkdir(parents=True, exist_ok=True)
for n in ("ic_launcher", "ic_launcher_round"):
    (res / "mipmap-anydpi-v26" / f"{n}.xml").write_text(xml, encoding="utf-8")
(res / "values").mkdir(exist_ok=True)
(res / "values" / "ic_launcher_background.xml").write_text(
    '<resources><color name="ic_launcher_background">#FFFFFF</color></resources>\n', encoding="utf-8")
# 7) iOS (بلا شفافية، والنظام يقص الزوايا)
ios = ICONS / "ios" / "AppIcon.appiconset"
images = []
for idiom, pt, scales in [("iphone", 20, (2, 3)), ("iphone", 29, (2, 3)), ("iphone", 40, (2, 3)),
                          ("iphone", 60, (2, 3)), ("ipad", 20, (1, 2)), ("ipad", 29, (1, 2)),
                          ("ipad", 40, (1, 2)), ("ipad", 76, (1, 2)), ("ipad", 83.5, (2,)),
                          ("ios-marketing", 1024, (1,))]:
    for sc in scales:
        px = round(pt * sc); fn = f"icon-{px}.png"
        save(compose(px, 0.90), ios / fn)
        images.append({"idiom": idiom, "size": f"{pt}x{pt}", "scale": f"{sc}x", "filename": fn})
(ios / "Contents.json").write_text(json.dumps({"images": images, "info": {"version": 1, "author": "xcode"}}, indent=2))
# 8) شاشة البداية و Open Graph (الشعار الكامل مع النص)
full = cutout(src.crop((120, 80, 910, 880)))
full = full.crop(full.getchannel("A").point(lambda v: 255 if v > 40 else 0).getbbox())
def banner(w, h, ratio):
    c = Image.new("RGBA", (w, h), WHITE + (255,))
    k = min(w * ratio / full.width, h * ratio / full.height)
    f = full.resize((round(full.width * k), round(full.height * k)), LANCZOS)
    c.alpha_composite(f, ((w - f.width) // 2, (h - f.height) // 2))
    return c.convert("RGB")
save(banner(1242, 2688, 0.65), OUT / "splash.png")
save(banner(1200, 630, 0.86), OUT / "og-image.jpg")
save(compose(1152, 0.62, None), OUT / "splash-android12.png")
save(profile, OUT / "community-official-avatar.png")

# توزيع النسخ على التطبيقات
for dst in (ROOT / "apps/mobile_flutter/assets/branding", ROOT / "apps/web/branding"):
    dst.mkdir(parents=True, exist_ok=True)
    for n in ("assistant-engineer-logo.jpg", "profile-default.jpg", "splash.png", "og-image.jpg"):
        shutil.copyfile(OUT / n, dst / n)
    for n in ("favicon.ico", "apple-touch-icon.png", "maskable-192.png", "maskable-512.png"):
        shutil.copyfile(ICONS / "web" / n, dst / n)
    for s in (192, 512):
        shutil.copyfile(ICONS / "sizes" / f"icon-{s}.png", dst / f"icon-{s}.png")
print("OK mark", mark.size)
