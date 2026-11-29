// lid_display.scad - holds a bare LCD panel in the case lid.
//
// The panel faces out of the lid, toward you when the lid is open.
// Two parts:
//   "bezel"  - front frame. The panel drops into a pocket from behind and the
//              lip overlaps the panel's black border, so only the active area
//              shows. Debossed FO:Z badge on the bottom border (LABEL).
//   "clamp"  - back plate with heat-set inserts. M3 x 12 screws through the
//              bezel front sandwich the panel on a foam pad. Its slotted ears bolt to the lid_plate grid, so
//              the screen lifts out as one module with four screws.
// The HDMI driver board was planned BESIDE the panel on its own board_tray
// because a typical driver behind the panel made a ~30 mm stack. The measured
// board is only 5 mm tall, so behind the panel is back on the table (GLE-131).
//
// Panel outline is glennji's measured 234 x 143 mm (2026-11-27), which is the
// standard 10.1" 1024x600 outline (235 x 143, active 222.72 x 125.28 in the
// datasheets). Black border measured too: 5 mm left, top and right, 10 mm at
// the bottom (ribbon) edge. Thickness measured at 3 mm.
// NOTE: 234 mm is wider than the 224 mm lid floor, so the panel only fits
// above the 10 mm ramp, and FRAME = 10 makes the bezel wider than the walls.
// The echoes at the bottom flag both. Redesign pending (GLE-131).
// Print both parts flat, as rendered. The bezel needs no supports.

include <bugout.scad>

PART = "bezel";

PANEL_W = 234;     // panel outline (X), measured
PANEL_H = 143;     // panel outline (Y), measured
PANEL_T = 3.0;     // panel thickness including backlight, measured. Label: ZSX101-B50001-H8 V94 XHG230529
VIEW_W  = PANEL_W - 5 - 5;    // inside the black border: 224 (datasheet active area 222.72)
VIEW_H  = PANEL_H - 5 - 10;   // 128 (datasheet 125.28)
VIEW_DX = 0;                  // window offset from panel centre, seen from the front
VIEW_DY = (10 - 5) / 2;       // +2.5: the window sits away from the wider ribbon border
FPC_W   = 40;      // ribbon cable exit: width (measured) ...
FPC_DX  = 95 + 40 / 2 - PANEL_W / 2;  // ... centre offset seen from the front: starts 95 mm from the left, so -2
FPC_EDGE = "bottom";  // ... and which edge it leaves from: "bottom" "top" "left" "right"

FRAME  = 10;       // frame border beyond the panel
FRONT_T = 2;       // lip thickness in front of the panel
FOAM   = 1.5;      // foam pad behind the panel
CLAMP_T = 4.5;     // deep enough for M3 heat-set inserts

EAR_SPAN = ceil((PANEL_W + 2 * FRAME + 8) / PITCH) * PITCH;  // ear hole spacing, a grid multiple
LABEL   = "FO:Z";  // debossed on the bezel front, "" for none
// LID_DEPTH_IN (inside depth, floor to rim, 27 mm measured) lives in bugout.scad.
PLATE_T = 4;       // lid_plate thickness

// Optional: driver board on the back of the clamp. Only if the lid is deep
// enough (the echo below checks). Off by default. (MEASURE YOURS)
DRIVER_ON_CLAMP = false;
// Measured by glennji (2026-11-29): 52 x 45 mm, 5 mm tall at the HDMI
// socket, holes on a 47 x 42 mm rectangle, ribbon (60 mm) on a long edge, 5 V.
DRV_W = 52;
DRV_H = 45;
DRV_T = 5;
DRV_HOLES = [for (x = [2.5, 49.5], y = [1.5, 43.5]) [x, y]];

OW = PANEL_W + 2 * FRAME;
OH = PANEL_H + 2 * FRAME;
BEZEL_T = FRONT_T + PANEL_T + FOAM;
SCREWS = concat([[FRAME / 2, FRAME / 2], [OW - FRAME / 2, FRAME / 2],
          [FRAME / 2, OH - FRAME / 2], [OW - FRAME / 2, OH - FRAME / 2]], [
          for (dx = [-1, 1], y = [FRAME / 2, OH - FRAME / 2])
              [OW / 2 + dx * (FPC_W / 2 + 10), y]]);   // clear of the ribbon notch

// dx: notch offset along X. The bezel is modelled from the back (it prints face
// down, and lid_assembly flips it), so it passes -FPC_DX; the clamp passes FPC_DX.
module fpc_notch(depth, dx = 0) {
    if (FPC_EDGE == "bottom") translate([OW / 2 + dx - FPC_W / 2, FRAME - 4, 0]) cube([FPC_W, 5, depth]);
    if (FPC_EDGE == "top")    translate([OW / 2 + dx - FPC_W / 2, OH - FRAME - 1, 0]) cube([FPC_W, 5, depth]);
    if (FPC_EDGE == "left")   translate([FRAME - 4, OH / 2 - FPC_W / 2, 0]) cube([5, FPC_W, depth]);
    if (FPC_EDGE == "right")  translate([OW - FRAME - 1, OH / 2 - FPC_W / 2, 0]) cube([5, FPC_W, depth]);
}

// Front face down on the bed (z = 0 is the viewing side).
module bezel() {
    difference() {
        rplate(OW, OH, BEZEL_T, 4);
        // viewing window, chamfered so the lip doesn't shadow the edges
        translate([OW / 2 - VIEW_DX, OH / 2 + VIEW_DY, -0.01])
            hull() {
                linear_extrude(0.01) square([VIEW_W + 2 * FRONT_T, VIEW_H + 2 * FRONT_T], center = true);
                translate([0, 0, FRONT_T]) linear_extrude(0.02) square([VIEW_W, VIEW_H], center = true);
            }
        // panel pocket from the back, 0.4 mm clearance
        translate([FRAME - 0.4, FRAME - 0.4, FRONT_T]) cube([PANEL_W + 0.8, PANEL_H + 0.8, BEZEL_T]);
        translate([0, 0, FRONT_T]) fpc_notch(BEZEL_T, -FPC_DX);
        // module screws go in from the front (serviceable with the lid open),
        // counterbored, into heat-set inserts in the clamp
        for (s = SCREWS) translate([s[0], s[1], 0]) {
            m3_hole(BEZEL_T);
            translate([0, 0, -0.01]) cylinder(d = M3_HEAD_D, h = M3_HEAD_H);
        }
        // badge, mirrored because the front face prints on the bed
        if (LABEL != "")
            translate([OW / 4, FRAME / 2, -0.01]) mirror([1, 0, 0]) linear_extrude(0.6)
                text(LABEL, size = 5.5, font = "Liberation Mono:style=Bold",
                     halign = "center", valign = "center");
    }
}

// Clamp, lid side down. z = 0 sits on the lid_plate.
module clamp() {
    difference() {
        union() {
            translate([OW / 2 - EAR_SPAN / 2 - 7, 0, 0]) rplate(EAR_SPAN + 14, OH, CLAMP_T, 4);
            if (DRIVER_ON_CLAMP)
                translate([OW / 2 - DRV_W / 2, OH / 2 - DRV_H / 2, 0])
                    for (h = DRV_HOLES) translate([h[0], h[1], 0]) cylinder(d = 6, h = CLAMP_T + 6);
        }
        // heat-set inserts for the bezel screws, pressed in from the top
        for (s = SCREWS) translate([s[0], s[1], -0.01]) cylinder(d = M3_INSERT, h = CLAMP_T + 0.02);
        if (DRIVER_ON_CLAMP)
            translate([OW / 2 - DRV_W / 2, OH / 2 - DRV_H / 2, 0])
                for (h = DRV_HOLES) translate([h[0], h[1], 1]) cylinder(d = 2.2, h = CLAMP_T + 6);
        // ear holes, spaced a whole number of grid cells apart
        for (j = [0 : floor(OH / PITCH) - 1], dx = [-1, 1])
            translate([OW / 2 + dx * EAR_SPAN / 2, PITCH / 2 + j * PITCH, 0])
                m3_hole(CLAMP_T);
        // lightening / airflow windows behind the panel
        WIN = (OW - 2 * FRAME - 24) / 2;
        for (x = [FRAME + 8, OW / 2 + 4])
            translate([x, FRAME + 8, -0.01])
                rplate(WIN, OH - 2 * FRAME - 16, CLAMP_T + 0.02, 4);
        // ribbon cable pass-through
        translate([0, 0, -0.01]) fpc_notch(CLAMP_T + 0.02, FPC_DX);
    }
}

STACK = PLATE_T + CLAMP_T + BEZEL_T;
echo(str("Display stack above lid floor: ", STACK, " mm of ", LID_DEPTH_IN, " mm",
         STACK > LID_DEPTH_IN - LID_RIM_LIP ? "  ** TOO DEEP: lid may not close **" : "  OK"));

// Case fit. Below CASE_RAMP_H only the floor outline is free; above it, the walls.
echo(str("Panel ", PANEL_W, " mm vs lid floor ", CASE_FLOOR_W, " mm",
         PANEL_W > CASE_FLOOR_W - 2 * CASE_CLEAR
             ? str("  ** WIDER THAN THE FLOOR: panel must sit above the ", CASE_RAMP_H, " mm ramp **") : "  OK"));
echo(str("Bezel ", OW, " x ", OH, " mm vs lid walls ", CASE_WALL_W, " x ", CASE_WALL_D, " mm",
         OW > CASE_WALL_W - 2 || OH > CASE_WALL_D - 2 ? "  ** TOO BIG FOR THE LID **" : "  OK",
         ", leaves ", CASE_WALL_D - OH, " mm (Y) for the driver board"));

if (PART == "bezel") bezel();
if (PART == "clamp") clamp();
