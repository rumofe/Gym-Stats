"""Genera el icono de la app (foto) y el icono pequeño de notificación."""
import sys, os
from PIL import Image, ImageDraw, ImageFilter, ImageStat

src = sys.argv[1]
res = 'android/app/src/main/res'
im = Image.open(src).convert('RGB')
crop = im.crop((0, 0, 236, 236))

# Color de fondo: media del borde superior (fondo gris azulado de la foto)
bg = tuple(int(c) for c in ImageStat.Stat(im.crop((60, 0, 236, 20))).mean)

# Icono clásico (lanzadores viejos): la foto con esquinas redondeadas
dens = {'mdpi': 1, 'hdpi': 1.5, 'xhdpi': 2, 'xxhdpi': 3, 'xxxhdpi': 4}
for d, k in dens.items():
    s = int(48 * k)
    ic = crop.resize((s, s), Image.LANCZOS).convert('RGBA')
    mask = Image.new('L', (s * 4, s * 4), 0)
    ImageDraw.Draw(mask).rounded_rectangle((0, 0, s * 4 - 1, s * 4 - 1), radius=s * 4 // 5, fill=255)
    ic.putalpha(mask.resize((s, s), Image.LANCZOS))
    os.makedirs(f'{res}/mipmap-{d}', exist_ok=True)
    ic.save(f'{res}/mipmap-{d}/ic_launcher.png')
    # redondo
    rmask = Image.new('L', (s * 4, s * 4), 0)
    ImageDraw.Draw(rmask).ellipse((0, 0, s * 4 - 1, s * 4 - 1), fill=255)
    rc = crop.resize((s, s), Image.LANCZOS).convert('RGBA')
    rc.putalpha(rmask.resize((s, s), Image.LANCZOS))
    rc.save(f'{res}/mipmap-{d}/ic_launcher_round.png')

    # Adaptativo: capa delantera de 108dp con la foto a 84dp y bordes
    # difuminados hacia el color de fondo.
    S = int(108 * k)
    inner = int(84 * k)
    fg = Image.new('RGBA', (S, S), (0, 0, 0, 0))
    photo = crop.resize((inner, inner), Image.LANCZOS).convert('RGBA')
    fade = Image.new('L', (inner, inner), 0)
    m = int(inner * 0.06)
    ImageDraw.Draw(fade).rectangle((m, m, inner - m, inner - m), fill=255)
    fade = fade.filter(ImageFilter.GaussianBlur(m))
    photo.putalpha(fade)
    off = (S - inner) // 2
    fg.paste(photo, (off, off), photo)
    os.makedirs(f'{res}/drawable-{d}', exist_ok=True)
    fg.save(f'{res}/drawable-{d}/ic_launcher_foreground.png')

    # Icono de notificación: mancuerna blanca sobre transparente (24dp)
    n = int(24 * k)
    big = n * 8
    ni = Image.new('L', (big, big), 0)
    g = ImageDraw.Draw(ni)
    u = big / 24
    g.rounded_rectangle((7 * u, 11 * u, 17 * u, 13 * u), radius=u * .6, fill=255)  # barra
    for x0 in (3.2, 17.4):
        g.rounded_rectangle((x0 * u, 6 * u, (x0 + 3.4) * u, 18 * u), radius=u, fill=255)
    for x0 in (1, 21):
        g.rounded_rectangle((x0 * u, 9 * u, (x0 + 2) * u, 15 * u), radius=u * .6, fill=255)
    out = Image.new('RGBA', (n, n), (255, 255, 255, 0))
    out.putalpha(ni.resize((n, n), Image.LANCZOS))
    out.save(f'{res}/drawable-{d}/ic_stat_gym.png')

os.makedirs(f'{res}/mipmap-anydpi-v26', exist_ok=True)
for name in ('ic_launcher', 'ic_launcher_round'):
    open(f'{res}/mipmap-anydpi-v26/{name}.xml', 'w').write(
        '<?xml version="1.0" encoding="utf-8"?>\n'
        '<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">\n'
        '    <background android:drawable="@color/ic_launcher_background"/>\n'
        '    <foreground android:drawable="@drawable/ic_launcher_foreground"/>\n'
        '</adaptive-icon>\n')
os.makedirs(f'{res}/values', exist_ok=True)
open(f'{res}/values/ic_launcher_background.xml', 'w').write(
    '<?xml version="1.0" encoding="utf-8"?>\n<resources>\n'
    f'    <color name="ic_launcher_background">#{bg[0]:02X}{bg[1]:02X}{bg[2]:02X}</color>\n'
    '</resources>\n')
# Vista previa de cómo queda en un lanzador (máscara circular)
prev = Image.new('RGBA', (432, 432), bg + (255,))
fg = Image.open(f'{res}/drawable-xxxhdpi/ic_launcher_foreground.png')
prev.alpha_composite(fg)
circle = Image.new('L', (432, 432), 0)
ImageDraw.Draw(circle).ellipse((72, 72, 360, 360), fill=255)
p = Image.new('RGBA', (432, 432), (30, 30, 30, 255))
p.paste(prev, (0, 0), circle)
p.crop((60, 60, 372, 372)).save(sys.argv[2])
print('fondo', bg)
