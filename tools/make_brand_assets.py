#!/usr/bin/env python3
"""
يولّد أصول الهوية البصرية لتطبيق «الدُّرَر الفريدة» من صورة الأيقونة الأصلية.

الاستخدام:
    python3 tools/make_brand_assets.py <صورة الأيقونات الأصلية.png>

• تُستخرج الرسمة (النجمة والمصحف والصدفة) من الأيقونة اليسرى (بدون نص) بخلفية شفافة.
• يُكتب اسم التطبيق بخط «أميري» بتشكيل صحيح: «الدُّرَر الفريدة» — لا يُؤخذ أي نص من الصورة،
  لأن النص المولَّد في الصورة الأصلية فيه علامات تشكيل خاطئة.
يتطلب Pillow مع دعم raqm لتشكيل الحروف العربية.
"""
import math
import os
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFont, features

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
IMG = os.path.join(ROOT, "assets", "images")
STORE = os.path.join(ROOT, "store")
FONTS = os.path.join(ROOT, "assets", "fonts")

NAME_AR = "الدُّرَر الفريدة"
NAME_EN = "Al-Durar Al-Faridah"
TAGLINE_AR = "القرآن الكريم • الأذكار • الحديث"
TAGLINE_EN = "Quran • Azkar • Hadith"

EMERALD = (10, 77, 60)        # #0A4D3C
DEEP = (6, 55, 41)            # #063729
MID = (13, 92, 70)            # #0D5C46
GOLD = (201, 162, 75)
GOLD_SOFT = (231, 211, 161)
GREEN_INK = (10, 63, 53)

# موضع الأيقونة اليسرى (بلا نص) في الصورة الأصلية 1024×1024
ICON_BOX = (68, 285, 487, 692)


def box_blur(x, r):
    p = np.pad(x, ((r + 1, r), (r + 1, r)), mode="edge")
    c = p.cumsum(0).cumsum(1)
    k = 2 * r + 1
    return (c[k:, k:] - c[:-k, k:] - c[k:, :-k] + c[:-k, :-k]) / (k * k)


def extract_art(icon: Image.Image) -> Image.Image:
    """يفصل الرسمة الذهبية عن الخلفية الخضراء (ألفا محسوبة من الفرق عن الخلفية المحلية)."""
    a = np.asarray(icon.convert("RGB")).astype(float)
    R, G, B = a[..., 0], a[..., 1], a[..., 2]
    bgmask = ((G > R + 18) & (R < 60)).astype(float)
    den = box_blur(bgmask, 25)
    bg = np.stack([box_blur(a[..., c] * bgmask, 25) / np.maximum(den, 1e-3) for c in range(3)], -1)
    bg = np.where((den < 0.05)[..., None], np.array([12, 54, 42.0]), bg)
    alpha = np.clip((R - bg[..., 0] - 12) / 70.0, 0, 1)
    alpha = np.maximum(alpha, np.clip((B - bg[..., 2] - 25) / 80.0, 0, 1))
    m = Image.new("L", icon.size, 0)
    ImageDraw.Draw(m).rounded_rectangle([10, 10, icon.size[0] - 11, icon.size[1] - 11], radius=58, fill=255)
    alpha = alpha * (np.asarray(m) / 255.0)
    al = alpha[..., None]
    fg = np.clip((a - (1 - al) * bg) / np.maximum(al, 1e-3), 0, 255)
    art = Image.fromarray(np.dstack([fg, alpha * 255]).astype(np.uint8), "RGBA")
    return art.crop(art.getchannel("A").point(lambda v: 255 if v > 20 else 0).getbbox())


def fit(img: Image.Image, w: int, h: int) -> Image.Image:
    s = min(w / img.width, h / img.height)
    return img.resize((max(1, round(img.width * s)), max(1, round(img.height * s))), Image.LANCZOS)


def radial_bg(w, h, inner=MID, outer=DEEP):
    y, x = np.mgrid[0:h, 0:w]
    d = np.sqrt(((x - w / 2) / (w / 2)) ** 2 + ((y - h / 2) / (h / 2)) ** 2) / math.sqrt(2)
    d = np.clip(d, 0, 1)[..., None]
    rgb = np.array(inner) * (1 - d) + np.array(outer) * d
    return Image.fromarray(np.dstack([rgb, np.full((h, w), 255)]).astype(np.uint8), "RGBA")


def pattern(img: Image.Image, color, cell=90, width=2):
    """زخرفة خفيفة: تُرسم على طبقة مستقلة ثم تُدمج بشفافيتها."""
    layer = Image.new("RGBA", img.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    r = cell * 0.34
    for row, y in enumerate(range(0, img.height + cell, cell)):
        shift = cell / 2 if row % 2 else 0
        for x in range(-cell, img.width + cell, cell):
            cx, cy = x + shift, y
            for k in (0, math.pi / 4):
                pts = [(cx + r * math.cos(k + i * math.pi / 2), cy + r * math.sin(k + i * math.pi / 2)) for i in range(4)]
                d.polygon(pts, outline=color, width=width)
    img.alpha_composite(layer)


def text_img(text, font_path, size, color, rtl=True):
    f = ImageFont.truetype(font_path, size, layout_engine=ImageFont.Layout.RAQM)
    kw = {"direction": "rtl", "language": "ar"} if rtl else {}
    l, t, r, b = f.getbbox(text, **kw)
    im = Image.new("RGBA", (r - l + 20, b - t + 20), (0, 0, 0, 0))
    ImageDraw.Draw(im).text((10 - l, 10 - t), text, font=f, fill=color, **kw)
    return im.crop(im.getchannel("A").getbbox())


def paste_center(base, img, cx, cy):
    base.alpha_composite(img, (round(cx - img.width / 2), round(cy - img.height / 2)))


def main():
    if not features.check("raqm"):
        sys.exit("يلزم Pillow بدعم raqm")
    src = Image.open(sys.argv[1]).convert("RGB")
    icon = src.crop(ICON_BOX)
    art = extract_art(icon)
    os.makedirs(STORE, exist_ok=True)
    amiri = os.path.join(FONTS, "Amiri-Bold.ttf")
    cairo = os.path.join(FONTS, "Cairo-SemiBold.ttf")

    # 1) الرسمة الشفافة للاستخدام داخل التطبيق
    fit(art, 480, 480).save(os.path.join(IMG, "brand_art.png"), optimize=True)

    # 2) أيقونة التطبيق 1024 (مربعة، بلا شفافية — أندرويد القديم و iOS والمتجر)
    ic = radial_bg(1024, 1024, inner=(15, 102, 80), outer=EMERALD)
    pattern(ic, (201, 162, 75, 34), cell=110, width=2)
    paste_center(ic, fit(art, 860, 860), 512, 512)
    ic.convert("RGB").save(os.path.join(IMG, "app_icon.png"), optimize=True)
    ic.convert("RGB").resize((192, 192), Image.LANCZOS).save(os.path.join(IMG, "app_icon_small.png"), optimize=True)
    ic.convert("RGB").resize((512, 512), Image.LANCZOS).save(os.path.join(STORE, "play_icon_512.png"))
    ic.convert("RGB").save(os.path.join(STORE, "appstore_icon_1024.png"))

    # 3) واجهة الأيقونة المتكيفة لأندرويد (خلفيتها #0A4D3C في الإعدادات)
    fg = Image.new("RGBA", (1024, 1024), (0, 0, 0, 0))
    paste_center(fg, fit(art, 900, 900), 512, 512)
    fg.save(os.path.join(IMG, "app_icon_foreground.png"), optimize=True)

    # 4) صور شاشة البداية الأصلية (قبل تشغيل Flutter)
    sp = Image.new("RGBA", (768, 768), (0, 0, 0, 0))
    paste_center(sp, fit(art, 700, 700), 384, 384)
    sp.save(os.path.join(IMG, "splash_native.png"), optimize=True)
    s12 = Image.new("RGBA", (1152, 1152), (0, 0, 0, 0))
    paste_center(s12, fit(art, 640, 640), 576, 576)
    s12.save(os.path.join(IMG, "splash_android12.png"), optimize=True)

    # 5) الشعار الرأسي (الرسمة + الاسم + السطر التعريفي) — ذهبي على شفاف
    name = text_img(NAME_AR, amiri, 190, GOLD)
    tag = text_img(TAGLINE_AR, cairo, 70, GOLD_SOFT)
    a2 = fit(art, 760, 760)
    W = max(a2.width, name.width, tag.width) + 80
    H = a2.height + name.height + tag.height + 160
    v = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    paste_center(v, a2, W / 2, 20 + a2.height / 2)
    paste_center(v, name, W / 2, a2.height + 70 + name.height / 2)
    paste_center(v, tag, W / 2, a2.height + name.height + 120 + tag.height / 2)
    v.save(os.path.join(IMG, "splash_logo.png"), optimize=True)

    # 6) الشعار الأفقي للشريط العلوي: نسخة للخلفيات الفاتحة وأخرى للداكنة
    tile = radial_bg(420, 420, inner=(15, 102, 80), outer=EMERALD)
    paste_center(tile, fit(art, 380, 380), 210, 210)
    mask = Image.new("L", tile.size, 0)
    ImageDraw.Draw(mask).rounded_rectangle([0, 0, 419, 419], radius=90, fill=255)
    tile.putalpha(mask)
    tile = tile.resize((200, 200), Image.LANCZOS)
    for fname, color in (("header_logo.png", GREEN_INK), ("header_logo_dark.png", GOLD)):
        t = text_img(NAME_AR, amiri, 120, color)
        W, H = tile.width + 30 + t.width, max(tile.height, t.height)
        h = Image.new("RGBA", (W, H), (0, 0, 0, 0))
        h.alpha_composite(tile, (W - tile.width, (H - tile.height) // 2))   # الأيقونة يميناً (RTL)
        h.alpha_composite(t, (0, (H - t.height) // 2))
        h.save(os.path.join(IMG, fname), optimize=True)

    # 7) صورة الغلاف لمتجر Google Play (1024×500)
    fgx = radial_bg(1024, 500, inner=MID, outer=DEEP)
    pattern(fgx, (201, 162, 75, 34), cell=80, width=2)
    paste_center(fgx, fit(art, 380, 380), 1024 - 215, 250)
    n2 = text_img(NAME_AR, amiri, 104, GOLD)
    t2 = text_img(TAGLINE_AR, cairo, 38, GOLD_SOFT)
    e2 = text_img(TAGLINE_EN, cairo, 30, (255, 255, 255, 210), rtl=False)
    cx = 330
    paste_center(fgx, n2, cx, 185)
    paste_center(fgx, t2, cx, 300)
    paste_center(fgx, e2, cx, 360)
    fgx.convert("RGB").save(os.path.join(STORE, "play_feature_graphic_1024x500.png"))

    print("تم توليد أصول الهوية في assets/images و store/")


if __name__ == "__main__":
    main()
