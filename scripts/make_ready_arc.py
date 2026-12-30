"""Draw DBR's Fire Blast arc: Textures/FireArcTop.tga, 512 x 128, 32-bit,
top-left origin, from Textures/FireArc.tga (make_element_arcs.py).

The arc sits over or under the caster in the arc ring's procs lane (Dyre,
2026-12-29: "an option to render top or bottom, and should be laid out in the
arcs widget properly"), so it must be concentric with the proc arcs. A turned
and shrunken copy is not: its curve is tighter. So each pixel is mapped in
polar coordinates around the ring's center: the flame band stays on the proc
arcs' own radius, at SCALE of their length and thickness. The bottom arc is
the same file, flipped by DBR (ReadyArc.lua).
Standard library only; the output is deterministic. Run from the repository
root:

    python scripts/make_ready_arc.py
"""
import math
import struct
from pathlib import Path

TEXTURES = Path(__file__).resolve().parent.parent / "Textures"
SOURCE_WIDTH, SOURCE_HEIGHT = 256, 512
# The ring's center in the source art, in texels.
CENTER_X, CENTER_Y = 16, 256
WIDTH, HEIGHT = 512, 128
# Output pixels per source texel.
DENSITY = 2
SCALE = 0.6
# The band's middle, in source texels from the ring's center: it stays put.
RADIUS = 205
# The output's top edge, in source texels from the ring's center (ReadyArc.lua).
TOP = 234


def sample(pixels, x, y):
    """The source at (x, y), bilinear, as premultiplied BGRA."""
    x, y = x - 0.5, y - 0.5
    left, top = math.floor(x), math.floor(y)
    total = [0.0] * 4
    for px, wx in ((left, 1 - (x - left)), (left + 1, x - left)):
        for py, wy in ((top, 1 - (y - top)), (top + 1, y - top)):
            if 0 <= px < SOURCE_WIDTH and 0 <= py < SOURCE_HEIGHT:
                b, g, r, a = pixels[(py * SOURCE_WIDTH + px) * 4:(py * SOURCE_WIDTH + px) * 4 + 4]
                weight = wx * wy * a / 255
                for index, value in enumerate((b, g, r, 255)):
                    total[index] += value * weight
    return total


def build():
    pixels = (TEXTURES / "FireArc.tga").read_bytes()[18:]
    out = bytearray(bytes((0, 0, 2)) + bytes(9) + struct.pack("<HH", WIDTH, HEIGHT) + bytes((32, 0x28)))
    for row in range(HEIGHT):
        for column in range(WIDTH):
            side = (column + 0.5 - WIDTH / 2) / DENSITY
            up = TOP - (row + 0.5) / DENSITY
            # The right arc's top end becomes the top arc's left end.
            angle = math.atan2(-side, up) / SCALE
            radius = RADIUS + (math.hypot(side, up) - RADIUS) / SCALE
            pixel = [0.0] * 4
            if abs(angle) < math.pi / 2 and radius > 0:
                pixel = sample(pixels, CENTER_X + radius * math.cos(angle), CENTER_Y - radius * math.sin(angle))
            alpha = pixel[3] / 255
            color = [min(255, round(value / alpha)) if alpha > 0 else 0 for value in pixel[:3]]
            out += bytes(color + [round(pixel[3])])
    return bytes(out)


if __name__ == "__main__":
    (TEXTURES / "FireArcTop.tga").write_bytes(build())
