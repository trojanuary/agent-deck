# Draws Resources/AppIcon.png (1024 px): a deck of agent cards, the front one a terminal, with a
# traffic light standing beside it. Red is a session that needs you, amber one that's working,
# green one that's finished.
# Run from the repo root: python3 scripts/make-icon.py (needs Pillow). build-app.sh turns it into AppIcon.icns.
from PIL import Image, ImageDraw, ImageFilter
S = 2048
INK = (30, 36, 52)
LAMPS = [(255, 82, 82), (255, 186, 56), (52, 211, 120)]

def rr(box, r, size=(S, S)):
    m = Image.new('L', size, 0)
    ImageDraw.Draw(m).rounded_rectangle(box, r, fill=255)
    return m

def shadow(size, box, r, blur, strength):
    s = Image.new('RGBA', size, (0, 0, 0, 0))
    s.putalpha(rr(box, r, size).filter(ImageFilter.GaussianBlur(blur)).point(lambda v: int(v * strength)))
    return s

# Body on the macOS icon grid: 824/1024 of the canvas, with a dark blue gradient.
pad = int(S * 100 / 1024); box = (pad, pad, S - pad, S - pad); rad = int(S * 185 / 1024)
body_shadow = shadow((S, S), (pad, pad + 30, S - pad, S - pad + 30), rad, 40, 0.45)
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

# The cards: two coloured ones fanned behind a white terminal.
def card(angle, colour, terminal):
    w, h = 980, 1240
    c = Image.alpha_composite(Image.new('RGBA', (w + 200, h + 200), (0, 0, 0, 0)),
                              shadow((w + 200, h + 200), (100, 130, 100 + w, 130 + h), 110, 35, 0.5))
    cd = ImageDraw.Draw(c)
    cd.rounded_rectangle((100, 100, 100 + w, 100 + h), 110, fill=colour)
    if terminal:
        x0, y0 = 100, 100
        for i in range(3):  # window buttons, grey so the traffic light stands out
            cx = x0 + 130 + i * 95
            cd.ellipse((cx - 28, y0 + 82, cx + 28, y0 + 138), fill=(205, 210, 220))
        cd.line((x0, y0 + 220, x0 + w, y0 + 220), fill=(220, 224, 232), width=6)
        # The prompt: a rounded > and an underscore cursor.
        lw, k = 74, 1.05
        px, py = x0 + 150, y0 + 430
        points = [(px, py), (px + 170 * k, py + 150 * k), (px, py + 300 * k)]
        cd.line(points[:2], fill=INK, width=lw)
        cd.line(points[1:], fill=INK, width=lw)
        for x, y in points:
            cd.ellipse((x - lw / 2, y - lw / 2, x + lw / 2, y + lw / 2), fill=INK)
        cd.rounded_rectangle((px + 290 * k, py + 260 * k, px + 560 * k, py + 330 * k), 37, fill=INK)
        for i, length in enumerate([360, 280, 420]):  # output lines
            yy = y0 + 900 + i * 110
            cd.rounded_rectangle((x0 + 150, yy + 10, x0 + 150 + length, yy + 50), 20, fill=(214, 219, 229))
    return c.rotate(angle, resample=Image.BICUBIC, expand=True)

cx, cy = S // 2, S // 2 + 30
for angle, colour, dx, dy, terminal in [(14, (124, 92, 255), 150, -20, False),
                                        (6, (20, 184, 166), 70, -10, False),
                                        (-4, (248, 249, 252), -20, 10, True)]:
    c = card(angle, colour + (255,), terminal)
    img.alpha_composite(c, (cx - c.width // 2 + dx, cy - c.height // 2 + dy))

# The traffic light, standing in front of the cards' right edge.
house = (1330, 560, 1700, 1560)
img = Image.alpha_composite(img, shadow((S, S), (house[0], house[1] + 40, house[2], house[3] + 40), 185, 45, 0.55))
ImageDraw.Draw(img).rounded_rectangle(house, 185, fill=(12, 14, 20))
edge = Image.new('RGBA', (S, S), (0, 0, 0, 0))
ImageDraw.Draw(edge).rounded_rectangle(house, 185, outline=(255, 255, 255, 30), width=8)
img = Image.alpha_composite(img, edge)

# Three lamps, each with a glow and a glassy highlight.
r = 120
lx = (house[0] + house[2]) / 2
centres = [house[1] + (house[3] - house[1]) * f for f in (0.19, 0.5, 0.81)]
glow = Image.new('RGBA', (S, S), (0, 0, 0, 0))
gd = ImageDraw.Draw(glow)
for y, colour in zip(centres, LAMPS):
    gd.ellipse((lx - r - 45, y - r - 45, lx + r + 45, y + r + 45), fill=colour + (150,))
img = Image.alpha_composite(img, glow.filter(ImageFilter.GaussianBlur(38)))
d = ImageDraw.Draw(img)
shine = Image.new('RGBA', (S, S), (0, 0, 0, 0))
sd = ImageDraw.Draw(shine)
for y, colour in zip(centres, LAMPS):
    d.ellipse((lx - r, y - r, lx + r, y + r), fill=colour)
    sd.ellipse((lx - r * 0.6, y - r * 0.7, lx - r * 0.05, y - r * 0.25), fill=(255, 255, 255, 90))
img = Image.alpha_composite(img, shine)

# Keep everything inside the body, then add the body's shadow underneath.
inner = Image.new('RGBA', (S, S), (0, 0, 0, 0))
inner.paste(img, (0, 0), rr(box, rad))
out = Image.alpha_composite(body_shadow, inner)
out.resize((1024, 1024), Image.LANCZOS).save('Resources/AppIcon.png')
