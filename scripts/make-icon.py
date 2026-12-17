# Draws Resources/AppIcon.png (1024 px): a traffic light. Red is a session that needs you,
# amber one that's working, green one that's finished.
# Run from the repo root: python3 scripts/make-icon.py (needs Pillow). build-app.sh turns it into AppIcon.icns.
from PIL import Image, ImageDraw, ImageFilter
S = 2048

def rr(box, r):
    m = Image.new('L', (S, S), 0)
    ImageDraw.Draw(m).rounded_rectangle(box, r, fill=255)
    return m

# Body on the macOS icon grid: 824/1024 of the canvas.
pad = int(S * 100 / 1024); box = (pad, pad, S - pad, S - pad); rad = int(S * 185 / 1024)
shadow = Image.new('RGBA', (S, S), (0, 0, 0, 0))
shadow.putalpha(rr((pad, pad + 30, S - pad, S - pad + 30), rad).filter(ImageFilter.GaussianBlur(40)).point(lambda v: int(v * 0.45)))

# Dark blue gradient background.
bg = Image.new('RGBA', (S, S))
d = ImageDraw.Draw(bg)
top, bot = (46, 54, 74), (20, 24, 36)
for y in range(S):
    t = y / S
    d.line([(0, y), (S, y)], fill=tuple(int(top[i] * (1 - t) + bot[i] * t) for i in range(3)) + (255,))
img = Image.new('RGBA', (S, S), (0, 0, 0, 0))
img.paste(bg, (0, 0), rr(box, rad))
edge = Image.new('RGBA', (S, S), (0, 0, 0, 0))
ImageDraw.Draw(edge).rounded_rectangle(box, rad, outline=(255, 255, 255, 40), width=6)
img = Image.alpha_composite(img, edge)

# The light's housing: a tall rounded box with a soft shadow.
hw, hh = 620, 1460
hx, hy = (S - hw) // 2, (S - hh) // 2 + 20
house_shadow = Image.new('RGBA', (S, S), (0, 0, 0, 0))
house_shadow.putalpha(rr((hx, hy + 40, hx + hw, hy + hh + 40), 230).filter(ImageFilter.GaussianBlur(45)).point(lambda v: int(v * 0.55)))
img = Image.alpha_composite(img, house_shadow)
d = ImageDraw.Draw(img)
d.rounded_rectangle((hx, hy, hx + hw, hy + hh), 230, fill=(12, 14, 20))
edge = Image.new('RGBA', (S, S), (0, 0, 0, 0))
ImageDraw.Draw(edge).rounded_rectangle((hx, hy, hx + hw, hy + hh), 230, outline=(255, 255, 255, 30), width=8)
img = Image.alpha_composite(img, edge)

# Three lamps, each with a glow around it.
lamp_r = 190
centres = [hy + hh * f for f in (0.2, 0.5, 0.8)]
colours = [(255, 82, 82), (255, 186, 56), (52, 211, 120)]
glow = Image.new('RGBA', (S, S), (0, 0, 0, 0))
gd = ImageDraw.Draw(glow)
for cy, col in zip(centres, colours):
    gd.ellipse((S / 2 - lamp_r - 70, cy - lamp_r - 70, S / 2 + lamp_r + 70, cy + lamp_r + 70), fill=col + (150,))
img = Image.alpha_composite(img, glow.filter(ImageFilter.GaussianBlur(60)))
d = ImageDraw.Draw(img)
shine = Image.new('RGBA', (S, S), (0, 0, 0, 0))
sd = ImageDraw.Draw(shine)
for cy, col in zip(centres, colours):
    d.ellipse((S / 2 - lamp_r, cy - lamp_r, S / 2 + lamp_r, cy + lamp_r), fill=col)
    # A highlight in the top left of each lamp, like glass.
    sd.ellipse((S / 2 - lamp_r * 0.6, cy - lamp_r * 0.7, S / 2 - lamp_r * 0.05, cy - lamp_r * 0.25), fill=(255, 255, 255, 90))
img = Image.alpha_composite(img, shine)

# Keep everything inside the body, then add the body's shadow underneath.
inner = Image.new('RGBA', (S, S), (0, 0, 0, 0))
inner.paste(img, (0, 0), rr(box, rad))
out = Image.alpha_composite(shadow, inner)
out.resize((1024, 1024), Image.LANCZOS).save('Resources/AppIcon.png')
