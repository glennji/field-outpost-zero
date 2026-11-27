#!/usr/bin/env python3
"""Draw the FO:Z build diagrams (GLE-192) as SVG.

    build_system.svg  - what connects to what: power, USB/serial, video, RF,
                        with the voltage on every link.
    build_layout.svg  - top-down plan of the base and the opened lid, to scale,
                        with each printed part on the 20 mm grid.

Dimensions come from parts/*.scad (keep in step). Solid outlines are parts
that exist or are decided; dashed outlines are still open (task named).

    python3 docs/diagrams/build_diagram.py     # writes *.svg next to this file
    rsvg-convert -z 2 -o x.png x.svg           # PNG, if wanted
"""
import math
import os

OUT = os.path.dirname(os.path.abspath(__file__))
FONT = 'font-family="DejaVu Sans, sans-serif"'

POWER = "#c0392b"   # red
DATA = "#1f5fa8"    # blue
VIDEO = "#7d3c98"   # purple
RF = "#1e8449"      # green
GREY = "#555"


class Svg:
    def __init__(self, w, h):
        self.w, self.h = w, h
        self.parts = []

    def add(self, s):
        self.parts.append(s)

    def rect(self, x, y, w, h, fill="#fff", stroke="#333", sw=1.2, dash=None, r=4):
        d = f' stroke-dasharray="{dash}"' if dash else ""
        self.add(f'<rect x="{x:.1f}" y="{y:.1f}" width="{w:.1f}" height="{h:.1f}" rx="{r}" '
                 f'fill="{fill}" stroke="{stroke}" stroke-width="{sw}"{d}/>')

    def line(self, pts, colour="#000", width=2, dash=None, arrow=False):
        d = f' stroke-dasharray="{dash}"' if dash else ""
        m = f' marker-end="url(#arr-{colour[1:]})"' if arrow else ""
        p = " ".join(f"{x:.1f},{y:.1f}" for x, y in pts)
        self.add(f'<polyline points="{p}" fill="none" stroke="{colour}" stroke-width="{width}" '
                 f'stroke-linejoin="round"{d}{m}/>')

    def text(self, x, y, s, size=11, colour="#222", anchor="start", weight="normal", italic=False, halo=None):
        st = ' font-style="italic"' if italic else ""
        if halo:
            st += f' stroke="{halo}" stroke-width="3" paint-order="stroke"'
        for i, ln in enumerate(s.split("\n")):
            self.add(f'<text x="{x:.1f}" y="{y + i * size * 1.25:.1f}" font-size="{size}" '
                     f'fill="{colour}" text-anchor="{anchor}" font-weight="{weight}"{st} {FONT}>'
                     f'{esc(ln)}</text>')

    def write(self, name):
        markers = "".join(
            f'<marker id="arr-{c[1:]}" viewBox="0 0 10 10" refX="9" refY="5" markerWidth="7" '
            f'markerHeight="7" orient="auto-start-reverse"><path d="M0,0 L10,5 L0,10 z" fill="{c}"/></marker>'
            for c in (POWER, DATA, VIDEO, RF, GREY))
        body = "\n".join(self.parts)
        svg = (f'<svg xmlns="http://www.w3.org/2000/svg" width="{self.w}" height="{self.h}" '
               f'viewBox="0 0 {self.w} {self.h}">\n<defs>{markers}</defs>\n'
               f'<rect width="100%" height="100%" fill="#fbfbf8"/>\n{body}\n</svg>\n')
        with open(os.path.join(OUT, name), "w") as f:
            f.write(svg)
        print("wrote", name)


def esc(s):
    return s.replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;")


def box(s, x, y, w, h, title, lines="", tbd=None, fill="#fff"):
    """A component box. tbd = task id string if the part isn't decided yet."""
    s.rect(x, y, w, h, fill=fill, dash="6 4" if tbd else None)
    s.text(x + 8, y + 18, title, size=12, weight="bold")
    if lines:
        s.text(x + 8, y + 34, lines, size=10, colour="#333")
    if tbd:
        s.text(x + w - 6, y + h - 6, f"TBD: {tbd}", size=9, colour="#a04000", anchor="end", italic=True)


def label(s, x, y, txt, colour, anchor="middle"):
    s.text(x, y, txt, size=10, colour=colour, anchor=anchor, weight="bold")


# ---------------------------------------------------------------------------
# 1. System / wiring diagram
# ---------------------------------------------------------------------------
def system():
    s = Svg(1180, 800)
    s.text(20, 32, "FO:Z build diagram 1 of 2: system wiring", size=20, weight="bold")
    s.text(20, 52, "What plugs into what, with the voltage on every link. "
                   "Dashed = not decided yet (task in brackets). Not to scale.", size=11, colour=GREY)

    # Case outlines: base (bottom) and lid (top right).
    s.rect(250, 80, 610, 560, fill="#eef1f4", stroke="#889", sw=1.5, r=14)
    s.text(262, 100, "BASE (50 mm deep, keep contents under 48 mm)", size=11, colour="#556", weight="bold")
    s.rect(880, 80, 280, 560, fill="#f4eef4", stroke="#989", sw=1.5, r=14)
    s.text(892, 100, "LID (27 mm deep)", size=11, colour="#656", weight="bold")
    # End wall with bulkheads, on the left of the base.
    s.rect(236, 150, 16, 260, fill="#cfd4da", stroke="#444", r=2)
    s.text(244, 430, "base end wall", size=9, colour=GREY, anchor="middle")
    s.text(244, 442, "5 mm", size=9, colour=GREY, anchor="middle")

    # Outside: antennas.
    s.text(20, 120, "OUTSIDE", size=11, colour=GREY, weight="bold")
    ants = [(185, "SDR antenna", "wideband / ADS-B", False),
            (275, "LoRa antenna", "915 MHz (AU915)", False),
            (365, "Spare jack", "future SDR / GPS / TX", True)]
    for y, t, sub, spare in ants:
        box(s, 20, y - 28, 150, 56, t, sub, tbd="GLE-136" if spare else None)
        s.line([(170, y), (236, y)], RF, 3)
        s.add(f'<circle cx="244" cy="{y}" r="7" fill="#d4ac0d" stroke="#333"/>')
    s.text(176, 140, "SMA bulkheads x3,\nO-ring outside,\ndust caps", size=9, colour=RF)

    # Radios.
    box(s, 300, 150, 190, 78, "RTL-SDR Blog V3/V4", "in dongle_clip\n~300 mA, runs warm", tbd="GLE-129")
    box(s, 300, 245, 190, 78, "Heltec V3 (ESP32-S3)", "LoRa SX1262, 3.3 V logic\nmount: TBD clip", tbd="GLE-140")
    s.line([(252, 185), (300, 185)], RF, 3)
    s.line([(252, 275), (300, 275)], RF, 3)
    label(s, 276, 178, "RG316", RF)
    label(s, 276, 268, "RG316", RF)
    s.text(300, 342, "Heltec LoRa socket is a u.FL (IPEX):\nuse an SMA-female to u.FL pigtail.\n"
                     "Never transmit without an antenna on.", size=9, colour=RF)

    # Orange Pi.
    box(s, 560, 150, 250, 250, "Orange Pi 4 Pro", "in board_tray (58 x 49 holes)\n"
        "4 GB, 3-4 W idle, ~8 W peak\nthrottles ~90 C: cooling GLE-134\n"
        "boot: microSD now (GLE-133)", fill="#fffdf2")
    ports = [(240, "USB 2.0 A"), (270, "USB 2.0 A"), (300, "USB 2.0 A"),
             (330, "USB 3.0 A"), (365, "USB-C (power only)")]
    for y, t in ports:
        s.text(570, y + 4, "■ " + t, size=10, colour="#333")
    s.text(800, 244, "HDMI 2.0 ■", size=10, colour="#333", anchor="end")
    s.text(800, 304, "40-pin header ■", size=10, colour="#333", anchor="end")

    # RTL-SDR -> USB 2.0 (short shielded extension).
    s.line([(490, 190), (530, 190), (530, 240), (565, 240)], DATA, 2.5, arrow=True)
    label(s, 525, 168, "USB 2.0\n5 V", DATA)
    s.text(496, 226, "short\nshielded\nextension", size=9, colour=DATA)
    # Heltec -> USB 2.0 (option A, solid) or UART2 (option B, dashed).
    s.line([(490, 270), (565, 270)], DATA, 2.5, arrow=True)
    label(s, 525, 263, "USB-C 5 V", DATA)
    s.line([(490, 310), (515, 310), (515, 420), (830, 420), (830, 300), (808, 300)], DATA, 1.8, dash="5 4")
    s.text(520, 437, "Option B: UART2 on the 40-pin header, 3.3 V TX/RX + GND (frees a USB port)", size=9,
           colour=DATA)

    # Keyboard / touchpad.
    box(s, 300, 470, 190, 66, "Keyboard + touchpad", "USB or 2.4 GHz receiver", tbd="GLE-131")
    s.line([(490, 500), (540, 500), (540, 300), (565, 300)], DATA, 2.5, arrow=True)
    label(s, 515, 492, "USB, 5 V", DATA)
    s.text(300, 556, "USB 3.0 port radiates noise near 2.4 GHz:\nkeep the SDR and any 2.4 GHz\n"
                     "receiver on the USB 2.0 ports.", size=9, colour="#a04000")

    # Battery.
    box(s, 560, 480, 250, 80, "Anker power bank", "in strap_cradle, 5 V USB-C PD\nmust give 5 V / 3 A steady",
        tbd="GLE-132")
    s.line([(685, 480), (685, 380), (650, 380), (650, 372)], POWER, 3, arrow=True)
    label(s, 720, 455, "5 V / 3 A, USB-C", POWER)
    s.text(640, 590, "LiPo: don't crush, puncture or charge it\nwhen swollen or hot. Strap it down.", size=9,
           colour=POWER, weight="bold")
    # Charge input (faceplate).
    box(s, 300, 600, 190, 30, "faceplate: USB-C charge in", tbd=None)
    s.line([(490, 615), (600, 615), (600, 562)], POWER, 2, dash="5 4", arrow=True)
    label(s, 545, 608, "5 V", POWER)

    # Lid: display chain.
    box(s, 900, 130, 240, 90, "HDMI driver board", "on driver_tray beside panel\nmodel + power input unknown",
        tbd="GLE-131")
    box(s, 900, 300, 240, 120, "7\" LCD panel", "in lid_display (bezel + clamp)\n1024 x 600 placeholder\n"
        "panel 165 x 100 x 5 mm", tbd="GLE-131")
    s.line([(808, 244), (860, 244), (860, 175), (900, 175)], VIDEO, 3, arrow=True)
    label(s, 858, 262, "HDMI", VIDEO, anchor="end")
    s.text(820, 136, "short lead\ncrosses hinge", size=9, colour=VIDEO)
    s.line([(1020, 220), (1020, 300)], VIDEO, 3, arrow=True)
    label(s, 1066, 265, "FPC ribbon", VIDEO)
    # Driver power: unknown.
    s.line([(810, 520), (870, 520), (870, 205), (900, 205)], POWER, 2, dash="5 4", arrow=True)
    s.text(1040, 470, "Driver power is usually\n5 V (USB) or 12 V (DC).\nIf 12 V: add a boost\n"
                      "converter, or pick a 5 V\nboard. Check before\nbuying (GLE-131).", size=9,
           colour=POWER, anchor="middle")

    # Power budget table.
    tx, ty = 20, 650
    s.text(tx, ty, "Rough power budget at 5 V (estimates, measure with a USB meter):", size=11, weight="bold")
    rows = [("Orange Pi 4 Pro", "0.6-1.6 A", "README: 3-4 W idle, ~8 W peak"),
            ("RTL-SDR", "~0.3 A", "README"),
            ("Heltec V3", "~0.1-0.15 A", "estimate; more during LoRa TX"),
            ("7\" display + driver", "0.4-1 A", "estimate; depends on backlight"),
            ("Total", "~1.5-3 A", "a 3 A supply has little headroom: GLE-135 (hub), GLE-141 (soak test)")]
    for i, (a, b, c) in enumerate(rows):
        y = ty + 20 + i * 16
        w = "bold" if a == "Total" else "normal"
        s.text(tx + 10, y, a, size=10, weight=w)
        s.text(tx + 180, y, b, size=10, weight=w)
        s.text(tx + 280, y, c, size=10, colour=GREY)

    # Legend.
    lx, ly = 880, 670
    s.text(lx, ly, "Legend", size=11, weight="bold")
    for i, (c, t, d) in enumerate([(POWER, "power", None), (DATA, "USB / serial data", None),
                                   (VIDEO, "video", None), (RF, "RF coax", None),
                                   (GREY, "option / undecided", "5 4")]):
        y = ly + 18 + i * 16
        s.line([(lx, y - 4), (lx + 36, y - 4)], c, 3, dash=d)
        s.text(lx + 44, y, t, size=10)
    s.write("build_system.svg")


# ---------------------------------------------------------------------------
# 2. Top-down layout, to scale
# ---------------------------------------------------------------------------
# From parts/bugout.scad and the part files.
PITCH = 20
FLOOR_W, FLOOR_D = 224, 192      # case floor
WALL_W, WALL_D = 242, 214        # case walls
PLATE_W, PLATE_D = 222, 190      # base_plate / lid_plate
GX, GY = 11, 9                   # grid holes


def layout():
    k = 2.2                          # px per mm
    s = Svg(1180, 1200)
    s.text(20, 32, "FO:Z build diagram 2 of 2: layout, top-down, to scale", size=20, weight="bold")
    s.text(20, 52, "Lid opened back 180° about the hinge, so the two hinge edges meet in the middle. "
                   "Parts snap to the 20 mm grid; this is a starting layout, not a fixed one.",
           size=11, colour=GREY)

    def case(ox, oy, name, depth):
        """Draw case walls, floor and grid. Returns a cell->px helper."""
        s.rect(ox, oy, WALL_W * k, WALL_D * k, fill="#dde2e7", stroke="#444", sw=2, r=12 * k)
        fx, fy = ox + (WALL_W - FLOOR_W) / 2 * k, oy + (WALL_D - FLOOR_D) / 2 * k
        s.rect(fx, fy, FLOOR_W * k, FLOOR_D * k, fill="#e9ecef", stroke="#99a", sw=1, r=6 * k)
        px, py = ox + (WALL_W - PLATE_W) / 2 * k, oy + (WALL_D - PLATE_D) / 2 * k
        s.rect(px, py, PLATE_W * k, PLATE_D * k, fill="#efe6c8", stroke="#887", sw=1, r=5 * k)
        # Grid holes, centred on the plate.
        gx0 = px + (PLATE_W - (GX - 1) * PITCH) / 2 * k
        gy0 = py + (PLATE_D - (GY - 1) * PITCH) / 2 * k
        for i in range(GX):
            for j in range(GY):
                s.add(f'<circle cx="{gx0 + i * PITCH * k:.1f}" cy="{gy0 + j * PITCH * k:.1f}" r="2.6" '
                      f'fill="#fff" stroke="#998" stroke-width="0.8"/>')
        s.text(ox + WALL_W * k + 8, oy + 16, name, size=13, weight="bold")
        s.text(ox + WALL_W * k + 8, oy + 32, f"inside {WALL_W} x {WALL_D} mm\n"
               f"floor {FLOOR_W} x {FLOOR_D}, 10 mm ramp\n{depth} mm deep\n"
               f"plate {PLATE_W} x {PLATE_D}, {GX} x {GY} grid", size=10, colour=GREY)
        cx0 = gx0 - PITCH / 2 * k
        cy0 = gy0 - PITCH / 2 * k

        def cell(c, r, w, h):
            """Pixel rect for a footprint w x h cells at column c, row r (row 0 = top)."""
            return cx0 + c * PITCH * k, cy0 + r * PITCH * k, w * PITCH * k, h * PITCH * k
        return cell

    def part(rect, title, sub="", fill="#fff", tbd=None, inset=3):
        x, y, w, h = rect
        x, y, w, h = x + inset, y + inset, w - 2 * inset, h - 2 * inset
        s.rect(x, y, w, h, fill=fill, stroke="#333", sw=1.4, dash="6 4" if tbd else None, r=4)
        s.text(x + w / 2, y + h / 2 - (6 if sub else -4), title, size=11, weight="bold", anchor="middle")
        if sub:
            s.text(x + w / 2, y + h / 2 + 10, sub, size=9, colour="#333", anchor="middle")
        if tbd:
            s.text(x + w - 4, y + h - 5, tbd, size=8, colour="#a04000", anchor="end", italic=True)

    ox = 40
    # ---- Lid (top), hinge edge at the bottom.
    lid_y = 90
    lid = case(ox, lid_y, "LID (opened)", 27)
    # lid_display: 185 x 120 module, ears on a 200 mm span: 10 x 6 cells, the six rows away from the hinge.
    part(lid(0, 0, 10, 6), "lid_display", "7\" panel in bezel + clamp, 185 x 120 mm\nface 17 mm above lid floor",
         fill="#e8dff5", tbd="panel GLE-131")
    part(lid(0, 6, 4, 3), "driver_tray", "80 mm placeholder", fill="#e8dff5", tbd="GLE-131")
    s.text(ox + WALL_W * k + 8, lid_y + 150, "Open issue: only 3 rows\n(60 mm) are left by the\nhinge, the "
           "placeholder\ndriver tray is 80 mm.\nRe-check when the driver\nboard is measured.", size=10,
           colour="#a04000")

    # ---- Hinge.
    hinge_y = lid_y + WALL_D * k + 14
    s.line([(ox - 10, hinge_y), (ox + WALL_W * k + 10, hinge_y)], GREY, 2, dash="10 5")
    s.text(ox + WALL_W * k + 8, hinge_y + 4, "HINGE (back wall)", size=11, colour=GREY, weight="bold")

    # ---- Base (bottom), hinge (back) edge at the top, front/latches at the bottom.
    base_y = hinge_y + 14
    base = case(ox, base_y, "BASE", "50 (48 usable)")
    part(base(0, 0, 5, 4), "board_tray", "Orange Pi 4 Pro\n97 x 64 mm", fill="#fff6d5")
    part(base(6, 0, 3, 2), "Heltec V3", "clip TBD", fill="#dff0e3", tbd="GLE-140")
    part(base(9, 1, 2, 2), "dongle_clip", "RTL-SDR", fill="#dff0e3", tbd="GLE-129")
    part(base(0, 5, 8, 4), "strap_cradle", "Anker pack, 152 x 72 inside\nopen end → USB ports",
         fill="#f9dedc", tbd="pack GLE-132")
    # Faceplate: a vertical panel, so a thin strip in plan; on posts at the cradle's open end.
    fx, fy, fw, fh = base(8, 5, 1, 4)
    s.rect(fx + fw / 2 - 3, fy + 4, 6, fh - 8, fill="#bbb", stroke="#333", sw=1, r=1)
    s.text(fx + fw / 2 + 12, fy + fh / 2 - 20, "faceplate\n80 x 40,\nUSB-C\ncharge\nin", size=9,
           colour="#333", halo="#efe6c8")

    # Antenna bulkheads on the right-hand end wall.
    bx = ox + WALL_W * k + 2
    for i in range(3):
        cy = base_y + (WALL_D / 2 - 25 + i * 25) * k
        s.add(f'<rect x="{bx - 9:.1f}" y="{cy - 7:.1f}" width="16" height="14" fill="#d4ac0d" stroke="#333"/>')
    s.text(bx + 14, base_y + (WALL_D / 2 + 45) * k, "3 x SMA bulkhead\non the end wall\n29 mm above floor\n"
           "(lid_antenna backer)", size=10, colour=RF)
    # Coax runs (schematic).
    _, ry, _, _ = base(9, 1, 2, 2)
    dx, dy, dw, dh = base(9, 1, 2, 2)
    s.line([(dx + dw - 3, dy + dh / 2), (bx - 9, base_y + (WALL_D / 2 - 25) * k)], RF, 2.5)
    hx, hy, hw, hh = base(6, 0, 3, 2)
    s.line([(hx + hw / 2, hy + hh - 3), (hx + hw / 2, base_y + WALL_D / 2 * k),
            (bx - 9, base_y + WALL_D / 2 * k)], RF, 2.5)
    # USB / power (schematic).
    px_, py_, pw_, ph_ = base(0, 0, 5, 4)
    s.line([(dx + 4, dy + dh / 2), (px_ + pw_ - 3, py_ + ph_ / 2 + 10)], DATA, 2, arrow=True)
    s.line([(hx + 3, hy + hh / 2), (px_ + pw_ - 3, hy + hh / 2)], DATA, 2, arrow=True)
    cx_, cy_, cw_, ch_ = base(0, 5, 8, 4)
    s.line([(cx_ + 40, cy_ + 3), (cx_ + 40, py_ + ph_ - 3)], POWER, 2.5, arrow=True)
    s.text(cx_ + 48, cy_ - 8, "USB-C 5 V / 3 A", size=10, colour=POWER, weight="bold")
    # HDMI across the hinge, from the Pi to the driver.
    _, ly2, _, lh2 = lid(0, 6, 4, 3)
    s.line([(px_ + 120, py_ + 3), (px_ + 120, ly2 + lh2 - 3)], VIDEO, 2.5, arrow=True)
    s.text(px_ + 128, hinge_y + 4, "HDMI lead over the hinge", size=10, colour=VIDEO, weight="bold", halo="#fbfbf8")

    s.text(ox, base_y + WALL_D * k + 22, "FRONT (latches, handle)", size=11, colour=GREY, weight="bold")

    # Height notes.
    ny = base_y + WALL_D * k + 52
    s.text(ox, ny, "Height limits (from bugout.scad):", size=11, weight="bold")
    s.text(ox, ny + 18, "Base: everything stays under 48 mm above the floor = 43 mm above the 5 mm base plate. "
           "Faceplates 40 mm max.\nLid: display stack 17 mm above the lid floor, 10 mm below the rim. "
           "Driver board can't go behind the panel (~30 mm stack).\nHeat: keep the Anker pack off the board tray vents and leave air over the SoC "
           "(cooling choice: GLE-134).",
           size=10, colour="#333")
    s.write("build_layout.svg")


if __name__ == "__main__":
    system()
    layout()
