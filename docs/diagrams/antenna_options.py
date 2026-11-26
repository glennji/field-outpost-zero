#!/usr/bin/env python3
"""Draw the antenna-wall option diagrams (GLE-138) as SVG.

Side sections cut front-to-back through the case, hinge on the left.
Dimensions in mm from parts/bugout.scad; antennas and radio are schematic.

    python3 docs/diagrams/antenna_options.py   # writes *.svg next to this file
    rsvg-convert -z 2 -o x.png x.svg           # PNG, if wanted
"""
import math
import os

# Case numbers (keep in step with parts/bugout.scad)
DEPTH = 214          # inside, front-to-back, at the walls
RAMP_IN = 11         # ramp run on this axis: (214 - 192) / 2
RAMP_H = 10
WALL_T = 5
BASE_D = 50
BASE_LIP = 2
LID_D = 27
HINGE = (-8, BASE_D)  # hinge pin, outside the back wall at the seam
ANT_L = 110           # antenna length as drawn (not to scale)

JACK_BASE = 29           # hole centre above the base floor

OUT = os.path.dirname(os.path.abspath(__file__))

SHELL = 'fill="#cfd4da" stroke="#444" stroke-width="0.8"'
RED = "#c0392b"
GREEN = "#1e8449"
BLUE = "#1f5fa8"


class Panel:
    """A drawing area with z pointing up. (ox, oy) is where (0, 0) lands."""

    def __init__(self, ox, oy):
        self.ox, self.oy = ox, oy
        self.parts = []

    def p(self, x, z):
        return f"{self.ox + x:.1f},{self.oy - z:.1f}"

    def poly(self, pts, attrs):
        self.parts.append(f'<polygon points="{" ".join(self.p(*q) for q in pts)}" {attrs}/>')

    def line(self, pts, colour="#000", width=1.2, dash=None, extra=""):
        d = f' stroke-dasharray="{dash}"' if dash else ""
        self.parts.append(
            f'<polyline points="{" ".join(self.p(*q) for q in pts)}" fill="none" '
            f'stroke="{colour}" stroke-width="{width}" stroke-linecap="round" '
            f'stroke-linejoin="round"{d} {extra}/>')

    def circle(self, x, z, r, attrs):
        self.parts.append(f'<circle cx="{self.ox + x:.1f}" cy="{self.oy - z:.1f}" r="{r}" {attrs}/>')

    def text(self, x, z, s, size=6, colour="#222", anchor="start", weight="normal"):
        self.parts.append(
            f'<text x="{self.ox + x:.1f}" y="{self.oy - z:.1f}" font-size="{size}" '
            f'fill="{colour}" text-anchor="{anchor}" font-weight="{weight}" '
            f'font-family="DejaVu Sans, sans-serif">{s}</text>')

    def svg(self):
        return "\n".join(self.parts)


def rot(pt, deg):
    """Rotate a point about the hinge (positive = lid opens backwards)."""
    a = math.radians(deg)
    dx, dz = pt[0] - HINGE[0], pt[1] - HINGE[1]
    return (HINGE[0] + dx * math.cos(a) - dz * math.sin(a),
            HINGE[1] + dx * math.sin(a) + dz * math.cos(a))


def base_shell(pn):
    pn.poly([(-WALL_T, -WALL_T), (DEPTH + WALL_T, -WALL_T), (DEPTH + WALL_T, BASE_D),
             (DEPTH, BASE_D), (DEPTH, RAMP_H), (DEPTH - RAMP_IN, 0), (RAMP_IN, 0),
             (0, RAMP_H), (0, BASE_D), (-WALL_T, BASE_D)], SHELL)
    # base plate and radio
    pn.poly([(13, 0), (DEPTH - 13, 0), (DEPTH - 13, 5), (13, 5)], 'fill="#e8d9a8" stroke="#887" stroke-width="0.5"')
    pn.poly([(115, 5), (185, 5), (185, 33), (115, 33)], 'fill="#fff" stroke="#333" stroke-width="0.8"')
    pn.text(150, 16, "radio / SDR", 5.5, anchor="middle")


def lid_points(open_deg):
    """Lid shell outline. Closed, the lid floor is at z = 50 + 27."""
    top = BASE_D + LID_D
    pts = [(-WALL_T, BASE_D), (0, BASE_D), (0, top - RAMP_H), (RAMP_IN, top),
           (DEPTH - RAMP_IN, top), (DEPTH, top - RAMP_H), (DEPTH, BASE_D),
           (DEPTH + WALL_T, BASE_D), (DEPTH + WALL_T, top + WALL_T), (-WALL_T, top + WALL_T)]
    return [rot(q, open_deg) for q in pts]


def lid_shell(pn, open_deg):
    pn.poly(lid_points(open_deg), SHELL)
    hx, hz = HINGE
    pn.circle(hx, hz, 2.5, 'fill="#888" stroke="#333" stroke-width="0.6"')


def jack(pn, x, z, direction, colour):
    """SMA jack through a wall at (x, z) and the antenna sticking out of it."""
    dx, dz = direction
    nx, nz = -dz, dx
    # flange/nut blobs on both sides of the wall
    for s in (-1, 1):
        cx, cz = x + dx * s * 4.5, z + dz * s * 4.5
        pn.poly([(cx + nx * 4.5 - dx * 1.2, cz + nz * 4.5 - dz * 1.2),
                 (cx + nx * 4.5 + dx * 1.2, cz + nz * 4.5 + dz * 1.2),
                 (cx - nx * 4.5 + dx * 1.2, cz - nz * 4.5 + dz * 1.2),
                 (cx - nx * 4.5 - dx * 1.2, cz - nz * 4.5 - dz * 1.2)],
                f'fill="{colour}" stroke="#222" stroke-width="0.4"')


def antenna(pn, pts, dash=None):
    pn.line(pts, "#111", 3 if dash else 4, dash)


def backer(pn, pts):
    pn.poly(pts, 'fill="#f5b041" stroke="#7e5109" stroke-width="0.5"')


def svg_doc(w, h, body, title):
    return f"""<?xml version="1.0" encoding="UTF-8"?>
<svg xmlns="http://www.w3.org/2000/svg" width="{w * 2}" height="{h * 2}" viewBox="0 0 {w} {h}">
<rect width="{w}" height="{h}" fill="#fff"/>
<text x="10" y="14" font-size="9" font-weight="bold" font-family="DejaVu Sans, sans-serif">{title}</text>
{body}
</svg>
"""


def legend(pn, x, z):
    items = [("#cfd4da", "case shell (5 mm wall)"), ("#f5b041", "printed backer (3 mm)"),
             ("#e8d9a8", "base plate")]
    for i, (c, t) in enumerate(items):
        pn.poly([(x, z - i * 9), (x + 6, z - i * 9), (x + 6, z - i * 9 + 5), (x, z - i * 9 + 5)],
                f'fill="{c}" stroke="#555" stroke-width="0.4"')
        pn.text(x + 9, z - i * 9, t, 5)


# ---------------------------------------------------------------- option A
def option_a():
    W, H = 780, 470
    op = Panel(70, 440)   # lid open
    sh = Panel(370, 300)  # lid shut
    for pn, deg in ((op, 95), (sh, 0)):
        base_shell(pn)
        lid_shell(pn, deg)
        # jack in the lid's front wall, 8.5 mm below the rim
        jz = BASE_D + 8.5
        j = rot((DEPTH + WALL_T / 2, jz), deg)
        out = rot((DEPTH + WALL_T + 1, jz), deg)
        d = ((out[0] - j[0]), (out[1] - j[1]))
        n = math.hypot(*d)
        d = (d[0] / n, d[1] / n)
        backer(pn, [rot(q, deg) for q in [(DEPTH - 3, BASE_D + 1.5), (DEPTH, BASE_D + 1.5),
                                          (DEPTH, BASE_D + 15.5), (DEPTH - 3, BASE_D + 15.5)]])
        jack(pn, j[0], j[1], d, BLUE)
        tip = (j[0] + d[0] * (ANT_L + 8), j[1] + d[1] * (ANT_L + 8))
        antenna(pn, [(j[0] + d[0] * 6, j[1] + d[1] * 6), tip])
        # coax: radio -> back wall -> across hinge -> up the lid -> jack
        inner = rot((DEPTH - 6, jz), deg)
        mid1 = rot((150, BASE_D + 6), deg)
        mid2 = rot((30, BASE_D + 6), deg)
        hz = HINGE
        pn.line([(115, 25), (60, 12), (12, 12), (6, 30), (4, 44), (hz[0] + 6, hz[1] + 3),
                 mid2, mid1, inner], RED, 1.6)
        pn.circle(hz[0] + 4, hz[1] + 2, 9, f'fill="none" stroke="{RED}" stroke-width="0.8" stroke-dasharray="2,1.5"')

    op.text(60, 380, "LID OPEN (in use)", 7, weight="bold")
    op.text(10, 300, "antennas stand", 5.5, BLUE)
    op.text(10, 293, "vertical", 5.5, BLUE)
    op.text(20, 60, "coax bends here", 5.5, RED)
    op.text(20, 53, "every open/close", 5.5, RED)
    op.text(20, 160, "lid, 27 mm deep", 5.5, anchor="start")
    op.text(20, 153, "(display lives here)", 5, "#555")
    op.text(30, -14, "hinge side (back)", 5, "#555")
    op.text(DEPTH, -14, "front", 5, "#555", anchor="end")

    sh.text(-10, 160, "LID SHUT", 7, weight="bold")
    sh.text(DEPTH + 14, BASE_D + 22, "antennas point", 5.5, BLUE)
    sh.text(DEPTH + 14, BASE_D + 15, "forward (or remove)", 5.5, BLUE)
    sh.text(0, -14, "jacks 8.5 mm below the lid rim, in a 17 mm flat band", 5, "#555")
    legend(sh, 0, -40)
    sh.text(0, -75, "red = RG316 coax pigtail", 5, RED)
    sh.text(0, -84, "Section front-to-back, hinge on the left.", 5, "#555")
    sh.text(0, -92, "Shell to scale; radio and antennas schematic.", 5, "#555")
    body = op.svg() + "\n" + sh.svg()
    return svg_doc(W, H, body, "Option A: antenna jacks in the LID wall, opposite the hinge")


# ---------------------------------------------------------------- option B
def option_b():
    W, H = 780, 470
    op = Panel(70, 440)
    sh = Panel(370, 300)
    for pn, deg in ((op, 95), (sh, 0)):
        base_shell(pn)
        lid_shell(pn, deg)
        jx, jz = DEPTH + WALL_T / 2, JACK_BASE
        backer(pn, [(DEPTH - 3, jz - 7), (DEPTH, jz - 7), (DEPTH, jz + 7), (DEPTH - 3, jz + 7)])
        jack(pn, jx, jz, (1, 0), BLUE)
        # straight antenna, and an articulated one bent up 90 degrees
        antenna(pn, [(jx + 6, jz), (jx + 6 + ANT_L * 0.55, jz)])
        antenna(pn, [(jx + 6, jz), (jx + 18, jz), (jx + 18, jz + ANT_L)], dash="9,5")
        pn.line([(185, 22), (DEPTH - 6, jz)], RED, 1.6)

    op.text(60, 380, "LID OPEN (in use)", 7, weight="bold")
    op.text(DEPTH + 26, 125, "articulated antenna", 5.5, BLUE)
    op.text(DEPTH + 26, 118, "folded up (dashed)", 5.5, BLUE)
    op.text(DEPTH + 26, 12, "straight antenna", 5.5, BLUE)
    op.text(DEPTH + 26, 5, "points forward", 5.5, BLUE)
    op.text(150, 45, "short pigtail,", 5.5, RED, anchor="middle")
    op.text(150, 38, "nothing crosses the hinge", 5.5, RED, anchor="middle")
    op.text(30, -14, "hinge side (back)", 5, "#555")
    op.text(DEPTH, -14, "front", 5, "#555", anchor="end")

    sh.text(-10, 160, "LID SHUT", 7, weight="bold")
    sh.text(DEPTH + 26, 125, "still connected,", 5.5, BLUE)
    sh.text(DEPTH + 26, 118, "radio sealed inside", 5.5, BLUE)
    sh.text(0, -14, "jacks 29 mm above the base floor, in a 38 mm flat band", 5, "#555")
    legend(sh, 0, -40)
    sh.text(0, -75, "red = RG316 coax pigtail", 5, RED)
    sh.text(0, -84, "Section front-to-back, hinge on the left.", 5, "#555")
    sh.text(0, -92, "Shell to scale; radio and antennas schematic.", 5, "#555")
    body = op.svg() + "\n" + sh.svg()
    return svg_doc(W, H, body, "Option B: antenna jacks in the BASE wall, opposite the hinge")


# ---------------------------------------------- what "clear width" means
def clear_width():
    W, H = 640, 260
    body = []
    # front elevation of the closed case, as you stand in front of it
    pn = Panel(40, 130)
    L = 242 + 2 * WALL_T
    base_h = BASE_D + WALL_T
    lid_h = LID_D + WALL_T
    pn.poly([(0, 0), (L, 0), (L, base_h), (0, base_h)], SHELL)
    pn.poly([(0, base_h), (L, base_h), (L, base_h + lid_h), (0, base_h + lid_h)], SHELL)
    pn.line([(0, base_h), (L, base_h)], "#333", 1.2)
    # latches straddling the seam, handle mounts on the base
    for x in (35, L - 35):
        pn.poly([(x - 14, base_h - 18), (x + 14, base_h - 18), (x + 14, base_h + 12), (x - 14, base_h + 12)],
                'fill="#7f8c8d" stroke="#222" stroke-width="0.6"')
        pn.text(x, base_h + 18, "latch", 5, anchor="middle")
    for x in (L / 2 - 45, L / 2 + 45):
        pn.poly([(x - 8, base_h - 14), (x + 8, base_h - 14), (x + 8, base_h - 2), (x - 8, base_h - 2)],
                'fill="#566573" stroke="#222" stroke-width="0.6"')
    pn.line([(L / 2 - 45, base_h - 14), (L / 2 - 40, base_h - 30), (L / 2 + 40, base_h - 30),
             (L / 2 + 45, base_h - 14)], "#222", 3)
    pn.text(L / 2, base_h - 38, "handle (hangs down)", 5, anchor="middle")
    pn.text(L / 2 - 45, base_h - 9, "mount", 4.2, "#fff", anchor="middle")
    pn.text(L / 2 + 45, base_h - 9, "mount", 4.2, "#fff", anchor="middle")
    # the clear gap between the left latch and left handle mount
    x0, x1 = 35 + 14, L / 2 - 45 - 8
    pn.line([(x0, 14), (x1, 14)], GREEN, 1)
    pn.line([(x0, 10), (x0, 18)], GREEN, 1)
    pn.line([(x1, 10), (x1, 18)], GREEN, 1)
    pn.text((x0 + x1) / 2, 4, "this gap? (A)", 5.5, GREEN, anchor="middle", weight="bold")
    pn.text(L / 2, base_h + lid_h + 10, "FRONT of the closed case (the side opposite the hinges)", 6.5,
            anchor="middle", weight="bold")
    pn.text(L / 2, -12, "Hardware positions are a guess at a typical case. Yours will differ: that's what I'm asking.",
            5, "#555", anchor="middle")
    body.append(pn.svg())

    # what the three jacks need
    q = Panel(330, 130)
    q.text(0, 95, "What the 3 jacks need on the OUTSIDE of the wall", 6.5, weight="bold")
    q.poly([(0, 20), (80, 20), (80, 40), (0, 40)], f'fill="#d5f5e3" stroke="{GREEN}" stroke-width="0.8" stroke-dasharray="3,2"')
    for i in range(3):
        q.circle(15 + 25 * i, 30, 3.25, 'fill="#fff" stroke="#222" stroke-width="0.6"')
        q.circle(15 + 25 * i, 30, 6, f'fill="none" stroke="{BLUE}" stroke-width="0.5"')
    q.line([(0, 48), (80, 48)], GREEN, 0.8)
    q.text(40, 52, "about 80 mm", 5.5, GREEN, anchor="middle")
    q.text(86, 28, "~20 mm", 5.5, GREEN)
    q.text(0, 10, "A flat patch, no ribs, feet, logos or hardware,", 5.5)
    q.text(0, 3, "with room to get fingers or a spanner on each nut.", 5.5)
    q.text(0, -10, "Height on the wall (inside floor = 0):", 5.5, weight="bold")
    q.text(0, -18, "  base: anywhere 10-48 mm up (holes at 29 mm)", 5.5)
    q.text(0, -26, "  lid:  10-27 mm up (holes 8.5 mm below the rim)", 5.5)
    q.text(0, -40, "Questions:", 5.5, weight="bold")
    q.text(0, -48, "(A) Is there an 80 mm wide flat gap like this between", 5.5)
    q.text(0, -55, "     the hardware on the front? If so, how wide is it?", 5.5)
    q.text(0, -63, "(B) If not: are the two END walls clear? Those are", 5.5)
    q.text(0, -70, "     often the easiest place for the jacks.", 5.5)
    q.text(0, -80, "A photo of the front and one end works too.", 5.5, BLUE)
    body.append(q.svg())
    return svg_doc(W, H, "\n".join(body), 'What "clear width" means: room on the outside of the wall for the jacks')


# ------------------------------------- option C: back wall vs end wall
KNUCKLE = 20   # typical: antenna hinge ~15-25 mm out from the wall face


def option_c():
    W, H = 800, 500
    body = []
    # left: side section, hinge on the left as in A and B
    sec = Panel(170, 450)
    for deg, ghost in ((110, True), (95, False)):
        pts = lid_points(deg)
        sec.poly(pts, 'fill="none" stroke="#999" stroke-width="0.7" stroke-dasharray="3,2"' if ghost else SHELL)
    base_shell(sec)
    hx, hz = HINGE
    sec.circle(hx, hz, 2.5, 'fill="#888" stroke="#333" stroke-width="0.6"')
    jz = JACK_BASE
    backer(sec, [(0, jz - 7), (3, jz - 7), (3, jz + 7), (0, jz + 7)])
    jack(sec, -WALL_T / 2, jz, (-1, 0), BLUE)
    kx = -WALL_T - KNUCKLE
    antenna(sec, [(-WALL_T - 6, jz), (kx, jz), (kx, jz + ANT_L)])           # folded up
    sec.circle(kx, 51, 7, f'fill="none" stroke="{RED}" stroke-width="1.4"')
    antenna(sec, [(kx, jz), (kx - ANT_L * 0.7, jz)], dash="9,5")            # folded flat
    sec.text(60, 330, "BACK WALL, lid open", 7, weight="bold", anchor="middle")
    sec.text(60, 322, "(side section, hinge on the left)", 5, "#555", anchor="middle")
    sec.text(-150, 75, "lid hits the folded-up", 5.5, RED)
    sec.text(-150, 68, "antenna here", 5.5, RED)
    sec.line([(-95, 66), (kx - 6, 54)], RED, 0.7)
    sec.text(kx + 4, jz + ANT_L - 4, "folded up", 5.5, BLUE)
    sec.text(-160, 18, "folded flat: passes under", 5.5, BLUE)
    sec.text(-160, 11, "the lid (up to ~120°)", 5.5, BLUE)
    sec.text(20, 200, "lid at 95°", 5.5)
    sec.text(-150, 230, "lid at 110°", 5, "#777")
    sec.text(-150, 223, "(dashed)", 5, "#777")
    sec.text(5, -14, "back", 5, "#555")
    sec.text(DEPTH, -14, "front", 5, "#555", anchor="end")
    body.append(sec.svg())

    # right: front elevation, jacks on the right-hand END wall
    fe = Panel(450, 450)
    L = 242 + 2 * WALL_T
    base_h = BASE_D + WALL_T
    s = 0.62  # shrink to fit
    def r(x0, z0, x1, z1, attrs):
        fe.poly([(x0 * s, z0 * s), (x1 * s, z0 * s), (x1 * s, z1 * s), (x0 * s, z1 * s)], attrs)
    r(0, 0, L, base_h, SHELL)
    r(0, base_h, L, base_h + 214 + 2 * WALL_T, SHELL)          # lid, open, seen from the front
    r(20, base_h + 25, L - 20, base_h + 195, 'fill="#2c3e50" stroke="#111" stroke-width="0.6"')
    fe.text(L * s / 2, (base_h + 110) * s, "display", 6, "#fff", anchor="middle")
    jx = (L + 4) * s
    for i, dz in enumerate((0,)):
        fe.poly([(L * s, (jz + WALL_T) * s - 3), (L * s + 4, (jz + WALL_T) * s - 3),
                 (L * s + 4, (jz + WALL_T) * s + 3), (L * s, (jz + WALL_T) * s + 3)],
                f'fill="{BLUE}" stroke="#222" stroke-width="0.4"')
    kx = L * s + KNUCKLE * s + 4
    antenna(fe, [(L * s + 4, (jz + WALL_T) * s), (kx, (jz + WALL_T) * s), (kx, (jz + WALL_T + ANT_L * 1.6) * s)])
    fe.text(L * s / 2, (base_h + 240) * s, "END WALL, lid open", 7, weight="bold", anchor="middle")
    fe.text(L * s / 2, (base_h + 240) * s - 8, "(seen from the front)", 5, "#555", anchor="middle")
    fe.text(kx + 6, 150, "folded up beside", 5.5, BLUE)
    fe.text(kx + 6, 143, "the lid: clear at", 5.5, BLUE)
    fe.text(kx + 6, 136, "any lid angle", 5.5, BLUE)
    fe.text(L * s / 2, 12, "base", 6, anchor="middle")
    fe.text(0, -14, "The lid swings in the plane of the end wall,", 5, "#555")
    fe.text(0, -21, "so it never crosses in front of the jacks.", 5, "#555")
    fe.text(0, -28, "3 jacks run front-to-back along the end wall.", 5, "#555")
    body.append(fe.svg())

    note = Panel(10, 490)
    note.text(0, 0, f"Lid and base to scale (hinge pin assumed 3 mm outside the back wall at the seam). "
                    f"Antenna hinge {KNUCKLE} mm out from the wall, typical for folding SMA antennas.", 5, "#555")
    body.append(note.svg())
    return svg_doc(W, H, "\n".join(body), "Option C: base BACK wall (between the hinges) vs base END wall")


if __name__ == "__main__":
    for name, fn in (("antenna_option_a_lid", option_a), ("antenna_option_b_base", option_b),
                     ("antenna_clear_width", clear_width),
                     ("antenna_option_c_back_vs_end", option_c)):
        with open(os.path.join(OUT, name + ".svg"), "w") as f:
            f.write(fn())
        print("wrote", name + ".svg")
