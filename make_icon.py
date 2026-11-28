#!/usr/bin/env python3
"""Generate icon.png and icon.ico for MAME-AO (arcade joystick and buttons)."""
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter

S = 1024


def draw_icon() -> Image.Image:
    img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    p = int(S * 0.06)
    d.rounded_rectangle([p, p, S - p, S - p], radius=int(S * 0.19), fill=(24, 18, 48, 255))
    # control panel
    d.polygon([(140, 600), (884, 600), (940, 860), (84, 860)], fill=(52, 40, 96, 255))
    d.rectangle([84, 860, 940, 900], fill=(36, 28, 70, 255))
    # joystick: base, shaft, ball
    d.ellipse([200, 640, 420, 720], fill=(20, 20, 24, 255))
    d.rounded_rectangle([290, 330, 330, 690], radius=18, fill=(190, 190, 200, 255))
    glow = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    g = ImageDraw.Draw(glow)
    g.ellipse([210, 200, 410, 400], fill=(240, 50, 70, 255))
    for i, (x, y, c) in enumerate([(540, 620, (60, 200, 255)), (680, 600, (255, 210, 50)), (820, 620, (90, 230, 120)),
                                   (600, 720, (255, 120, 200)), (740, 710, (255, 150, 40))]):
        g.ellipse([x - 52, y - 34, x + 52, y + 34], fill=c + (255,))
    img.alpha_composite(glow.filter(ImageFilter.GaussianBlur(16)))
    img.alpha_composite(glow)
    d = ImageDraw.Draw(img)
    d.ellipse([255, 235, 315, 285], fill=(255, 170, 180, 200))  # highlight on the ball
    return img


if __name__ == "__main__":
    here = Path(__file__).resolve().parent
    big = draw_icon()
    big.resize((256, 256), Image.LANCZOS).save(here / "icon.png")
    big.save(here / "icon.ico", sizes=[(s, s) for s in (16, 24, 32, 48, 64, 128, 256)])
    print("wrote icon.png, icon.ico")
