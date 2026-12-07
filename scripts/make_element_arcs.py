"""Draw DBR's element proc arcs: Textures/FireArc.tga, FrostArc.tga,
ShadowArc.tga, SteelArc.tga, and NatureArc.tga (right of the caster) and their mirrors
(FireArcLeft.tga, ...),
256 x 512, 32-bit, top-left origin.

The looks (Dyre, 2026-12-06, after invalidcommand on CurseForge could not
tell Clearcasting from Missile Barrage: "a more clearly 'frost arc' that
looks like actual frost/frozen, 'fire arc' that looks like flames, 'arcane
arc' (electricity like we have is good), maybe a 'shadow arc' that looks
like black smoke whisps"). Each is made of its element alone, with no filled
crescent under it (Dyre turned down every draft that looked like "a white
crescent" with something on it):
- fire (draft D): flame tongues, tall, rising and leaning a little away from
  the caster, red outside to white-hot at the root, merged on a thin bed;
- frost (draft AN): ice feathers, as frost grows on a window, along the
  curve, with a few glints and a faint cold-blue haze;
- shadow (draft AE, after a photo of black ink smoke: "not the form, the
  texture"): ink-in-water smoke, curling streams, grey where thin and black
  where thick, with a faint dark-violet haze, so it shows on dark ground;
- steel (draft AT; Dyre: "a sharp steel blade crescent" for physical melee
  procs): a polished blade with a faint slash trail;
- nature (draft AW; Dyre: "intertwined vines with lush leaves"): three vines
  braided along the curve, shaded leaves, a soft green glow and sparkles.
Fire, frost, shadow, and nature keep their own colors (Dyre's Toolkit looks with tint
false); steel is gray and tinted, as the arcane arc (make_arcane_arcs.py). Our own art:
nothing is copied from another AddOn.

The same geometry as every proc art (Dyre's Toolkit Procs.lua, "Art"). Fire
uses the render of make_arcane_arcs.py (headless Chrome at 4x on black and on
white; feTurbulence and feDisplacementMap make the flame's edges); frost and
shadow, steel, and nature are drawn pixel by pixel in Python (frost_texture,
shadow_texture, steel_texture, nature_texture).
Fixed seeds, so every run gives the same files. The left file is the right
one mirrored pixel for pixel. Static textures only: nothing animates.
Standard library only, plus Chrome. Run from the repository root:

    python scripts/make_element_arcs.py                 # writes Textures/*.tga
    python scripts/make_element_arcs.py --preview DIR   # also PNG previews
"""
import argparse
import math
import random
import sys
import tempfile
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import make_arcane_arcs as base  # noqa: E402  render, write_tga, write_preview, geometry

ROOT = Path(__file__).resolve().parent.parent
SIZE, SUPER = base.SIZE, base.SUPER
WIDTH, HEIGHT = base.WIDTH, base.HEIGHT
CX, CY = base.CENTER_X, base.CENTER_Y
MIN_R, MAX_R = base.MIN_R, base.MAX_R
SPAN = base.SPAN
AREA = f'filterUnits="userSpaceOnUse" x="0" y="0" width="{WIDTH}" height="{HEIGHT}"'


def pt(a, r):
    return CX + r * math.cos(a), CY + r * math.sin(a)


def band(r0, r1, a0=-SPAN, a1=SPAN):
    xa, ya = pt(a0, r1)
    xb, yb = pt(a1, r1)
    xc, yc = pt(a1, r0)
    xd, yd = pt(a0, r0)
    return (f"M{xa:.2f},{ya:.2f} A{r1},{r1} 0 0 1 {xb:.2f},{yb:.2f} "
            f"L{xc:.2f},{yc:.2f} A{r0},{r0} 0 0 0 {xd:.2f},{yd:.2f} Z")


def lens(r_in, r_out, a0=-SPAN, a1=SPAN):
    """A crescent with pointed ends: outer arc r_out, inner bulge r_in at the middle."""
    pts = []
    n = 60
    for i in range(n + 1):
        a = a0 + (a1 - a0) * i / n
        t = math.sin(math.pi * i / n)
        pts.append(pt(a, r_in + (1 - t) * (r_out - r_in) * 0.92 + 0))
    outer = []
    for i in range(n, -1, -1):
        a = a0 + (a1 - a0) * i / n
        t = math.sin(math.pi * i / n)
        outer.append(pt(a, r_out - (1 - t) * (r_out - r_in) * 0.08))
    return "M" + " L".join(f"{x:.2f},{y:.2f}" for x, y in pts + outer) + " Z"


def wrap(defs, body, mirror):
    flip = f' transform="translate({SIZE},0) scale(-1,1)"' if mirror else ""
    return (f'<svg xmlns="http://www.w3.org/2000/svg" width="{WIDTH * SUPER}" height="{HEIGHT * SUPER}" '
            f'viewBox="0 0 {WIDTH} {HEIGHT}"><defs>{defs}'
            f'<linearGradient id="fade" gradientUnits="userSpaceOnUse" x1="0" y1="{base.ARC_TOP:.1f}" x2="0" '
            f'y2="{base.ARC_BOTTOM:.1f}">'
            '<stop offset="0" stop-color="#fff" stop-opacity="0"/><stop offset="0.14" stop-color="#fff"/>'
            '<stop offset="0.86" stop-color="#fff"/><stop offset="1" stop-color="#fff" stop-opacity="0"/>'
            f'</linearGradient><mask id="ends" maskUnits="userSpaceOnUse" x="0" y="0" width="{WIDTH}" '
            f'height="{HEIGHT}"><rect width="{WIDTH}" height="{HEIGHT}" fill="url(#fade)"/></mask>'
            f'<clipPath id="ring"><path d="{band(MIN_R - 2, MAX_R + 2, -SPAN * 1.1, SPAN * 1.1)}"/></clipPath>'
            f'</defs><g mask="url(#ends)" clip-path="url(#ring)"><g{flip}>{body}</g></g></svg>')


def flame(bx, by, ang, length, width, curl, phase, scale):
    """A tongue of flame: round base, widest a quarter up, a thin curling tip.
    scale shrinks it for the hotter layers inside it."""
    L, W = length * (0.55 + 0.45 * scale), width * scale
    ux, uy = math.cos(ang), math.sin(ang)
    nx, ny = -uy, ux
    n = 24
    left, right = [], []
    for i in range(n + 1):
        t = i / n
        half = W * (t ** 0.5) * ((1 - t) ** 1.3) * 1.9
        bend = curl * L * math.sin(phase + t * 2.6) * t * t
        sx, sy = bx + ux * L * t + nx * bend, by + uy * L * t + ny * bend
        left.append((sx + nx * half, sy + ny * half))
        right.append((sx - nx * half, sy - ny * half))
    return "M" + " L".join(f"{x:.2f},{y:.2f}" for x, y in left + right[::-1]) + " Z"


FIRE_ROOT = 200        # radius of the bed the tongues rise from
FIRE_TONGUES = 34
FIRE_LEAN = 0.35       # 0: straight up; 1: straight away from the caster
FIRE_LAYERS = (        # each tongue's layers, outside in: scale, color, opacity, filter
    (1.00, "#c81e00", 0.8, "glow"), (0.92, "#f04000", 0.95, "lick"), (0.74, "#ff7a10", 1, "lick"),
    (0.54, "#ffb22a", 1, "lick"), (0.36, "#ffe070", 1, "lick"), (0.2, "#fffbe8", 1, "soft"))


def fire_svg(mirror):
    """Tall tongues that rise and lean a little away from the caster, merged
    into one fire on a thin bed, with embers off their tips (Dyre,
    2026-12-06, draft D: flames alone, no filled crescent)."""
    rng = random.Random(11)
    specs = []
    for i in range(FIRE_TONGUES):
        f = (i + rng.uniform(0.1, 0.9)) / FIRE_TONGUES   # evenly spread, so no gaps and no clumps
        a = -SPAN * 0.95 + 2 * SPAN * 0.95 * f
        t = math.cos(a / SPAN * math.pi / 2)
        bx, by = pt(a, FIRE_ROOT + rng.uniform(-6, 6) * t)
        ang = (1 - FIRE_LEAN) * (-math.pi / 2) + FIRE_LEAN * a + math.radians(rng.uniform(-12, 12))
        specs.append((bx, by, ang, rng.uniform(40, 64) * (0.35 + 0.65 * t), rng.uniform(7, 11) * (0.5 + 0.5 * t),
                      rng.uniform(0.15, 0.35) * rng.choice((-1, 1)), rng.uniform(0, 6.3)))
    noise = 'type="fractalNoise" baseFrequency="0.06 0.035"'
    defs = (f'<filter id="lick" {AREA}><feTurbulence {noise} numOctaves="3" seed="11" result="n"/>'
            '<feDisplacementMap in="SourceGraphic" in2="n" scale="8" xChannelSelector="R" yChannelSelector="G"/>'
            '<feGaussianBlur stdDeviation="0.5"/></filter>'
            + f'<filter id="glow" {AREA}><feTurbulence {noise} numOctaves="2" seed="12" result="n"/>'
              '<feDisplacementMap in="SourceGraphic" in2="n" scale="11.2" xChannelSelector="R" '
              'yChannelSelector="G"/><feGaussianBlur stdDeviation="4"/></filter>'
            + f'<filter id="soft" {AREA}><feGaussianBlur stdDeviation="0.9"/></filter>'
            + f'<filter id="spark" {AREA}><feGaussianBlur stdDeviation="0.7" result="b"/>'
              '<feMerge><feMergeNode in="b"/><feMergeNode in="SourceGraphic"/></feMerge></filter>')
    body = []
    for scale, color, op, filt in FIRE_LAYERS:
        parts = " ".join(flame(*s, scale) for s in specs)
        parts += " " + lens(FIRE_ROOT - 10 * scale, FIRE_ROOT + 8 * scale)   # the bed joins the tongues
        body.append(f'<path d="{parts}" fill="{color}" opacity="{op}" filter="url(#{filt})"/>')
    for _ in range(30):
        bx, by, ang, length, *_ = rng.choice(specs)
        far = length * rng.uniform(1.0, 1.5)
        x, y = bx + math.cos(ang) * far + rng.uniform(-4, 4), by + math.sin(ang) * far
        body.append(f'<circle cx="{x:.2f}" cy="{y:.2f}" r="{rng.uniform(0.5, 1.2):.2f}" fill="#ffd060" '
                    'filter="url(#spark)"/>')
    return wrap(defs, "".join(body), mirror)


# Shadow: ink-in-water smoke (Dyre, 2026-12-06, draft AE, after a photo of
# black ink smoke: "not the form, the texture"). Drawn pixel by pixel, not in
# Chrome: particles flow through a swirling (curl-noise) current from roots
# along the arc and lay down ink; where paths overlap the smoke is black, a
# single stream stays grey and see-through, and fine threads curl off. A faint
# dark-violet haze behind it keeps it seen on dark ground.

class Noise:
    """Smooth value noise on a 256 x 256 lattice."""
    def __init__(self, seed):
        rng = random.Random(seed)
        p = list(range(256))
        rng.shuffle(p)
        self.p = p + p
        self.v = [rng.random() for _ in range(256)]

    def __call__(self, x, y):
        xi, yi = math.floor(x), math.floor(y)
        xf, yf = x - xi, y - yi
        xi &= 255
        yi &= 255
        p, v = self.p, self.v
        a, b = p[xi] + yi, p[xi + 1] + yi
        n00, n01, n10, n11 = v[p[a]], v[p[a + 1]], v[p[b]], v[p[b + 1]]
        u = xf * xf * xf * (xf * (xf * 6 - 15) + 10)
        w = yf * yf * yf * (yf * (yf * 6 - 15) + 10)
        top = n00 + (n10 - n00) * u
        bot = n01 + (n11 - n01) * u
        return top + (bot - top) * w


def fbm(n, x, y, octaves):
    s, amp, tot = 0.0, 0.5, 0.0
    for _ in range(octaves):
        s += amp * n(x, y)
        tot += amp
        x, y = x * 1.9 + y * 0.6 + 3.1, -x * 0.6 + y * 1.9 + 7.7   # turn each octave, so no grid shows
        amp *= 0.5
    return s / tot


def smooth(e0, e1, x):
    t = max(0.0, min(1.0, (x - e0) / (e1 - e0)))
    return t * t * (3 - 2 * t)


def rgb(h):
    return tuple(int(h[i:i + 2], 16) / 255 for i in (1, 3, 5))


def curl(n, x, y, s):
    """The swirl at (x, y): the curl of a noise field, so it never piles up."""
    e = 0.5
    dx = fbm(n, (x + e) / s, y / s, 3) - fbm(n, (x - e) / s, y / s, 3)
    dy = fbm(n, x / s, (y + e) / s, 3) - fbm(n, x / s, (y - e) / s, 3)
    return dy / (2 * e) * s, -dx / (2 * e) * s


KERNELS = {}

def kernel(sig):
    """A round Gaussian dab, sigma rounded to a quarter pixel."""
    k = round(sig * 4) / 4
    if k not in KERNELS:
        R = int(math.ceil(k * 2.5))
        KERNELS[k] = [(dx, dy, math.exp(-(dx * dx + dy * dy) / (2 * k * k)))
                      for dy in range(-R, R + 1) for dx in range(-R, R + 1) if dx * dx + dy * dy <= R * R]
    return KERNELS[k]


def blur(buf, R):
    """Box blur, twice, rows then columns."""
    out = buf
    for _ in range(2):
        tmp = []
        for row in out:
            pre = [0.0]
            for v in row:
                pre.append(pre[-1] + v)
            tmp.append([(pre[min(WIDTH, x + R + 1)] - pre[max(0, x - R)]) / (2 * R + 1) for x in range(WIDTH)])
        res = [[0.0] * WIDTH for _ in range(HEIGHT)]
        for x in range(WIDTH):
            pre = [0.0]
            for y in range(HEIGHT):
                pre.append(pre[-1] + tmp[y][x])
            for y in range(HEIGHT):
                res[y][x] = (pre[min(HEIGHT, y + R + 1)] - pre[max(0, y - R)]) / (2 * R + 1)
        out = res
    return out


# Frost: ice feathers, as frost grows on a window (Dyre, 2026-12-06, draft AN).
# Drawn pixel by pixel, as shadow is: each feather is a spine with even barbs
# on both sides at about 60 degrees and tiny barbs on the barbs; the lines lay
# down light, so where feathers cross they glow; a few glints, and a faint
# cold-blue haze behind.

FROST_SEED = 94
FROST_ROOT = 204                      # the arc the feathers start on and bend with
FROST_BAND, FROST_DEPTH, FROST_SOFT = 203, 46, 9   # where the light may fall
FROST_FEATHERS, FROST_LENGTH = 22, (50, 110)
FROST_BARB, FROST_SPACING = 16, 2.2   # longest barb, and the gap between barbs
FROST_GLINTS = 5
FROST_ICE = ((0.0, "#1e5aa8"), (0.35, "#6fb4f0"), (0.7, "#cfe9ff"), (1.0, "#ffffff"))
FROST_HAZE, FROST_HAZE_OPACITY = "#3a8ae0", 0.4


def frost_band(x, y):
    """How much light may fall at (x, y): 1 on the arc, fading off its edges."""
    r = math.hypot(x - CX, y - CY)
    u = math.atan2(y - CY, x - CX) / SPAN
    if abs(u) > 1.0:
        return 0.0
    t = math.cos(u * math.pi / 2)
    hw = FROST_DEPTH * (0.15 + 0.85 * t) / 2 + 1
    return smooth(hw + FROST_SOFT, hw - FROST_SOFT * 0.5, abs(r - FROST_BAND))


class Light:
    """A buffer of light: Gaussian dabs, and lines of them."""
    def __init__(self):
        self.buf = [[0.0] * WIDTH for _ in range(HEIGHT)]

    def dab(self, x, y, sig, w):
        ix, iy = int(round(x)), int(round(y))
        for dx, dy, kv in kernel(sig):
            px, py = ix + dx, iy + dy
            if 0 <= px < WIDTH and 0 <= py < HEIGHT:
                self.buf[py][px] += w * kv

    def line(self, x0, y0, x1, y1, sig, w, clip=True):
        n = max(1, int(math.hypot(x1 - x0, y1 - y0) / 0.5))
        for i in range(n + 1):
            f = i / n
            x, y = x0 + (x1 - x0) * f, y0 + (y1 - y0) * f
            k = frost_band(x, y) if clip else 1.0
            if k > 0.01:
                self.dab(x, y, sig, w * k)


def feather(light, rng, x, y, ang, length, curve, barb, w=0.3):
    """A spine bending with the arc; barbs longest in its middle; sub-barbs on the long ones."""
    n = int(length)
    px, py = x, y
    next_barb = FROST_SPACING
    for i in range(n):
        f = i / max(1, n - 1)
        ang += curve + rng.uniform(-0.015, 0.015)
        nx, ny = px + math.cos(ang), py + math.sin(ang)
        light.line(px, py, nx, ny, 0.55, w * (1.1 - 0.5 * f))
        next_barb -= 1.0
        if next_barb <= 0:
            next_barb = FROST_SPACING * rng.uniform(0.8, 1.2)
            taper = math.sin(math.pi * min(1.0, f * 1.15 + 0.05)) ** 0.7
            for s in (-1, 1):
                L = barb * taper * rng.uniform(0.7, 1.15)
                if L < 1.2:
                    continue
                ba = ang + s * math.radians(rng.uniform(52, 62))
                light.line(nx, ny, nx + math.cos(ba) * L, ny + math.sin(ba) * L, 0.45, w * 0.5)
                j = 2.0
                while L > 5 and j < L - 1.5:
                    sx, sy = nx + math.cos(ba) * j, ny + math.sin(ba) * j
                    sl = (L - j) * 0.3
                    sa = ba + s * math.radians(58)
                    light.line(sx, sy, sx + math.cos(sa) * sl, sy + math.sin(sa) * sl, 0.4, w * 0.3)
                    sa = ba - s * math.radians(58)
                    light.line(sx, sy, sx + math.cos(sa) * sl * 0.7, sy + math.sin(sa) * sl * 0.7, 0.4, w * 0.25)
                    j += 2.2
        px, py = nx, ny


def frost_texture():
    """The right-hand Frost texture: rows of (r, g, b, a), 0 to 1."""
    rng = random.Random(FROST_SEED)
    light = Light()
    for k in range(FROST_FEATHERS):
        u = -0.9 + 1.8 * (k + rng.random()) / FROST_FEATHERS   # even along the arc
        a = u * SPAN
        t = math.cos(u * math.pi / 2)
        r = FROST_ROOT + rng.uniform(-5, 5) * t
        sign = 1 if k % 2 else -1                               # half grow up the arc, half down
        ang = a + sign * math.pi / 2 + rng.uniform(-0.15, 0.15)
        feather(light, rng, CX + r * math.cos(a), CY + r * math.sin(a), ang,
                rng.uniform(*FROST_LENGTH) * (0.45 + 0.55 * t), sign / FROST_ROOT * 0.9,
                FROST_BARB * (0.6 + 0.4 * t))
    for _ in range(FROST_GLINTS):                               # a six-point glint
        a = rng.uniform(-0.75, 0.75) * SPAN
        r = FROST_ROOT + rng.uniform(-8, 8)
        x, y, size = CX + r * math.cos(a), CY + r * math.sin(a), rng.uniform(2.5, 4.5)
        for k in range(3):
            g = k * math.pi / 3 + 0.3
            light.line(x - math.cos(g) * size, y - math.sin(g) * size,
                       x + math.cos(g) * size, y + math.sin(g) * size, 0.45, 0.25, False)
        light.dab(x, y, 1.0, 0.6)
    stops = [(p, rgb(c)) for p, c in FROST_ICE]
    haze = rgb(FROST_HAZE)
    halo = blur(light.buf, 4)
    span = base.ARC_BOTTOM - base.ARC_TOP
    texture = []
    for y in range(HEIGHT):
        fade = (smooth(base.ARC_TOP, base.ARC_TOP + 0.14 * span, y)
                * smooth(base.ARC_BOTTOM, base.ARC_BOTTOM - 0.14 * span, y))
        row = []
        for x in range(WIDTH):
            v = 1 - math.exp(-light.buf[y][x] * 0.9)
            for i in range(len(stops) - 1):                     # dim light blue, bright light white
                if v <= stops[i + 1][0]:
                    (p0, c0), (p1, c1) = stops[i], stops[i + 1]
                    f = (v - p0) / (p1 - p0) if p1 > p0 else 0
                    col = tuple(c0[j] + (c1[j] - c0[j]) * f for j in range(3))
                    break
            else:
                col = stops[-1][1]
            a = min(1.0, v * 1.4)
            ha = (1 - math.exp(-halo[y][x] * 1.5)) * FROST_HAZE_OPACITY
            total = a + ha * (1 - a)
            if total < 0.004:
                row.append((0.0, 0.0, 0.0, 0.0))
                continue
            col = tuple((col[j] * a + haze[j] * ha * (1 - a)) / total for j in range(3))
            row.append(col + (total * fade,))
        texture.append(row)
    return texture


SMOKE_SEED = 74
SMOKE_ROOT, SMOKE_BAND = 200, 16      # the arc the streams start on and stay near
SMOKE_SCALE, SMOKE_SWIRL = 40, 2.2    # size and strength of the swirls
SMOKE_ALONG = 0.5                     # how much a stream runs along the arc
SMOKE_PULL, SMOKE_PUSH = 3, 0.04      # pull back to the arc; drift away from the caster
SMOKE_INK, SMOKE_STEPS = 0.06, 300
SMOKE_STREAMS, SMOKE_THREADS = 240, 380
SMOKE_THIN, SMOKE_THICK = "#3c3548", "#020104"
SMOKE_HAZE, SMOKE_HAZE_OPACITY = "#4a2272", 0.55


def shadow_texture():
    """The right-hand Shadow texture: rows of (r, g, b, a), 0 to 1."""
    rng = random.Random(SMOKE_SEED)
    n = Noise(SMOKE_SEED)
    buf = [[0.0] * WIDTH for _ in range(HEIGHT)]

    def flow(count, sig0, sig1, steps, w0):
        for k in range(count):
            u = -0.92 + 1.84 * (k + rng.random()) / count   # even along the arc, so no gaps
            t = math.cos(u * math.pi / 2)
            a = u * SPAN
            r = SMOKE_ROOT + rng.uniform(-SMOKE_BAND, SMOKE_BAND) * t * 0.7
            x, y = CX + r * math.cos(a), CY + r * math.sin(a)
            sign = rng.choice((-1, 1))
            length = int(steps * rng.uniform(0.5, 1.0) * (0.5 + 0.5 * t))
            for i in range(length):
                f = i / max(1, length - 1)
                rr = math.hypot(x - CX, y - CY)
                aa = math.atan2(y - CY, x - CX)
                tx, ty = -math.sin(aa) * sign, math.cos(aa) * sign   # along the arc
                ox, oy = math.cos(aa), math.sin(aa)                   # away from the caster
                cx, cy = curl(n, x, y, SMOKE_SCALE)
                pull = -(rr - SMOKE_ROOT) / (SMOKE_BAND * SMOKE_PULL)
                vx = SMOKE_ALONG * tx + SMOKE_SWIRL * cx + pull * ox + SMOKE_PUSH * ox
                vy = SMOKE_ALONG * ty + SMOKE_SWIRL * cy + pull * oy + SMOKE_PUSH * oy
                sp = math.hypot(vx, vy) or 1
                x += vx / sp * 0.8
                y += vy / sp * 0.8
                if abs(aa) > SPAN * 1.02:
                    break
                sig = sig0 + (sig1 - sig0) * f
                w = w0 * (sig0 / sig) * (1 - f * 0.6)
                ix, iy = int(round(x)), int(round(y))
                for dx, dy, kv in kernel(sig):
                    px, py = ix + dx, iy + dy
                    if 0 <= px < WIDTH and 0 <= py < HEIGHT:
                        buf[py][px] += w * kv

    flow(SMOKE_STREAMS, 0.9, 3.0, SMOKE_STEPS, SMOKE_INK)                     # streams, widening as they spread
    flow(SMOKE_THREADS, 0.5, 0.7, int(SMOKE_STEPS * 0.8), SMOKE_INK * 0.55)   # fine threads
    thin, thick, haze = rgb(SMOKE_THIN), rgb(SMOKE_THICK), rgb(SMOKE_HAZE)
    halo = blur(buf, 5)
    span = base.ARC_BOTTOM - base.ARC_TOP
    texture = []
    for y in range(HEIGHT):
        fade = (smooth(base.ARC_TOP, base.ARC_TOP + 0.14 * span, y)
                * smooth(base.ARC_BOTTOM, base.ARC_BOTTOM - 0.14 * span, y))
        row = []
        for x in range(WIDTH):
            edge = smooth(WIDTH - 1, WIDTH - 12, x)   # nothing cut at the texture's edge
            a = (1 - math.exp(-buf[y][x])) * edge
            ha = (1 - math.exp(-halo[y][x] * 2.0)) * SMOKE_HAZE_OPACITY * edge
            total = a + ha * (1 - a)
            if total < 0.004:
                row.append((0.0, 0.0, 0.0, 0.0))
                continue
            dark = smooth(0.15, 0.85, a)
            col = tuple(thin[i] + (thick[i] - thin[i]) * dark for i in range(3))
            if ha:
                col = tuple((col[i] * a + haze[i] * ha * (1 - a)) / total for i in range(3))
            row.append(col + (total * fade,))
        texture.append(row)
    return texture


# Steel: a sharp steel blade crescent for physical melee procs (Dyre,
# 2026-12-06: "a new style for physical melee effects ... a sharp steel blade
# crescent"; draft AT, tinted). Shaded pixel by pixel: a dark spine on the
# caster's side, a grind line, a bevel to a bright cutting edge on the outside,
# both ends sharp points, the sky's light along it, brushed streaks, a glint on
# the edge, and a faint slash trail behind it. Gray, so Dyre's Toolkit tints
# it with the proc's color, as Arcane (Overpower red steel, Revenge gold).

STEEL_SEED = 113
STEEL_OUTER, STEEL_THICK = 228, 26    # the cutting edge's radius; the blade's width at its middle
STEEL_BEVEL = 0.58                    # where the edge bevel starts, from the spine
STEEL_TRAIL = 4                       # streaks of the slash trail
STEEL_GLINT = (-0.45, 0.97)           # where on the blade (along, across) the glint shines
STEEL_SPINE = ("#3c424a", "#8e98a3")
STEEL_EDGE = ("#a7b1bb", "#f7fbff")


def mix(a, b, t):
    return tuple(a[i] + (b[i] - a[i]) * t for i in range(3))


def steel_texture():
    """The right-hand Steel texture: rows of (r, g, b, a), gray, 0 to 1."""
    n = Noise(STEEL_SEED)
    sp0, sp1 = rgb(STEEL_SPINE[0]), rgb(STEEL_SPINE[1])
    ed0, ed1 = rgb(STEEL_EDGE[0]), rgb(STEEL_EDGE[1])
    dark = (0.15, 0.17, 0.2)
    texture = []
    for y in range(HEIGHT):
        row = []
        for x in range(WIDTH):
            r = math.hypot(x - CX, y - CY)
            u = math.atan2(y - CY, x - CX) / SPAN
            col, alpha = (0.0, 0.0, 0.0), 0.0
            if abs(u) < 1.0:
                t = math.cos(u * math.pi / 2)
                ro = STEEL_OUTER - 3 * (1 - t)
                th = STEEL_THICK * t ** 0.9 + 0.2           # sharp points at both ends
                ri = ro - th
                cover = smooth(-0.7, 0.7, ro - r) * smooth(-0.7, 0.7, r - ri)
                if cover > 0.002:
                    s = max(0.0, min(1.0, (r - ri) / th))   # 0 at the spine, 1 at the edge
                    brushed = fbm(n, r * 0.9, u * 6, 3) - 0.5
                    sky = 0.88 + 0.22 * math.sin(u * 4.2 + 0.9)
                    if s < STEEL_BEVEL:
                        col = mix(sp0, sp1, (s / STEEL_BEVEL) ** 0.8)
                    else:
                        col = mix(ed0, ed1, ((s - STEEL_BEVEL) / (1 - STEEL_BEVEL)) ** 1.4)
                    col = tuple(min(1.0, max(0.0, c * sky + brushed * 0.12)) for c in col)
                    gp = (s - STEEL_BEVEL) * th                 # the grind line, in pixels
                    col = mix(col, dark, smooth(1.0, 0.2, abs(gp)) * 0.7)
                    if gp > 0:
                        col = mix(col, (1, 1, 1), smooth(2.6, 0.9, gp) * smooth(0.2, 0.9, gp) * 0.35)
                    col = mix(col, (1, 1, 1), smooth(1.4, 0.3, (1 - s) * th) * 0.6)     # the cutting edge
                    col = mix(col, (0.1, 0.11, 0.13), smooth(1.2, 0.2, s * th) * 0.6)  # the spine's rim
                    alpha = cover
                if r < ri:                                      # the slash trail, toward the caster
                    d = ri - r
                    k = 0.0
                    for j in range(STEEL_TRAIL):
                        k = max(k, smooth(1.6, 0, abs(d - (3 + j * 4.5))) * (1 - j / STEEL_TRAIL) * 0.45)
                    k *= t ** 1.5 * smooth(STEEL_TRAIL * 4.5 + 4, 0, d)
                    if k > alpha:
                        col = mix(col, (0.85, 0.9, 0.95), 1 if alpha == 0 else (k - alpha) / k)
                        alpha = k + alpha * (1 - k)
            row.append(col + (alpha,) if alpha > 0.003 else (0.0, 0.0, 0.0, 0.0))
        texture.append(row)
    gu, gs = STEEL_GLINT                                        # a four-point star on the edge
    a, t = gu * SPAN, math.cos(gu * math.pi / 2)
    ro, th = STEEL_OUTER - 3 * (1 - t), STEEL_THICK * t ** 0.9
    gx, gy = CX + (ro - th * (1 - gs)) * math.cos(a), CY + (ro - th * (1 - gs)) * math.sin(a)
    for yy in range(int(gy) - 14, int(gy) + 15):
        for xx in range(int(gx) - 14, int(gx) + 15):
            if 0 <= xx < WIDTH and 0 <= yy < HEIGHT:
                dx, dy = abs(xx - gx), abs(yy - gy)
                k = max(math.exp(-dy * dy / 0.8) * smooth(13, 0, dx), math.exp(-dx * dx / 0.8) * smooth(13, 0, dy),
                        math.exp(-(dx * dx + dy * dy) / 6))
                if k > 0.01:
                    c, al = texture[yy][xx][:3], texture[yy][xx][3]
                    na = k + al * (1 - k)
                    texture[yy][xx] = tuple((k + c[i] * al * (1 - k)) / na for i in range(3)) + (na,)
    # gray, for the tint: each pixel's brightness
    return [[(0.0, 0.0, 0.0, 0.0) if p[3] == 0 else
             (min(1.0, 0.299 * p[0] + 0.587 * p[1] + 0.114 * p[2]),) * 3 + (p[3],) for p in row]
            for row in texture]


# Nature: intertwined vines with lush leaves (Dyre, 2026-12-06: "intertwined
# vines with lush leaves"; draft AW, for Druid Clearcasting). Painted back to
# front: three vines twist round the arc's middle, so they cross over and
# under (depth is each vine's phase); shaded leaves on both sides, darker
# behind a vine; a soft green glow and a few sparkles. Its own colors.

NATURE_SEED = 123
NATURE_ROOT = 207                     # the arc the vines twist round
NATURE_VINES, NATURE_TWIST, NATURE_TURNS = 3, 8.0, 5.5   # how many, how far out, how many half-turns
NATURE_THICK = 2.6                    # a vine's radius at the middle
NATURE_LEAVES, NATURE_LEAF = 70, (9, 15)
NATURE_GLOW, NATURE_SPARKLES = 0.35, 12
NATURE_VINE = ("#24361a", "#4a6b2a", "#86a84a", "#c2d987")   # dark edge .. highlight
NATURE_GREEN = ("#1d4a17", "#3d8a2a", "#79c444", "#c4ef7a")
NATURE_GLOW_COLOR = "#8dff6a"


class Paint:
    """Straight-alpha color, painted "over", back to front."""
    def __init__(self):
        self.c = [[(0.0, 0.0, 0.0)] * WIDTH for _ in range(HEIGHT)]
        self.a = [[0.0] * WIDTH for _ in range(HEIGHT)]

    def over(self, x, y, col, a):
        if a <= 0 or not (0 <= x < WIDTH and 0 <= y < HEIGHT):
            return
        oa = self.a[y][x]
        na = a + oa * (1 - a)
        oc = self.c[y][x]
        self.c[y][x] = tuple((col[i] * a + oc[i] * oa * (1 - a)) / na for i in range(3))
        self.a[y][x] = na

    def disc(self, x, y, r, col, a=1.0):
        for py in range(int(y - r - 1), int(y + r + 2)):
            for px in range(int(x - r - 1), int(x + r + 2)):
                k = smooth(r + 0.6, r - 0.6, math.hypot(px - x, py - y)) * a
                if k > 0.003:
                    self.over(px, py, col, k)


def nature_leaf(paint, rng, x, y, ang, L, Wd, shade, cols):
    """A pointed leaf from (x, y): a curl, a midrib, side veins, the far half darker."""
    ux, uy = math.cos(ang), math.sin(ang)
    nx, ny = -uy, ux
    bend = rng.uniform(-0.25, 0.25)
    R = int(L + Wd + 2)
    for py in range(int(y) - R, int(y) + R + 1):
        for px in range(int(x) - R, int(x) + R + 1):
            dx, dy = px - x, py - y
            t = (dx * ux + dy * uy) / L                          # 0 at the stem, 1 at the tip
            if t < -0.05 or t > 1.05:
                continue
            off = dx * nx + dy * ny - bend * L * t * t
            half = Wd * (max(0.0, math.sin(math.pi * min(1, max(0, t)))) ** 0.75) * (1 - 0.25 * t)
            if half <= 0.05:
                continue
            k = smooth(half + 0.6, half - 0.6, abs(off))
            if k < 0.003:
                continue
            q = off / half
            col = mix(cols[1], cols[2], 0.5 + 0.5 * (1 - abs(q)) * (0.4 + 0.6 * t))
            if q < 0:
                col = mix(col, cols[0], 0.35)
            col = mix(col, cols[3], smooth(0.9, 0.0, abs(off)) * 0.7 * (1 - t))
            for v in (0.3, 0.5, 0.7):
                vd = abs((t - v) - abs(q) * 0.18)
                col = mix(col, cols[3], smooth(0.05, 0.0, vd) * 0.25 * (1 - abs(q)))
            paint.over(px, py, mix(cols[0], col, shade), k)


def nature_texture():
    """The right-hand Nature texture: rows of (r, g, b, a), 0 to 1."""
    rng = random.Random(NATURE_SEED)
    vine, green = [rgb(c) for c in NATURE_VINE], [rgb(c) for c in NATURE_GREEN]
    paint = Paint()
    items = []   # (depth, kind, data), painted from the back
    for k in range(NATURE_VINES):
        ph = 2 * math.pi * k / NATURE_VINES
        for i in range(901):
            u = -0.98 + 1.96 * i / 900
            t = math.cos(u * math.pi / 2)
            phase = NATURE_TURNS * math.pi * u + ph
            r = NATURE_ROOT + NATURE_TWIST * t * math.sin(phase)
            a = u * SPAN
            items.append((math.cos(phase), "vine",
                          (CX + r * math.cos(a), CY + r * math.sin(a), NATURE_THICK * (0.55 + 0.45 * t))))
    for j in range(NATURE_LEAVES):
        u = -0.92 + 1.84 * (j + rng.random()) / NATURE_LEAVES
        t = math.cos(u * math.pi / 2)
        k = rng.randrange(NATURE_VINES)
        phase = NATURE_TURNS * math.pi * u + 2 * math.pi * k / NATURE_VINES
        r = NATURE_ROOT + NATURE_TWIST * t * math.sin(phase)
        a = u * SPAN
        x, y = CX + r * math.cos(a), CY + r * math.sin(a)
        side = rng.choice((-1, 1))
        ang = a + side * math.radians(rng.uniform(25, 70)) + (math.pi / 2 if rng.random() < 0.5 else -math.pi / 2) * 0.6
        L = rng.uniform(*NATURE_LEAF) * (0.5 + 0.5 * t)
        items.append((math.cos(phase) + rng.uniform(-0.3, 0.6), "leaf", (x, y, ang, L, L * rng.uniform(0.32, 0.42))))
    items.sort(key=lambda it: it[0])
    for depth, kind, d in items:
        shade = max(0.4, min(1.0, 0.55 + 0.45 * (depth + 1) / 2))   # darker at the back
        if kind == "vine":
            x, y, r = d
            paint.disc(x, y, r, mix(vine[0], vine[1], shade))
            paint.disc(x - 0.3 * r, y - 0.3 * r, r * 0.6, mix(vine[0], vine[2], shade))
            paint.disc(x - 0.45 * r, y - 0.45 * r, r * 0.25, mix(vine[1], vine[3], shade), 0.8)
        else:
            nature_leaf(paint, rng, *d, shade, green)
    span = base.ARC_BOTTOM - base.ARC_TOP
    tex = []
    for y in range(HEIGHT):
        fade = smooth(base.ARC_TOP, base.ARC_TOP + 0.1 * span, y) * smooth(base.ARC_BOTTOM, base.ARC_BOTTOM - 0.1 * span, y)
        tex.append([paint.c[y][x] + (paint.a[y][x] * fade,) if paint.a[y][x] > 0.003 else (0.0, 0.0, 0.0, 0.0)
                    for x in range(WIDTH)])
    halo = blur([[p[3] for p in row] for row in tex], 5)   # the green glow round it
    g = rgb(NATURE_GLOW_COLOR)
    for y in range(HEIGHT):
        for x in range(WIDTH):
            c, a = tex[y][x][:3], tex[y][x][3]
            ha = min(1.0, halo[y][x] * 1.6) * NATURE_GLOW
            na = a + ha * (1 - a)
            if na > 0.003:
                tex[y][x] = tuple((c[i] * a + g[i] * ha * (1 - a)) / na for i in range(3)) + (na,)
    spark = mix(g, (1, 1, 1), 0.6)
    for _ in range(NATURE_SPARKLES):
        a = rng.uniform(-0.85, 0.85) * SPAN
        r = NATURE_ROOT + rng.uniform(-18, 18)
        sx, sy = CX + r * math.cos(a), CY + r * math.sin(a)
        for py in range(int(sy) - 3, int(sy) + 4):
            for px in range(int(sx) - 3, int(sx) + 4):
                if 0 <= px < WIDTH and 0 <= py < HEIGHT:
                    k = math.exp(-((px - sx) ** 2 + (py - sy) ** 2) / 1.4)
                    c, al = tex[py][px][:3], tex[py][px][3]
                    na = k + al * (1 - k)
                    if na > 0.003:
                        tex[py][px] = tuple((spark[i] * k + c[i] * al * (1 - k)) / na for i in range(3)) + (na,)
    return [[tuple(max(0.0, min(1.0, v)) for v in p) for p in row] for row in tex]


# name, and how to draw it: an SVG for Chrome, or the texture itself
ARCS = (("FireArc", fire_svg, None), ("FrostArc", None, frost_texture), ("ShadowArc", None, shadow_texture),
        ("SteelArc", None, steel_texture), ("NatureArc", None, nature_texture))


def main():
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--preview", type=Path, help="also write PNG previews here")
    parser.add_argument("--out", type=Path, default=ROOT / "Textures", help="where to write the TGAs")
    args = parser.parse_args()
    args.out.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory() as temp:
        for name, svg, paint in ARCS:
            right = paint() if paint else base.render(svg(False), Path(temp))
            left = [list(reversed(row)) for row in right]
            for file, texture in ((name, right), (name + "Left", left)):
                base.write_tga(args.out / f"{file}.tga", texture)
                if args.preview:
                    args.preview.mkdir(parents=True, exist_ok=True)
                    base.write_preview(args.preview / f"{file}.png", texture, (1.0, 1.0, 1.0))
                print(f"{args.out / file}.tga")


if __name__ == "__main__":
    main()
