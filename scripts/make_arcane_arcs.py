"""Draw DBR's proc arcs: Textures/ArcaneArc.tga (right of the caster) and its
mirror Textures/ArcaneArcLeft.tga (left), 256 x 512, 32-bit, top-left origin.

The art (Dyre, 2026-11-18: "arcane energy bolts, kind of like blue/white
lightning"; then 2026-12-06, "more electricity", draft AO): a storm of five
lightning bolts side by side along a crescent, the middle one brightest, each
with long jagged forks that fork again, a tight glow and a wide one round
each, and a faint haze along the crescent. It is white, so Dyre's Toolkit
tints it with each proc's color (the StatusBar color, or the player's Color
choice). Our own art: nothing is copied from another AddOn.
It was the Toolkit's until Dyre, 2026-11-18: "each client of the 'toolkit
platform' APIs could provide their own artwork"; then Mage Tools Forever's,
until Dyre, 2026-11-18: "DSU is the right home for our 'spell activation
overlays'"; then Dyre's Buff Reminders' (1.13.0; Dyre, 2026-11-20: DBR holds
"all buffs/procs ... chimes and visuals"). DBR passes it to the Toolkit's
RegisterProcs as its art (ProcSpells.lua, PROC_ART).

The crescent keeps the geometry every proc art shares (Dyre's Toolkit
Procs.lua, "Art"; DBR's PROC_ARC_SIZE): the ring center CENTER_X in from the
flat side, the bolts within radii MIN_R to MAX_R.

The bolts are drawn pixel by pixel in Python, with the light buffer of
make_element_arcs.py: lines lay down light, so where bolts cross they glow.
This file also holds the shared geometry and the headless Chrome (or Edge)
render that make_element_arcs.py uses for Fire (SVG at 4x on black and on
white; the two shots give the alpha). The output is the same on every run
(fixed seeds). Standard library only. Run from the repository root:

    python scripts/make_arcane_arcs.py                 # writes Textures/*.tga
    python scripts/make_arcane_arcs.py --preview DIR   # also PNG previews
"""

import argparse
import math
import os
import random
import struct
import subprocess
import sys
import zlib
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
# 256 x 512 (1.21.0; Dyre, 2026-12-06: "50% taller, 10% wider", with more
# pixels painted, not a scaled texture). DBR passes the region to Dyre's
# Toolkit 2.25.0 as each art's width, height, and inset (ProcSpells.lua
# PROC_ARC_SIZE): 178/236 units per texel, so the outer radius is 1.1 times the
# old one (236 texels at 176/256 units) and the arc 1.5 times as tall.
WIDTH, HEIGHT = 256, 512
SIZE = WIDTH  # the mirror's axis and the old name
SUPER = 4
CENTER_X, CENTER_Y = 16, HEIGHT / 2
MIN_R, MAX_R = 178, 236
SPAN = math.asin(164 / MAX_R)
ARC_TOP, ARC_BOTTOM = CENTER_Y - MAX_R * math.sin(SPAN), CENTER_Y + MAX_R * math.sin(SPAN)
CHROMES = (r"C:\Program Files\Google\Chrome\Application\chrome.exe",
           r"C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe",
           "/usr/bin/google-chrome", "/usr/bin/chromium")


STORM_SEED = 101
STORM_BOLTS = 5          # side by side, radii STORM_INNER .. STORM_INNER + STORM_SPREAD; the middle one is brightest
STORM_INNER, STORM_SPREAD = 196, 20
STORM_FORKS = 8          # per bolt; each fork forks again, twice at most
FORK_DEPTH = 2


def bolt(rng, a0, a1, r0, r1, amp, levels, jag):
    """Midpoint displacement between two points of the ring: (x, y) points, kept off its edges."""
    points = [(a0, r0), (a1, r1)]
    for _ in range(levels):
        finer = []
        for (aa, ra), (ab, rb) in zip(points, points[1:]):
            finer.append((aa, ra))
            finer.append(((aa + ab) / 2 + rng.uniform(-1, 1) * (ab - aa) * jag,
                          (ra + rb) / 2 + rng.uniform(-1, 1) * amp))
        finer.append(points[-1])
        points = finer
        amp *= 0.55
    return [(CENTER_X + max(MIN_R + 2, min(MAX_R - 2, r)) * math.cos(a),
             CENTER_Y + max(MIN_R + 2, min(MAX_R - 2, r)) * math.sin(a)) for a, r in points]


def forks(light, rng, points, count, depth, w, sig, reach, span):
    """Forks off a bolt, fading toward their tips; each forks again, smaller."""
    if depth > FORK_DEPTH or len(points) < 8:
        return
    for _ in range(count):
        x, y = points[rng.randrange(2, len(points) - 4)]
        a, r = math.atan2(y - CENTER_Y, x - CENTER_X), math.hypot(x - CENTER_X, y - CENTER_Y)
        fork = bolt(rng, a, a + rng.uniform(*span) * rng.choice((-1, 1)),
                    r, r + rng.choice((-1, 1)) * rng.uniform(*reach), 6, 5, 0.2)
        n = len(fork)
        for i in range(n - 1):
            light.line(*fork[i], *fork[i + 1], sig, w * (1 - i / n) ** 0.7, False)
        forks(light, rng, fork, max(1, count // 6), depth + 1, w * 0.5, max(0.4, sig * 0.8),
              (reach[0] * 0.5, reach[1] * 0.5), (span[0] * 0.5, span[1] * 0.5))


def arcane_texture():
    """The right-hand Arcane texture: rows of (r, g, b, a), white, 0 to 1."""
    sys.path.insert(0, str(Path(__file__).resolve().parent))
    import make_element_arcs as pixels   # its light buffer and blur (it imports this file, so not at load)
    rng = random.Random(STORM_SEED)
    light = pixels.Light()
    for k in range(STORM_BOLTS):
        r = STORM_INNER + k * (STORM_SPREAD / max(1, STORM_BOLTS - 1))
        points = bolt(rng, -SPAN * rng.uniform(0.9, 1.0), SPAN * rng.uniform(0.9, 1.0),
                      r + rng.uniform(-4, 4), r + rng.uniform(-4, 4), 14, 8, 0.14)
        hero = k == STORM_BOLTS // 2
        sig, w = (1.0, 2.4) if hero else (0.7, 1.2)
        for (x0, y0), (x1, y1) in zip(points, points[1:]):
            light.line(x0, y0, x1, y1, sig, w, False)
        forks(light, rng, points, STORM_FORKS, 0, 0.9, 0.5, (12, 26), (0.06, 0.13))
    near, wide = pixels.blur(light.buf, 2), pixels.blur(light.buf, 8)
    smooth = pixels.smooth
    span = ARC_BOTTOM - ARC_TOP
    texture = []
    for y in range(HEIGHT):
        fade = smooth(ARC_TOP, ARC_TOP + 0.12 * span, y) * smooth(ARC_BOTTOM, ARC_BOTTOM - 0.12 * span, y)
        row = []
        for x in range(WIDTH):
            core = 1 - math.exp(-light.buf[y][x])
            glow = (1 - math.exp(-near[y][x] * 3)) * 0.38   # a tight glow round each bolt
            halo = (1 - math.exp(-wide[y][x] * 4)) * 0.24   # and a wide one
            a = 1 - (1 - core) * (1 - glow) * (1 - halo)
            r = math.hypot(x - CENTER_X, y - CENTER_Y)
            a = 1 - (1 - a) * (1 - 0.07 * smooth(26, 0, abs(r - 206)))   # a faint haze along the arc
            if a < 0.004:
                row.append((0.0, 0.0, 0.0, 0.0))
                continue
            row.append((1.0, 1.0, 1.0, a * fade))
        texture.append(row)
    return texture


def chrome():
    for candidate in (os.environ.get("CHROME"),) + CHROMES:
        if candidate and Path(candidate).is_file():
            return candidate
    sys.exit("No Chrome or Edge found; set CHROME to its path.")


def read_png(file):
    """8-bit RGB or RGBA, not interlaced (what Chrome writes): rows of RGB tuples."""
    data = file.read_bytes()
    pos, idat = 8, b""
    while pos < len(data):
        length = struct.unpack(">I", data[pos:pos + 4])[0]
        kind, body = data[pos + 4:pos + 8], data[pos + 8:pos + 8 + length]
        if kind == b"IHDR":
            width, height, depth, color, _, _, interlace = struct.unpack(">IIBBBBB", body)
            assert depth == 8 and color in (2, 6) and interlace == 0, (depth, color, interlace)
        elif kind == b"IDAT":
            idat += body
        pos += 12 + length
    channels = 4 if color == 6 else 3
    raw, stride, rows, prev = zlib.decompress(idat), width * channels, [], bytearray(width * channels)
    for y in range(height):
        start = y * (stride + 1)
        kind, line = raw[start], bytearray(raw[start + 1:start + 1 + stride])
        for i in range(stride):
            left = line[i - channels] if i >= channels else 0
            up, corner = prev[i], prev[i - channels] if i >= channels else 0
            if kind == 1:
                line[i] = (line[i] + left) & 255
            elif kind == 2:
                line[i] = (line[i] + up) & 255
            elif kind == 3:
                line[i] = (line[i] + (left + up) // 2) & 255
            elif kind == 4:
                p = left + up - corner
                pa, pb, pc = abs(p - left), abs(p - up), abs(p - corner)
                line[i] = (line[i] + (left if pa <= pb and pa <= pc else up if pb <= pc else corner)) & 255
        prev = line
        rows.append([tuple(line[j * channels:j * channels + 3]) for j in range(width)])
    return rows


def render(svg, work):
    """The SVG on black and on white, averaged SUPER x SUPER: rows of RGBA floats."""
    shots = []
    for name, background in (("black", "#000"), ("white", "#fff")):
        page, png = work / f"{name}.html", work / f"{name}.png"
        page.write_text(f'<html><body style="margin:0;background:{background}">{svg}</body></html>',
                        encoding="utf-8")
        subprocess.run([chrome(), "--headless=new", "--hide-scrollbars", "--disable-gpu",
                        "--force-device-scale-factor=1", f"--window-size={WIDTH * SUPER},{HEIGHT * SUPER}",
                        f"--screenshot={png}", page.as_uri()], check=True, capture_output=True)
        shots.append(read_png(png))
    black, white = shots
    texture = []
    for y in range(HEIGHT):
        row = []
        for x in range(WIDTH):
            color, alpha = [0.0, 0.0, 0.0], 0.0
            for sy in range(SUPER):
                for sx in range(SUPER):
                    b, w = black[y * SUPER + sy][x * SUPER + sx], white[y * SUPER + sy][x * SUPER + sx]
                    alpha += max(0.0, min(1.0, 1 - sum(w[c] - b[c] for c in range(3)) / 765))
                    for c in range(3):
                        color[c] += b[c] / 255  # on black: the color times its alpha
            alpha /= SUPER * SUPER
            row.append(tuple(min(1.0, v / SUPER / SUPER / alpha) if alpha > 0.002 else 0.0 for v in color)
                       + (alpha,))
        texture.append(row)
    return texture


def write_tga(file, texture):
    header = bytes((0, 0, 2)) + bytes(9) + struct.pack("<HH", WIDTH, HEIGHT) + bytes((32, 0x28))
    body = bytearray()
    for row in texture:
        for r, g, b, a in row:
            body += bytes((round(b * 255), round(g * 255), round(r * 255), round(a * 255)))
    file.write_bytes(header + bytes(body))


def write_preview(file, texture, tint):
    """The texture tinted, over a dark background, as PNG."""
    rows = []
    for row in texture:
        line = bytearray(b"\x00")
        for r, g, b, a in row:
            line += bytes(int(30 * (1 - a) + 255 * v * t * a) for v, t in zip((r, g, b), tint))
        rows.append(bytes(line))
    chunk = lambda kind, data: (struct.pack(">I", len(data)) + kind + data
                                + struct.pack(">I", zlib.crc32(kind + data) & 0xFFFFFFFF))
    file.write_bytes(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", WIDTH, HEIGHT, 8, 2, 0, 0, 0))
                     + chunk(b"IDAT", zlib.compress(b"".join(rows), 9)) + chunk(b"IEND", b""))


def main():
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--preview", type=Path, help="also write PNG previews here")
    parser.add_argument("--out", type=Path, default=ROOT / "Textures", help="where to write the TGAs")
    args = parser.parse_args()
    args.out.mkdir(parents=True, exist_ok=True)
    right = arcane_texture()
    left = [list(reversed(row)) for row in right]   # the mirror, pixel for pixel
    for name, texture in (("ArcaneArc", right), ("ArcaneArcLeft", left)):
        write_tga(args.out / f"{name}.tga", texture)
        if args.preview:
            args.preview.mkdir(parents=True, exist_ok=True)
            write_preview(args.preview / f"{name}.png", texture, (0.62, 0.8, 1.0))
        print(f"{args.out / name}.tga")


if __name__ == "__main__":
    main()
