# -*- coding: utf-8 -*-
"""Экспорт всех процедурных спрайтов игры в PNG для перерисовки.

Графика в прототипе строится кодом: ASCII-карты в скриптах и формулы фона.
Этот скрипт читает те же константы из .gd файлов и сохраняет картинки
в assets/sprites/. Запуск из папки godot/:

    python tools/export_sprites.py
"""
import math
import os
import re
from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "assets", "sprites")
SCALE = 4  # каждый пиксель спрайта увеличивается в 4 раза (NEAREST)


# --- Чтение констант из GDScript ---

def read_text(rel_path):
    with open(os.path.join(ROOT, rel_path), encoding="utf-8") as f:
        return f.read()


def parse_palettes(text):
    """const NAME: Dictionary = { "X": Color("#rrggbb"), ... } -> {NAME: {X: (r,g,b,a)}}"""
    result = {}
    for m in re.finditer(r"const (\w+): Dictionary = \{(.*?)\n\}", text, re.S):
        name, body = m.group(1), m.group(2)
        pal = {}
        for pm in re.finditer(r'"(\w)":\s*Color\("#([0-9a-fA-F]{6})"', body):
            h = pm.group(2)
            pal[pm.group(1)] = (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), 255)
        if pal:
            result[name] = pal
    return result


def parse_arts(text):
    """const NAME: PackedStringArray = [ "...", ... ] -> {NAME: [rows]}"""
    result = {}
    for m in re.finditer(r"const (\w+): PackedStringArray = \[(.*?)\n\]", text, re.S):
        name, body = m.group(1), m.group(2)
        rows = re.findall(r'"([^"]*)"', body)
        if rows:
            result[name] = rows
    return result


def from_ascii(rows, palette):
    h = len(rows)
    w = max(len(r) for r in rows)
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    px = img.load()
    for y, row in enumerate(rows):
        for x, ch in enumerate(row):
            if ch in palette:
                px[x, y] = palette[ch]
    return img


def upscale(img, factor=SCALE):
    return img.resize((img.width * factor, img.height * factor), Image.NEAREST)


def save(img, *parts):
    path = os.path.join(OUT, *parts)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    img.save(path)
    print("saved", os.path.relpath(path, ROOT), img.size)


# --- Формулы фона (повторяют level_background.gd / level_ground.gd) ---

def smoothstep(e0, e1, x):
    t = max(0.0, min(1.0, (x - e0) / (e1 - e0)))
    return t * t * (3.0 - 2.0 * t)


def hex_rgb(s):
    s = s.lstrip("#")
    return (int(s[0:2], 16), int(s[2:4], 16), int(s[4:6], 16), 255)


def vertical_gradient(w, h, top_hex, bottom_hex):
    top, bot = hex_rgb(top_hex), hex_rgb(bottom_hex)
    img = Image.new("RGBA", (w, h))
    px = img.load()
    steps = max(h - 1, 1)
    for y in range(h):
        t = y / steps
        c = tuple(int(round(top[i] + (bot[i] - top[i]) * t)) for i in range(3)) + (255,)
        for x in range(w):
            px[x, y] = c
    return img


def soft_ellipse(w, h, rgba):
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    px = img.load()
    cx, cy = (w - 1) * 0.5, (h - 1) * 0.5
    rx, ry = max(cx, 0.5), max(cy, 0.5)
    for y in range(h):
        for x in range(w):
            dx, dy = (x - cx) / rx, (y - cy) / ry
            d = math.sqrt(dx * dx + dy * dy)
            a = 1.0 - smoothstep(0.35, 1.0, d)
            px[x, y] = (rgba[0], rgba[1], rgba[2], int(round(rgba[3] * a)))
    return img


def build_far_mountains(w=840, h=270):
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    px = img.load()
    color = hex_rgb("#2a1f3d")
    for x in range(w):
        fx = float(x)
        ridge = 104.0 + 20.0 * math.sin(fx * 0.014) + 10.0 * math.sin(fx * 0.041 + 1.7) + 5.0 * math.sin(fx * 0.097)
        for y in range(int(ridge), h):
            px[x, y] = color
    return img


def build_castle(w=840, h=270):
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    px = img.load()
    horizon_y = 150
    near = hex_rgb("#1e1630")
    castle = hex_rgb("#100b1a")
    window = hex_rgb("#e0a94a")

    for x in range(w):
        ridge = 132.0 + 6.0 * math.sin(float(x) * 0.03) + 3.0 * math.sin(float(x) * 0.11 + 2.1)
        for y in range(int(ridge), h):
            px[x, y] = near

    def fill_rect(x0, y0, rw, rh, c):
        for yy in range(max(y0, 0), min(y0 + rh, h)):
            for xx in range(max(x0, 0), min(x0 + rw, w)):
                px[xx, yy] = c

    fill_rect(20, horizon_y - 44, w - 40, 44, castle)

    towers = [(70, 88), (130, 60), (340, 96), (400, 64), (600, 82), (660, 56), (770, 70)]
    for left, height in towers:
        top_y = horizon_y - height
        fill_rect(left, top_y, 34, height, castle)
        for i in range(3):
            fill_rect(left + i * 12, top_y - 8, 8, 8, castle)
        windows = max(int(height / 34.0), 1)
        for wi in range(windows):
            wy = top_y + 14 + wi * 30
            if wy < horizon_y - 6:
                fill_rect(left + 15, wy, 4, 6, window)
    return img


def build_road_slice(vw=480, vh=270, top=150.0, bottom=232.0, level_length=2400.0):
    """Срез дороги (level_ground.gd) шириной в экран: x от 0 до 480."""
    img = Image.new("RGBA", (vw, vh), (0, 0, 0, 0))
    px = img.load()
    left, width = -200.0, level_length + 400.0

    def fill_rect(x0, y0, rw, rh, c):
        for yy in range(max(int(round(y0)), 0), min(int(round(y0 + rh)), vh)):
            for xx in range(max(int(round(x0)), 0), min(int(round(x0 + rw)), vw)):
                px[xx, yy] = c

    def blend_rect(x0, y0, rw, rh, c):
        for yy in range(max(int(round(y0)), 0), min(int(round(y0 + rh)), vh)):
            for xx in range(max(int(round(x0)), 0), min(int(round(x0 + rw)), vw)):
                base = px[xx, yy]
                if base[3] == 0:
                    continue
                a = c[3] / 255.0
                px[xx, yy] = (
                    int(round(base[0] * (1 - a) + c[0] * a)),
                    int(round(base[1] * (1 - a) + c[1] * a)),
                    int(round(base[2] * (1 - a) + c[2] * a)),
                    255,
                )

    col_a = hex_rgb("#3b3144")
    col_b = hex_rgb("#362c3e")
    # 1. Дорога целиком.
    fill_rect(left, top, width, bottom - top, hex_rgb("#1e1826"))
    # 2. Плиты.
    rows = 0
    y = top
    while y < bottom - 1.0:
        row_height = min(12.0 + rows * 6.5, bottom - y)
        offset = 26.0 if rows % 2 == 1 else 0.0
        x = -100.0 + offset
        col = 0
        while x < level_length + 100.0:
            c = col_a if (rows + col) % 2 == 0 else col_b
            fill_rect(x, y, 52.0 - 1.0, row_height, c)
            # Блик сверху: Color.lightened(0.08)
            lc = tuple(int(round(v + (255 - v) * 0.08)) for v in c[:3]) + (255,)
            fill_rect(x, y, 52.0 - 1.0, 1.0, lc)
            x += 52.0
            col += 1
        y += row_height
        rows += 1
    # 3. Верхний бордюр + тень под ним.
    fill_rect(left, top - 5.0, width, 5.0, hex_rgb("#6a5576"))
    fill_rect(left, top, width, 3.0, hex_rgb("#2a1f33"))
    # 4. Нижний бордюр и передний план.
    fill_rect(left, bottom, width, 4.0, hex_rgb("#2a1f33"))
    fill_rect(left, bottom + 4.0, width, 200.0, hex_rgb("#0b0912"))
    # 5. Затемнение дальнего края дороги.
    blend_rect(left, top + 3.0, width, 20.0, (13, 8, 23, 64))
    return img


def build_level_preview():
    """Кадр, который видит камера в начале уровня (479x270)."""
    vw, vh = 480, 270
    frame = Image.new("RGBA", (vw, vh), (0, 0, 0, 255))
    frame.alpha_composite(vertical_gradient(vw, vh, "#140e22", "#472640"))
    halo = soft_ellipse(92, 92, (240, 230, 200, 46))
    moon = soft_ellipse(44, 44, (240, 230, 200, 242))
    frame.alpha_composite(halo, (372 - 46, 38 - 46))
    frame.alpha_composite(moon, (372 - 22, 38 - 22))
    frame.alpha_composite(build_far_mountains())
    frame.alpha_composite(build_castle())
    frame.alpha_composite(build_road_slice())
    return frame


# --- Вспомогательные спрайты (формулы из pixel_factory.gd и mount.gd) ---

def slash_arc(w, h, rgb):
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    px = img.load()
    cx, cy = 2.0, h * 0.5
    radius = w - 4.0
    for y in range(h):
        for x in range(w):
            d = math.hypot(x - cx, y - cy)
            if d < 3.0 or d > radius + 3.0:
                continue
            angle = abs(math.atan2(y - cy, x - cx))
            if angle > 1.0:
                continue
            thickness = smoothstep(radius - 5.0, radius, d)
            fade = 1.0 - angle / 1.1
            a = rgb[3] / 255.0 * thickness * fade
            px[x, y] = (rgb[0], rgb[1], rgb[2], int(round(a * 255)))
    return img


def build_mount_reference():
    """Приблизительный вид ездового ящера (в игре рисуется вектором, mount.gd)."""
    s = 4  # рисуем сразу в 4x
    w, h = 56, 44
    img = Image.new("RGBA", (w * s, h * s), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    ox, oy = 28.0, 38.0  # начало координат = ноги ящера

    def P(x, y):
        return ((ox + x) * s, (oy + y) * s)

    def ellipse(cx, cy, rx, ry, color):
        d.ellipse([P(cx - rx, cy - ry), P(cx + rx, cy + ry)], fill=color)

    def circle(cx, cy, r, color):
        ellipse(cx, cy, r, r, color)

    def rect(x, y, rw, rh, color):
        d.rectangle([P(x, y), P(x + rw, y + rh)], fill=color)

    def poly(points, color):
        d.polygon([P(x, y) for x, y in points], fill=color)

    ellipse(0, -1, 14, 14 * 0.35, (0, 0, 0, 128))       # тень
    ellipse(0, -11, 14, 14 * 0.55, hex_rgb("#4a7a3a"))   # тело
    poly([(-10, -14), (-22, -7), (-9, -6)], hex_rgb("#3c6630"))  # хвост
    rect(-8, -5, 4, 5, hex_rgb("#2f4f28"))               # лапы
    rect(4, -5, 4, 5, hex_rgb("#2f4f28"))
    rect(7, -26, 5, 14, hex_rgb("#4a7a3a"))              # шея
    circle(12, -27, 5.5, hex_rgb("#5d8c46"))             # голова
    circle(14, -28, 1.3, hex_rgb("#f0d34a"))             # глаз
    poly([(-4, -19), (0, -26), (4, -19)], hex_rgb("#8ad06a"))    # гребень
    return img


# --- Основной сценарий ---

def main():
    player = read_text("scripts/actors/player/player.gd")
    enemy = read_text("scripts/enemies/enemy.gd")
    level = read_text("scripts/level/level_01.gd")
    pickup = read_text("scripts/pickups/pickup.gd")

    p_pal = parse_palettes(player)
    p_art = parse_arts(player)
    e_pal = parse_palettes(enemy)
    e_art = parse_arts(enemy)
    l_pal = parse_palettes(level)
    l_art = parse_arts(level)
    k_pal = parse_palettes(pickup)
    k_art = parse_arts(pickup)

    sprites = {}  # (группа, имя) -> Image (4x)

    # Герой (оригинал 16x18).
    for key, name in [("BODY_IDLE", "hero_idle"), ("BODY_WALK_A", "hero_walk_a"),
                      ("BODY_WALK_B", "hero_walk_b"), ("BODY_JUMP", "hero_jump")]:
        img = from_ascii(p_art[key], p_pal["BODY_PALETTE"])
        sprites[("hero", name)] = upscale(img)

    # Враги: скелет 12x20, рыцарь 14x20.
    sprites[("enemies", "skeleton")] = upscale(from_ascii(e_art["SKELETON_ART"], e_pal["SKELETON_PALETTE"]))
    sprites[("enemies", "knight")] = upscale(from_ascii(e_art["KNIGHT_ART"], e_pal["KNIGHT_PALETTE"]))

    # Реквизит уровня.
    sprites[("props", "barrel")] = upscale(from_ascii(l_art["BARREL_ART"], l_pal["PROP_PALETTE"]))
    sprites[("props", "column")] = upscale(from_ascii(l_art["COLUMN_ART"], l_pal["STONE_PALETTE"]))

    # Лут.
    sprites[("pickups", "mana_bottle")] = upscale(from_ascii(k_art["MANA_ART"], k_pal["MANA_PALETTE"]))
    sprites[("pickups", "meat")] = upscale(from_ascii(k_art["MEAT_ART"], k_pal["MEAT_PALETTE"]))

    # Эффекты.
    sprites[("fx", "slash_player")] = upscale(slash_arc(36, 22, (223, 240, 255, 255)))
    sprites[("fx", "slash_enemy")] = upscale(slash_arc(34, 20, (255, 233, 194, 255)))
    sprites[("fx", "shield")] = upscale(soft_ellipse(16, 20, (138, 98, 56, 255)))
    sprites[("fx", "shadow")] = upscale(soft_ellipse(30, 10, (0, 0, 0, 204)))
    sprites[("fx", "mount_reference")] = build_mount_reference()

    for (group, name), img in sprites.items():
        save(img, group, name + ".png")

    # Слои уровня (нативный размер, 1x).
    sky = vertical_gradient(480, 270, "#140e22", "#472640")
    moon = soft_ellipse(44, 44, (240, 230, 200, 242))
    halo = soft_ellipse(92, 92, (240, 230, 200, 46))
    far = build_far_mountains()
    castle = build_castle()
    road = build_road_slice()
    preview = build_level_preview()
    for name, img in [("sky_480x270", sky), ("moon_44x44", moon), ("moon_halo_92x92", halo),
                      ("far_mountains_840x270", far), ("castle_840x270", castle),
                      ("road_slice_480x270", road), ("level_preview_480x270", preview)]:
        save(img, "level", name + ".png")

    # Общий лист для просмотра.
    build_sheet(sprites, preview)


def build_sheet(sprites, preview):
    W = 1008
    pad = 24
    bg = (26, 20, 36, 255)
    sheet = Image.new("RGBA", (W, 2000), bg)
    d = ImageDraw.Draw(sheet)
    try:
        font = ImageFont.truetype("arial.ttf", 16)
        title_font = ImageFont.truetype("arialbd.ttf", 22)
    except OSError:
        font = ImageFont.load_default()
        title_font = font

    y = pad
    d.text((pad, y), "Blood Axe: Ruins — спрайты (каждый пиксель x4)", fill=(243, 233, 210, 255), font=title_font)
    y += 40
    section_titles = {"hero": "Герой (варвар)", "enemies": "Враги", "props": "Реквизит уровня",
                      "pickups": "Лут", "fx": "Эффекты"}
    order = ["hero", "enemies", "props", "pickups", "fx"]
    for group in order:
        d.text((pad, y), section_titles[group], fill=(224, 169, 74, 255), font=title_font)
        y += 32
        x = pad
        row_h = 0
        for (g, name), img in sprites.items():
            if g != group:
                continue
            if x + img.width + pad > W:
                x = pad
                y += row_h + 34
                row_h = 0
            # Клетка в шашечку, чтобы видеть прозрачность.
            for cy in range(0, img.height, 16):
                for cx in range(0, img.width, 16):
                    c = (52, 42, 66, 255) if ((cx // 16 + cy // 16) % 2 == 0) else (40, 32, 52, 255)
                    d.rectangle([x + cx, y + cy, x + min(cx + 15, img.width - 1), y + min(cy + 15, img.height - 1)], fill=c)
            sheet.alpha_composite(img, (x, y))
            d.text((x, y + img.height + 4), name, fill=(230, 224, 205, 255), font=font)
            x += img.width + pad
            row_h = max(row_h, img.height)
        y += row_h + 48

    d.text((pad, y), "Уровень: level_preview_480x270 (x2)", fill=(224, 169, 74, 255), font=title_font)
    y += 32
    sheet.alpha_composite(preview.resize((960, 540), Image.NEAREST), (pad, y))
    y += 540 + pad
    sheet = sheet.crop((0, 0, W, y))
    save(sheet, "preview_sheet.png")


if __name__ == "__main__":
    main()
