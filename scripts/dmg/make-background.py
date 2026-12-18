"""Draws the DMG window background: an arrow from AgentSignal to Applications, and what to do next.

Run it after changing the text: python3 scripts/dmg/make-background.py (needs Pillow and the Inter font).
It writes background.png and background@2x.png next to this file. settings.py places the icons.
"""
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

HERE = Path(__file__).parent
FONTS = Path("/usr/share/fonts/opentype/inter")   # Linux path; on a Mac, point this at your Inter install
WIDTH, HEIGHT = 640, 420                          # the Finder window, in points; settings.py uses the same size
APP, APPLICATIONS = (170, 140), (470, 140)        # icon centres, as in settings.py
PAPER, TEAL, INK, MUTED, RULE = "#F6F7F9", "#14A08F", "#1F2533", "#5E6573", "#DDE0E5"


def draw(scale):
    image = Image.new("RGB", (WIDTH * scale, HEIGHT * scale), PAPER)
    pen = ImageDraw.Draw(image)
    s = lambda *values: [v * scale for v in values]

    # Arrow between the two icons.
    y = APP[1]
    pen.line(s(APP[0] + 90, y, APPLICATIONS[0] - 96, y), fill=TEAL, width=3 * scale)
    tip = APPLICATIONS[0] - 90
    pen.polygon(s(tip, y, tip - 14, y - 9, tip - 14, y + 9), fill=TEAL)

    title = ImageFont.truetype(str(FONTS / "Inter-SemiBold.otf"), 22 * scale)
    strong = ImageFont.truetype(str(FONTS / "Inter-SemiBold.otf"), 13 * scale)
    body = ImageFont.truetype(str(FONTS / "Inter-Regular.otf"), 13 * scale)
    centre = WIDTH * scale / 2
    pen.text((centre, 270 * scale), "Drag AgentSignal to Applications", font=title, fill=INK, anchor="mm")
    pen.line(s(WIDTH / 2 - 150, 296, WIDTH / 2 + 150, 296), fill=RULE, width=scale)
    pen.text((centre, 318 * scale), "Then open it from Applications", font=strong, fill=INK, anchor="mm")
    pen.text((centre, 338 * scale), "Its icon, a small traffic light, appears in the menu bar.", font=body, fill=MUTED, anchor="mm")
    return image


for scale, name in ((1, "background.png"), (2, "background@2x.png")):
    draw(scale).save(HERE / name, dpi=(72 * scale, 72 * scale))
