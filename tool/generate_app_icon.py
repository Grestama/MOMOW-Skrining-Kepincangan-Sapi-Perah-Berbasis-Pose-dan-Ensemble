"""Generate MOMOW Android application icon assets using Pillow."""
import os
from PIL import Image, ImageDraw

os.makedirs("assets/branding", exist_ok=True)


def draw_momo_face(draw: ImageDraw.ImageDraw, size: int, with_background: bool) -> None:
    s = size / 1024.0
    if with_background:
        draw.rectangle([0, 0, size, size], fill="#BDE5A4")
        # Soft meadow hill at bottom
        draw.ellipse(
            [-120 * s, 680 * s, 1144 * s, 1300 * s],
            fill="#387F58",
        )

    cx, cy = 512 * s, 500 * s
    dark = "#23392C"
    cream = "#FFFCF4"
    peach = "#FFD2BE"
    yellow = "#FFDA79"

    # Ears
    draw.rounded_rectangle(
        [170 * s, 325 * s, 320 * s, 425 * s],
        radius=50 * s,
        fill=dark,
    )
    draw.rounded_rectangle(
        [704 * s, 325 * s, 854 * s, 425 * s],
        radius=50 * s,
        fill=dark,
    )

    # Horns
    draw.rounded_rectangle(
        [295 * s, 210 * s, 375 * s, 330 * s],
        radius=38 * s,
        fill=yellow,
        outline=dark,
        width=max(2, int(18 * s)),
    )
    draw.rounded_rectangle(
        [649 * s, 210 * s, 729 * s, 330 * s],
        radius=38 * s,
        fill=yellow,
        outline=dark,
        width=max(2, int(18 * s)),
    )

    # Head base
    head_box = [252 * s, 265 * s, 772 * s, 745 * s]
    draw.rounded_rectangle(
        head_box,
        radius=210 * s,
        fill=cream,
        outline=dark,
        width=max(2, int(22 * s)),
    )

    # Forehead Holstein patch (right top)
    draw.pieslice(
        [490 * s, 270 * s, 765 * s, 510 * s],
        start=215,
        end=35,
        fill=dark,
    )
    draw.ellipse([520 * s, 276 * s, 725 * s, 445 * s], fill=dark)

    # Re-stroke head outline cleanly
    draw.rounded_rectangle(
        head_box,
        radius=210 * s,
        outline=dark,
        width=max(2, int(22 * s)),
    )

    # Eyes
    for ex in (395 * s, 629 * s):
        ey = 472 * s
        r = 34 * s
        draw.ellipse([ex - r, ey - r, ex + r, ey + r], fill=dark)
        draw.ellipse(
            [ex - 16 * s, ey - 18 * s, ex - 2 * s, ey - 4 * s],
            fill="#FFFFFF",
        )

    # Rosy cheeks
    draw.ellipse([305 * s, 520 * s, 380 * s, 565 * s], fill="#FFB3A2")
    draw.ellipse([644 * s, 520 * s, 719 * s, 565 * s], fill="#FFB3A2")

    # Muzzle
    muzzle_box = [312 * s, 540 * s, 712 * s, 765 * s]
    draw.rounded_rectangle(
        muzzle_box,
        radius=110 * s,
        fill=peach,
        outline=dark,
        width=max(2, int(20 * s)),
    )

    # Nostrils
    for nx in (425 * s, 599 * s):
        ny = 620 * s
        nr = 20 * s
        draw.ellipse([nx - nr, ny - nr, nx + nr, ny + nr], fill=dark)

    # Happy smile
    draw.arc(
        [442 * s, 635 * s, 582 * s, 718 * s],
        start=15,
        end=165,
        fill=dark,
        width=max(2, int(18 * s)),
    )


full = Image.new("RGBA", (1024, 1024), (0, 0, 0, 0))
draw_momo_face(ImageDraw.Draw(full), 1024, with_background=True)
full.save("assets/branding/app_icon.png")

fg = Image.new("RGBA", (1024, 1024), (0, 0, 0, 0))
draw_momo_face(ImageDraw.Draw(fg), 1024, with_background=False)
fg.save("assets/branding/app_icon_foreground.png")

print("Generated app_icon.png and app_icon_foreground.png")
