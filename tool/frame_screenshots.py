"""Composite real Flutter screenshots into Figma-style Android smartphone frames."""
import os
import shutil
from PIL import Image, ImageDraw, ImageFilter, ImageFont

RAW_DIR = os.path.join("build", "doc_raw")
OUT_DIR = "dokumentasi"
os.makedirs(OUT_DIR, exist_ok=True)

FONT_EXTRABOLD = ImageFont.truetype("assets/fonts/PlusJakartaSans-ExtraBold.ttf", 58)
FONT_BOLD = ImageFont.truetype("assets/fonts/PlusJakartaSans-Bold.ttf", 34)
FONT_BADGE = ImageFont.truetype("assets/fonts/PlusJakartaSans-Bold.ttf", 28)
FONT_SUB = ImageFont.truetype("assets/fonts/PlusJakartaSans-Medium.ttf", 32)
FONT_CLOCK = ImageFont.truetype("assets/fonts/PlusJakartaSans-Bold.ttf", 34)
FONT_OVERVIEW_TITLE = ImageFont.truetype("assets/fonts/PlusJakartaSans-ExtraBold.ttf", 76)
FONT_OVERVIEW_SUB = ImageFont.truetype("assets/fonts/PlusJakartaSans-Medium.ttf", 38)
FONT_TILE_LABEL = ImageFont.truetype("assets/fonts/PlusJakartaSans-Bold.ttf", 34)

# Metadata per screen: (badge, Indonesian title, subtitle, pastel accent hex)
SCREENS = [
    ("01_splash_screen.png", "LAYAR 01", "Splash Screen", "Identitas awal MOMOW dengan maskot Momo", "#BDE5A4"),
    ("02a_onboarding_1.png", "LAYAR 02A", "Onboarding — Langkah 1", "Kenali kesehatan sapi lebih awal", "#BDE5A4"),
    ("02b_onboarding_2.png", "LAYAR 02B", "Onboarding — Langkah 2", "Cukup rekam langkah sapimu", "#B9DEFA"),
    ("02c_onboarding_3.png", "LAYAR 02C", "Onboarding — Langkah 3", "Rawat lebih cepat, ternak lebih sehat", "#FFDA79"),
    ("03_beranda_home.png", "LAYAR 03", "Beranda Utama", "Ringkasan ternak & aksi cepat pemeriksaan", "#BDE5A4"),
    ("04a_daftar_ternak.png", "LAYAR 04A", "Manajemen Ternak", "Daftar sapi, pencarian & status terakhir", "#B9DEFA"),
    ("04b_tambah_ternak.png", "LAYAR 04B", "Tambah / Ubah Data Sapi", "Form pendaftaran ternak yang ringkas", "#B9DEFA"),
    ("05_pilih_sapi.png", "LAYAR 05", "Pilih Sapi", "Pilih ternak sebelum mulai pemeriksaan", "#FFDA79"),
    ("06_panduan_rekam.png", "LAYAR 06", "Panduan Rekam Langkah", "Tutorial posisi kamera Benar vs Kurang Tepat", "#FFD2BE"),
    ("07a_kamera_pemeriksaan.png", "LAYAR 07A", "Kamera Pemeriksaan", "Panduan bingkai tubuh sapi, galeri & demo", "#BDE5A4"),
    ("07b_mode_demonstrasi.png", "LAYAR 07B", "Mode Demonstrasi Riset", "Pilihan 6 lintasan langkah nyata dari riset", "#DCD4F8"),
    ("08_memproses_pemeriksaan.png", "LAYAR 08", "Memproses Pemeriksaan", "Animasi Momo berjalan sesuai tahap nyata", "#BDE5A4"),
    ("09a_hasil_normal.png", "LAYAR 09A", "Hasil — Langkah Normal", "Tidak terlihat indikasi kepincangan", "#BDE5A4"),
    ("09b_hasil_indikasi.png", "LAYAR 09B", "Hasil — Ada Indikasi", "Sorotan bagian gerak & langkah lanjut aman", "#FFD2BE"),
    ("10_riwayat_pemeriksaan.png", "LAYAR 10", "Riwayat Pemeriksaan", "Linimasa hasil pemeriksaan & filter status", "#DCD4F8"),
    ("11_profil_kesehatan_sapi.png", "LAYAR 11", "Profil Kesehatan Sapi", "Perkembangan hasil pemeriksaan tiap sapi", "#BDE5A4"),
    ("12a_edukasi_moocare.png", "LAYAR 12A", "Edukasi MooCare", "5 panduan perawatan kaki, kuku & kandang", "#FFDA79"),
    ("12b_detail_artikel_moocare.png", "LAYAR 12B", "Detail Artikel MooCare", "Bacaan singkat offline & tips praktis", "#FFD2BE"),
    ("13_profil_pengaturan.png", "LAYAR 13", "Profil & Pengaturan", "Profil peternak, privasi & reset data lokal", "#B9DEFA"),
]


def hex_rgba(hex_color: str, alpha: int = 255) -> tuple[int, int, int, int]:
    h = hex_color.lstrip("#")
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), alpha)


def draw_status_bar_overlay(draw: ImageDraw.ImageDraw, sx: int, sy: int, sw: int, dark_bg: bool) -> None:
    fg = (255, 255, 255, 240) if dark_bg else (35, 57, 44, 240)
    # Time on left
    draw.text((sx + 74, sy + 36), "09:41", font=FONT_CLOCK, fill=fg)
    # Center punch-hole camera
    cam_cx = sx + sw // 2
    cam_cy = sy + 54
    draw.ellipse([cam_cx - 21, cam_cy - 21, cam_cx + 21, cam_cy + 21], fill=(22, 26, 24, 255))
    draw.ellipse([cam_cx - 8, cam_cy - 8, cam_cx + 8, cam_cy + 8], fill=(42, 58, 72, 255))

    # Signal bars on right
    rx = sx + sw - 185
    by = sy + 64
    for i, h in enumerate([10, 15, 20, 26]):
        bx = rx + i * 11
        draw.rounded_rectangle([bx, by - h, bx + 7, by], radius=2, fill=fg)

    # Wi-Fi dot + arcs (simplified crisp bars)
    wx = rx + 58
    draw.ellipse([wx - 4, by - 7, wx + 4, by], fill=fg)
    draw.arc([wx - 13, by - 19, wx + 13, by + 3], start=220, end=320, fill=fg, width=4)
    draw.arc([wx - 21, by - 28, wx + 21, by + 10], start=220, end=320, fill=fg, width=4)

    # Battery icon
    bat_x = rx + 92
    draw.rounded_rectangle([bat_x, by - 24, bat_x + 44, by], radius=6, outline=fg, width=3)
    draw.rectangle([bat_x + 45, by - 16, bat_x + 49, by - 8], fill=fg)
    draw.rounded_rectangle([bat_x + 5, by - 19, bat_x + 36, by - 5], radius=3, fill=fg)


def build_phone_mockup(raw_path: str, dark_status_bar: bool = False) -> Image.Image:
    """Renders just the standalone Figma Android phone mockup (transparent canvas)."""
    screen = Image.open(raw_path).convert("RGBA")
    sw, sh = screen.size  # 1170 x 2532

    bezel = 34
    outer_w = sw + bezel * 2
    outer_h = sh + bezel * 2
    pad = 80
    canvas_w = outer_w + pad * 2
    canvas_h = outer_h + pad * 2

    # Multi-layer soft Figma shadow
    shadow_layer = Image.new("RGBA", (canvas_w, canvas_h), (0, 0, 0, 0))
    sdraw = ImageDraw.Draw(shadow_layer)
    sdraw.rounded_rectangle(
        [pad, pad + 28, pad + outer_w, pad + outer_h + 28],
        radius=126,
        fill=(24, 38, 30, 62),
    )
    shadow_layer = shadow_layer.filter(ImageFilter.GaussianBlur(34))

    phone = Image.new("RGBA", (canvas_w, canvas_h), (0, 0, 0, 0))
    phone = Image.alpha_composite(phone, shadow_layer)
    draw = ImageDraw.Draw(phone)

    # Hardware side buttons (right: power & volume)
    bx = pad + outer_w - 4
    draw.rounded_rectangle([bx, pad + 420, bx + 12, pad + 560], radius=5, fill=(44, 52, 48, 255))
    draw.rounded_rectangle([bx, pad + 610, bx + 12, pad + 810], radius=5, fill=(44, 52, 48, 255))

    # Outer metallic rim + dark graphite chassis
    draw.rounded_rectangle(
        [pad, pad, pad + outer_w, pad + outer_h],
        radius=122,
        fill=(29, 35, 32, 255),
        outline=(86, 98, 91, 255),
        width=5,
    )
    draw.rounded_rectangle(
        [pad + 9, pad + 9, pad + outer_w - 9, pad + outer_h - 9],
        radius=114,
        outline=(18, 22, 20, 255),
        width=4,
    )

    # Clip screenshot to rounded screen corners
    sx, sy = pad + bezel, pad + bezel
    mask = Image.new("L", (sw, sh), 0)
    ImageDraw.Draw(mask).rounded_rectangle([0, 0, sw, sh], radius=92, fill=255)
    phone.paste(screen, (sx, sy), mask)

    # Overlay Android status bar & bottom navigation gesture bar
    overlay = Image.new("RGBA", (canvas_w, canvas_h), (0, 0, 0, 0))
    odraw = ImageDraw.Draw(overlay)
    draw_status_bar_overlay(odraw, sx, sy, sw, dark_bg=dark_status_bar)
    pill_w, pill_h = 260, 12
    px = sx + (sw - pill_w) // 2
    py = sy + sh - 34
    pill_color = (255, 255, 255, 190) if dark_status_bar else (35, 57, 44, 150)
    odraw.rounded_rectangle([px, py, px + pill_w, py + pill_h], radius=6, fill=pill_color)

    return Image.alpha_composite(phone, overlay)


def compose_artboard(filename: str, badge: str, title: str, subtitle: str, accent: str) -> Image.Image:
    art_w, art_h = 1660, 3140
    board = Image.new("RGBA", (art_w, art_h), hex_rgba("#F7F4EC"))
    draw = ImageDraw.Draw(board)

    # Soft Figma presentation ambient shapes
    draw.ellipse([-220, -180, 740, 780], fill=hex_rgba(accent, 95))
    draw.ellipse([1060, 2240, 1980, 3160], fill=hex_rgba(accent, 110))

    # Top Figma frame header
    badge_w = draw.textlength(badge, font=FONT_BADGE) + 52
    draw.rounded_rectangle([110, 96, 110 + badge_w, 152], radius=28, fill=hex_rgba(accent, 255))
    draw.text((136, 107), badge, font=FONT_BADGE, fill=hex_rgba("#23392C"))

    draw.text((110, 174), title, font=FONT_EXTRABOLD, fill=hex_rgba("#23392C"))
    draw.text((110, 254), subtitle, font=FONT_SUB, fill=hex_rgba("#68756D"))

    # Phone mockup centered below header
    dark_bar = filename.startswith("07")
    phone = build_phone_mockup(os.path.join(RAW_DIR, filename), dark_status_bar=dark_bar)
    px = (art_w - phone.width) // 2
    py = 330
    board.alpha_composite(phone, (px, py))

    out_path = os.path.join(OUT_DIR, filename)
    board.convert("RGB").save(out_path, optimize=True)
    return phone


tiles = []
for fname, badge, title, subtitle, accent in SCREENS:
    raw = os.path.join(RAW_DIR, fname)
    assert os.path.exists(raw), f"Missing raw screenshot: {raw}"
    phone_img = compose_artboard(fname, badge, title, subtitle, accent)
    print("Framed:", os.path.join(OUT_DIR, fname))
    tiles.append((title, phone_img))

# Generate Figma-style multi-screen overview board (4 columns x 5 rows)
cols = 4
rows = (len(tiles) + cols - 1) // cols
cell_w, cell_h = 840, 1760
margin_x, header_h = 120, 280
board_w = margin_x * 2 + cols * cell_w
board_h = header_h + rows * cell_h + 120

overview = Image.new("RGBA", (board_w, board_h), hex_rgba("#F7F4EC"))
odraw = ImageDraw.Draw(overview)
odraw.ellipse([-260, -220, 1100, 1140], fill=hex_rgba("#BDE5A4", 110))
odraw.ellipse([board_w - 1100, board_h - 1100, board_w + 260, board_h + 260], fill=hex_rgba("#FFDA79", 100))

odraw.text((margin_x, 90), "MOMOW — Dokumentasi Lengkap Layar Aplikasi Android", font=FONT_OVERVIEW_TITLE, fill=hex_rgba("#23392C"))
odraw.text((margin_x, 188), "Every Step Matters. • 19 Tampilan Antarmuka Konsumen dalam Bingkai Smartphone", font=FONT_OVERVIEW_SUB, fill=hex_rgba("#68756D"))

for idx, (label, phone_img) in enumerate(tiles):
    r = idx // cols
    c = idx % cols
    cx = margin_x + c * cell_w
    cy = header_h + r * cell_h

    thumb_w = 720
    ratio = thumb_w / phone_img.width
    thumb_h = int(phone_img.height * ratio)
    thumb = phone_img.resize((thumb_w, thumb_h), Image.Resampling.LANCZOS)
    tx = cx + (cell_w - thumb_w) // 2
    overview.alpha_composite(thumb, (tx, cy))

    tw = odraw.textlength(label, font=FONT_TILE_LABEL)
    odraw.text((cx + (cell_w - tw) / 2, cy + thumb_h + 16), label, font=FONT_TILE_LABEL, fill=hex_rgba("#23392C"))

overview_path = os.path.join(OUT_DIR, "00_overview_semua_layar.png")
overview.convert("RGB").save(overview_path, optimize=True)
print("Generated overview:", overview_path)

# Clean up temporary raw screenshots
shutil.rmtree(RAW_DIR, ignore_errors=True)
print("Cleaned up temporary raw directory:", RAW_DIR)
