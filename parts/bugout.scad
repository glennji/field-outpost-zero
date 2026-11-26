// bugout.scad - shared library for the Bugout SDR mounting system.
//
// Everything mounts on a 20 mm grid of M3 holes. Base tiles carry captive
// M3 nuts underneath, so any bracket with grid-spaced slots can be bolted
// anywhere on the floor with M3 x 8-12 mm screws.
//
// Include this from part files with:  include <bugout.scad>

$fn = 48;

// ---- Grid and hardware ---------------------------------------------------
PITCH      = 20;     // grid spacing, mm
M3_CLEAR   = 3.4;    // M3 clearance hole
M3_HEAD_D  = 6.2;    // M3 socket head counterbore
M3_HEAD_H  = 3.2;
M3_NUT_AF  = 5.7;    // M3 nut across flats, with print clearance
M3_NUT_H   = 2.6;
M3_INSERT  = 4.2;    // hole for M3 heat-set insert (if you prefer inserts)

// ---- Printing ------------------------------------------------------------
WALL   = 2.4;        // default wall, a multiple of a 0.4 nozzle
CHAMF  = 0.8;        // edge chamfer

// ---- Helpers -------------------------------------------------------------

// Hexagon prism for a nut trap, flats aligned with X.
module nut_trap(h = M3_NUT_H, af = M3_NUT_AF) {
    cylinder(d = af / cos(30), h = h, $fn = 6);
}

// Through hole for M3, optionally with counterbore at the top (z = h).
module m3_hole(h, counterbore = false) {
    translate([0, 0, -0.01]) cylinder(d = M3_CLEAR, h = h + 0.02);
    if (counterbore)
        translate([0, 0, h - M3_HEAD_H]) cylinder(d = M3_HEAD_D, h = M3_HEAD_H + 0.01);
}

// Slot of length len (centre to centre) along X, for M3.
module m3_slot(len, h, d = M3_CLEAR) {
    translate([0, 0, -0.01]) hull() {
        cylinder(d = d, h = h + 0.02);
        translate([len, 0, 0]) cylinder(d = d, h = h + 0.02);
    }
}

// Rounded rectangle plate, corner radius r, origin at the corner.
module rplate(w, d, h, r = 3) {
    r2 = min(r, w / 2 - 0.01, d / 2 - 0.01);
    translate([r2, r2, 0]) linear_extrude(h)
        offset(r = r2) square([w - 2 * r2, d - 2 * r2]);
}

// Grid of points, nx by ny, starting at (x0, y0).
module grid(nx, ny, x0 = 0, y0 = 0, p = PITCH) {
    for (i = [0 : nx - 1], j = [0 : ny - 1])
        translate([x0 + i * p, y0 + j * p, 0]) children();
}

// Mounting foot: a plate with M3 slots on the grid, so any part can be
// bolted down and slid up to one pitch along X. Footprint nx x ny cells.
// With counterbore = true the screw heads sit flush with the top (h >= 6),
// so a battery or dongle can sit directly on the foot.
module grid_foot(nx, ny, h = 4, counterbore = false) {
    difference() {
        rplate(nx * PITCH, ny * PITCH, h);
        for (j = [0 : ny - 1])
            translate([PITCH / 2, PITCH / 2 + j * PITCH, 0]) {
                m3_slot((nx - 1) * PITCH, h);
                if (counterbore)
                    translate([0, 0, h - M3_HEAD_H])
                        m3_slot((nx - 1) * PITCH, M3_HEAD_H, M3_HEAD_D);
            }
    }
}

// Velcro / strap slot through a wall, slot width sw, height sh.
module strap_slot(sw = 22, sh = 3, depth = 20) {
    translate([-sw / 2, -depth / 2, 0]) cube([sw, depth, sh]);
}

// ---- Case interior (measured by glennji, 2026-11-26) ----------------------
// Lid and base have the same inside shape, from the bottom up:
//   floor   224 x 192 mm, R6 corners
//   "ramp"  a 10 mm tall fillet/chamfer from the floor up to the walls
//   walls   vertical, 242 x 214 mm, R12 corners
// So the ramp runs (242-224)/2 = 9 mm in on the long sides and
// (214-192)/2 = 11 mm on the short sides, which suggests a ~45 degree, R10-ish cove.
// Anything below CASE_RAMP_H must fit the floor outline. Above it you get
// the full wall outline.
CASE_FLOOR_W = 224;
CASE_FLOOR_D = 192;
CASE_FLOOR_R = 6;
CASE_WALL_W  = 242;
CASE_WALL_D  = 214;
CASE_WALL_R  = 12;
CASE_RAMP_H  = 10;
CASE_CLEAR   = 1;     // gap each side between a floor plate and the ramp foot
// Inside depths, floor to rim (measured by glennji, 2026-11-26). The old
// 25 mm / 243 x 215 figures were guesses from a spec sheet.
//   lid   27 mm, no lip reported
//   base  50 mm, of which the top 2 mm is a lip (the seal tongue)
// The closed case is 260 x 250 mm outside, but that includes hinges and
// handles, so it doesn't give the wall thickness. glennji measured that at
// the rim with calipers: 5 mm (assumed the same for lid and base).
CASE_WALL_T   = 5;
LID_DEPTH_IN  = 27;
LID_RIM_LIP   = 0;
BASE_DEPTH_IN = 50;
BASE_RIM_LIP  = 2;
LID_OPEN_DEG  = 90;    // lid stops here on its own (glennji, 2026-11-26)
// Keep base contents below the base rim, not counting the lip. The lip can
// sit inside the lid wall when closed, and the display face is 10 mm below
// the lid rim, so don't count on the lid space either.
BASE_TOP = BASE_DEPTH_IN - BASE_RIM_LIP;   // 48 mm above the base floor
BASE_PLATE_T = 5;                          // base_plate thickness

// Echo whether a part that stands on the base plate stays below BASE_TOP.
module base_height_check(name, h) {
    top = BASE_PLATE_T + h;
    echo(str(name, ": top at ", top, " mm above the base floor, limit ", BASE_TOP, " mm",
             top > BASE_TOP ? "  ** TOO TALL: the lid won't close **" : "  OK"));
}

// Rounded rectangle in 2D, origin at the corner.
module rrect2d(w, d, r) {
    translate([r, r]) offset(r = r) square([w - 2 * r, d - 2 * r]);
}

// The inside of one case half, as a solid (for previews and clash checks).
// Origin at the floor corner, so floor plates line up at (CASE_CLEAR, CASE_CLEAR).
module case_cavity(h = 40) {
    ox = (CASE_WALL_W - CASE_FLOOR_W) / 2;
    oy = (CASE_WALL_D - CASE_FLOOR_D) / 2;
    hull() {
        linear_extrude(0.01) rrect2d(CASE_FLOOR_W, CASE_FLOOR_D, CASE_FLOOR_R);
        translate([-ox, -oy, CASE_RAMP_H])
            linear_extrude(0.01) rrect2d(CASE_WALL_W, CASE_WALL_D, CASE_WALL_R);
    }
    translate([-ox, -oy, CASE_RAMP_H])
        linear_extrude(h - CASE_RAMP_H) rrect2d(CASE_WALL_W, CASE_WALL_D, CASE_WALL_R);
}

// ---- Case floor plate (used by lid_plate.scad and base_plate.scad) --------
// The 20 mm M3 grid, cut to the floor outline minus CASE_CLEAR each side.
// Insetting an R6 corner by 1 mm gives R5. The grid is centred so both edges
// get equal margins. The ramp around the plate stops it sliding.
// half: 0 = left, 1 = right (moved back to the origin), 2 = both laid out,
// -1 = one piece (bigger than most beds).
CP_W = CASE_FLOOR_W - 2 * CASE_CLEAR;   // 222
CP_D = CASE_FLOOR_D - 2 * CASE_CLEAR;   // 190
CP_R = CASE_FLOOR_R - CASE_CLEAR;       // 5
CP_NX  = floor(CP_W / PITCH);           // 11 cells
CP_NY  = floor(CP_D / PITCH);           // 9 cells
CP_GX0 = (CP_W - CP_NX * PITCH) / 2;    // 1 mm margin
CP_GY0 = (CP_D - CP_NY * PITCH) / 2;    // 5 mm margin
CP_SPLIT_X = CP_GX0 + floor(CP_NX / 2) * PITCH;   // split on a grid line
CP_DT_W = 8;
CP_DT_L = 5;
CP_FIT  = 0.25;
CP_DT_YS = [for (j = [1 : 2 : CP_NY - 1]) CP_GY0 + j * PITCH];

module cp_dovetail2d(extra = 0) {
    polygon([[0, -CP_DT_W / 2 - extra], [CP_DT_L + extra, -CP_DT_W / 2 - 2 - extra],
             [CP_DT_L + extra, CP_DT_W / 2 + 2 + extra], [0, CP_DT_W / 2 + extra]]);
}

module cp_full(t, windows, grooves, inserts) {
    difference() {
        linear_extrude(t) rrect2d(CP_W, CP_D, CP_R);
        translate([CP_GX0, CP_GY0, 0]) grid(CP_NX, CP_NY, PITCH / 2, PITCH / 2) {
            if (inserts) {
                translate([0, 0, -0.01]) cylinder(d = M3_INSERT, h = t + 0.02);
            } else {
                m3_hole(t);
                translate([0, 0, -0.01]) nut_trap();
            }
        }
        if (windows)
            for (i = [1 : CP_NX - 1], j = [1 : CP_NY - 1])
                // keep the split line solid so the halves join cleanly
                if (CP_GX0 + i * PITCH != CP_SPLIT_X)
                    translate([CP_GX0 + i * PITCH, CP_GY0 + j * PITCH, -0.01])
                        rotate(45) cylinder(d = 9, h = t + 0.02, $fn = 4);
        // grip grooves on the cell lines so feet and shims don't skate
        if (grooves) {
            for (i = [1 : CP_NX - 1])
                translate([CP_GX0 + i * PITCH - 0.4, -1, t - 0.4]) cube([0.8, CP_D + 2, 1]);
            for (j = [1 : CP_NY - 1])
                translate([-1, CP_GY0 + j * PITCH - 0.4, t - 0.4]) cube([CP_W + 2, 0.8, 1]);
        }
    }
}

module case_plate(t = 4, half = 0, windows = true, grooves = false, inserts = false) {
    big = 1000;
    module left() union() {
        intersection() { cp_full(t, windows, grooves, inserts);
                         translate([-1, -1, -1]) cube([CP_SPLIT_X + 1, big, t + 2]); }
        for (y = CP_DT_YS) translate([CP_SPLIT_X, y, 0]) linear_extrude(t) cp_dovetail2d();
    }
    module right() difference() {
        intersection() { cp_full(t, windows, grooves, inserts);
                         translate([CP_SPLIT_X, -1, -1]) cube([big, big, t + 2]); }
        for (y = CP_DT_YS) translate([CP_SPLIT_X, y, -0.01]) linear_extrude(t + 0.02) cp_dovetail2d(CP_FIT);
    }
    if (half < 0) cp_full(t, windows, grooves, inserts);
    else if (half == 0) left();
    else if (half == 1) translate([-CP_SPLIT_X, 0, 0]) right();
    else { left(); translate([15, 0, 0]) right(); }
    echo(str("Case plate ", CP_W, " x ", CP_D, " x ", t, " mm, R", CP_R, ", grid ",
             CP_NX, " x ", CP_NY, " cells, margins ", CP_GX0, " / ", CP_GY0,
             " mm, split at x = ", CP_SPLIT_X));
}
