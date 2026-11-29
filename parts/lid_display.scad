// lid_display.scad - the 10.1" screen module for the case lid (layout "A-strip").
//
// The panel faces out of the lid, toward you when the lid is open. Three parts:
//   "riser"       - a 6.5 mm frame that bolts to the lid_plate grid and lifts
//                   the panel above the 10 mm ramp. The panel is 234 mm wide and
//                   the lid floor only 224, so it can't sit any lower. Captive
//                   M3 nuts, slid into slots in the hinge edge, take the bezel screws.
//   "bezel"       - front frame, 240 mm wide (1 mm off each side wall). The panel
//                   drops into a pocket from behind and the lip covers its black
//                   border. Debossed FO:Z badge on the bottom border (LABEL).
//                   Too wide for a 220 bed, so it prints in two pieces (BEZEL_SPLIT_X).
//   "driver_tray" - holds the HDMI driver board in the strip between the bezel
//                   and the hinge wall, connectors facing the hinge.
// "assembly" shows everything in place, for lid_assembly.scad.
//
// Measured by glennji: panel 234 x 143 x 3 mm (ZSX101-B50001-H8, a 10.1"
// 1024x600 outline), black border 5 mm left/top/right and 10 mm at the bottom
// (ribbon) edge, ribbon 40 mm wide starting 95 mm from the left. Driver board
// 52 x 45 mm, 5 mm tall including the PCB, holes on a 47 x 42 rectangle,
// ribbon (60 mm) on one long edge, mini HDMI and micro-USB (5 V) on the other.
//
// Why it's built this way:
// - Only 3 mm of bezel fits beside the panel, too thin for screws, so the
//   bezel screws down along the bottom (hinge-side) frame only. The top edge
//   is held by double-sided foam tape: panel to riser, and bezel lip to panel.
// - Plugs: the board's connector edge ends up ~9.5 mm from the hinge wall.
//   Straight mini-HDMI and micro-USB plugs are longer than that, so use a
//   90-degree micro-USB lead and a flat FFC ("FPV") mini-HDMI kit or a
//   90-degree adapter. The echo reports the room.
// - Coordinates are the lid's floor coordinates, the same as case_cavity()
//   and lid_assembly.scad: floor corner at the origin, hinge along y = 0,
//   x read as you look at the open lid. The ramp is treated as a straight
//   45-ish chamfer, which is the worst case for clearance.
//
// Print: riser and tray bottom down; bezel front face down. No supports.

include <bugout.scad>

PART = "assembly";   // "riser" "bezel" "bezel_left" "bezel_right" "driver_tray" "assembly"

// ---- Panel (measured) ----------------------------------------------------
PANEL_W = 234;
PANEL_H = 143;
PANEL_T = 3.0;
BORDER_L = 5; BORDER_R = 5; BORDER_TOP = 5; BORDER_BOT = 10;
FPC_W    = 40;
FPC_X0   = 95;       // ribbon starts this far from the panel's left edge (seen from the front)

// ---- Driver board (measured) ---------------------------------------------
DRV_W = 52;          // along x
DRV_H = 45;          // along y; ribbon on the far long edge, plugs on the hinge edge
DRV_T = 5;           // including the PCB
DRV_HOLE_DX = 47;
DRV_HOLE_DY = 42;
DRV_HOLE_D  = 1.8;   // pilot for M2 self-tappers. Check the board's hole size.

// ---- Stack ---------------------------------------------------------------
PLATE_T  = 4;                    // lid_plate
Z_RISER  = CASE_RAMP_H + 0.5;    // riser top: 0.5 mm above the ramp
RISER_T  = Z_RISER - PLATE_T;    // 6.5
FOAM     = 1.5;                  // double-sided foam tape under the panel
FRONT_T  = 2;                    // bezel lip in front of the panel
BEZEL_T  = FOAM + PANEL_T + FRONT_T;
Z_TOP    = Z_RISER + BEZEL_T;    // bezel front face

// ---- Bezel ---------------------------------------------------------------
OXW = (CASE_WALL_W - CASE_FLOOR_W) / 2;   // 9: wall beyond the floor edge, x
OYW = (CASE_WALL_D - CASE_FLOOR_D) / 2;   // 11: same, y
GAP_X   = 1;           // bezel to side walls
GAP_TOP = 3;           // bezel to far wall (the R12 wall corners need it with R6 bezel corners)
R_TOP   = 6;           // bezel corners at the far wall
R_BOT   = 4;
FRAME_TOP = 3;
FRAME_BOT = 10;        // the panel's own bottom border is 10 mm, so this hides nothing
CLR     = 0.4;         // panel pocket clearance each side

BZ_X0 = -OXW + GAP_X;
BZ_W  = CASE_WALL_W - 2 * GAP_X;           // 240
FRAME_X = (BZ_W - PANEL_W) / 2;            // 3
BZ_Y1 = CASE_FLOOR_D + OYW - GAP_TOP;      // 200
BZ_H  = FRAME_BOT + PANEL_H + FRAME_TOP;   // 156
BZ_Y0 = BZ_Y1 - BZ_H;                      // 44
PNL_X0 = BZ_X0 + FRAME_X;
PNL_Y0 = BZ_Y0 + FRAME_BOT;
FPC_CX = PNL_X0 + FPC_X0 + FPC_W / 2;      // ribbon centre, x

SCREW_Y  = BZ_Y0 + FRAME_BOT / 2;
SCREW_XS = [24, 68, 156, 200];             // clear of the ribbon slot and the riser bolts
BEZEL_SPLIT_X = 150;                       // two prints, 158 and 82 mm wide
LABEL = "FO:Z";
LABEL_X = 46;

// ---- Riser ---------------------------------------------------------------
RISER_W  = 200;
RISER_X0 = CASE_FLOOR_W / 2 - RISER_W / 2;   // 12
RISER_Y0 = BZ_Y0 + 1;
RISER_Y1 = CASE_FLOOR_D - CASE_CLEAR;        // lid_plate's far edge at the bottom ...
// ... chamfered 45 degrees on the far edge, so the top reaches RISER_Y1 + RISER_T.
RAIL     = 12;
NUT_Z    = 2.4;      // nut slot height above the riser's underside; an M3 x 8 passes right through the nut
// lid_plate grid hole centres in floor coordinates
function GX(i) = CASE_CLEAR + CP_GX0 + PITCH / 2 + i * PITCH;   // 12, 32, ... 212
function GY(j) = CASE_CLEAR + CP_GY0 + PITCH / 2 + j * PITCH;   // 16, 36, ... 176
RISER_BOLTS = [[GX(1), GY(2)], [GX(9), GY(2)], [GX(5), GY(5)], [GX(1), GY(8)], [GX(9), GY(8)]];

// ---- Driver tray ---------------------------------------------------------
DRV_X0 = FPC_CX - DRV_W / 2;           // board centred on the ribbon
DRV_Y1 = BZ_Y0 - 0.5;                  // board's ribbon edge, just short of the bezel
DRV_Y0 = DRV_Y1 - DRV_H;               // connector edge, faces the hinge
TRAY_H = 6;                            // counterbored, heads flush
TRAY_X0 = GX(4) - PITCH / 2;           // 3 cells: slots across grid x 92..132
TRAY_W  = 3 * PITCH;
TRAY_Y0 = DRV_Y0 - 2;
TRAY_Y1 = BZ_Y0;
STANDOFF_H = 2;
Z_TRAY = PLATE_T + TRAY_H;
Z_DRV  = Z_TRAY + STANDOFF_H;          // underside of the driver PCB

// ---- Helpers -------------------------------------------------------------
// Rounded rectangle with different radii at the bottom (y0) and top (y1) corners.
module rr2(x0, y0, w, h, rb, rt) {
    hull() {
        for (x = [x0 + rb, x0 + w - rb]) translate([x, y0 + rb]) circle(r = rb);
        for (x = [x0 + rt, x0 + w - rt]) translate([x, y0 + h - rt]) circle(r = rt);
    }
}

module m3_counterbored(z0, h) {
    translate([0, 0, z0 - 0.01]) cylinder(d = M3_CLEAR, h = h + 0.02);
    translate([0, 0, z0 + h - M3_HEAD_H]) cylinder(d = M3_HEAD_D, h = M3_HEAD_H + 0.01);
}

// ---- Parts, in place -----------------------------------------------------
module riser() {
    y1t = RISER_Y1 + RISER_T;   // far edge at the top of the chamfer
    difference() {
        // side profile in y-z, extruded along x
        translate([RISER_X0, 0, 0]) rotate([90, 0, 90]) linear_extrude(RISER_W)
            polygon([[RISER_Y0, PLATE_T], [RISER_Y1, PLATE_T], [y1t, Z_RISER], [RISER_Y0, Z_RISER]]);
        // lightening windows, leaving rails round the edge and a spine down the middle
        for (x = [[RISER_X0 + RAIL, CASE_FLOOR_W / 2 - 7], [CASE_FLOOR_W / 2 + 7, RISER_X0 + RISER_W - RAIL]])
            translate([x[0], RISER_Y0 + 17, PLATE_T - 0.01])
                rplate(x[1] - x[0], RISER_Y1 - RISER_Y0 - 17 - 19, RISER_T + 0.02, 4);
        // bolts to the lid_plate, heads flush (M3 x 6 into the plate's nuts)
        for (b = RISER_BOLTS) translate([b[0], b[1], 0]) m3_counterbored(PLATE_T, RISER_T);
        // bezel screws (M3 x 8) into captive nuts. The nuts slide in sideways
        // from the riser's hinge edge, so they can go in or come out with the
        // riser still bolted down.
        for (x = SCREW_XS) translate([x, SCREW_Y, 0]) {
            translate([0, 0, PLATE_T - 0.01]) cylinder(d = M3_CLEAR, h = RISER_T + 0.02);
            translate([0, 0, PLATE_T + NUT_Z]) hull() {
                rotate(30) nut_trap();
                translate([0, -(SCREW_Y - RISER_Y0) - 1, 0]) rotate(30) nut_trap();
            }
        }
    }
}

module bezel() {
    vx0 = PNL_X0 + BORDER_L;
    vy0 = PNL_Y0 + BORDER_BOT;
    vw  = PANEL_W - BORDER_L - BORDER_R;
    vh  = PANEL_H - BORDER_BOT - BORDER_TOP;
    difference() {
        translate([0, 0, Z_RISER]) linear_extrude(BEZEL_T) rr2(BZ_X0, BZ_Y0, BZ_W, BZ_H, R_BOT, R_TOP);
        // panel pocket from behind
        translate([PNL_X0 - CLR, PNL_Y0 - CLR, Z_RISER - 0.01])
            cube([PANEL_W + 2 * CLR, PANEL_H + 2 * CLR, FOAM + PANEL_T + 0.01]);
        // window, chamfered so the lip doesn't shadow the picture
        hull() {
            translate([vx0, vy0, Z_TOP - FRONT_T - 0.01]) cube([vw, vh, 0.01]);
            translate([vx0 - FRONT_T, vy0 - FRONT_T, Z_TOP]) cube([vw + 2 * FRONT_T, vh + 2 * FRONT_T, 0.01]);
        }
        // ribbon slot under the bottom lip, out to the driver board
        translate([FPC_CX - FPC_W / 2 - 1, BZ_Y0 - 0.01, Z_RISER - 0.01])
            cube([FPC_W + 2, FRAME_BOT + 1, FOAM + PANEL_T + 0.01]);
        // screws from the front, counterbored, into the riser's captive nuts
        for (x = SCREW_XS) translate([x, SCREW_Y, 0]) m3_counterbored(Z_RISER, BEZEL_T);
        if (LABEL != "")
            translate([LABEL_X, SCREW_Y, Z_TOP - 0.6]) linear_extrude(0.61)
                text(LABEL, size = 5.5, font = "Liberation Mono:style=Bold", halign = "center", valign = "center");
    }
}

module driver_tray() {
    difference() {
        union() {
            translate([TRAY_X0, TRAY_Y0, PLATE_T]) rplate(TRAY_W, TRAY_Y1 - TRAY_Y0, TRAY_H, 3);
            // standoffs, trimmed to the board outline so they stay clear of the bezel
            intersection() {
                for (x = [0, DRV_HOLE_DX], y = [0, DRV_HOLE_DY])
                    translate([DRV_X0 + (DRV_W - DRV_HOLE_DX) / 2 + x, DRV_Y0 + (DRV_H - DRV_HOLE_DY) / 2 + y, Z_TRAY - 0.01])
                        cylinder(d = 5, h = STANDOFF_H + 0.01);
                translate([DRV_X0, DRV_Y0, Z_TRAY - 1]) cube([DRV_W, DRV_H, STANDOFF_H + 2]);
            }
        }
        for (x = [0, DRV_HOLE_DX], y = [0, DRV_HOLE_DY])
            translate([DRV_X0 + (DRV_W - DRV_HOLE_DX) / 2 + x, DRV_Y0 + (DRV_H - DRV_HOLE_DY) / 2 + y, Z_TRAY - 3])
                cylinder(d = DRV_HOLE_D, h = STANDOFF_H + 3.01);
        // grid slots on the two hinge-side rows, heads flush
        for (j = [0, 1]) translate([GX(4), GY(j), PLATE_T]) {
            m3_slot(2 * PITCH, TRAY_H);
            translate([0, 0, TRAY_H - M3_HEAD_H]) m3_slot(2 * PITCH, M3_HEAD_H, M3_HEAD_D);
        }
    }
}

// Ghosts for the assembly view.
module panel_ghost() translate([PNL_X0, PNL_Y0, Z_RISER + FOAM]) cube([PANEL_W, PANEL_H, PANEL_T]);
module driver_ghost() translate([DRV_X0, DRV_Y0, Z_DRV]) cube([DRV_W, DRV_H, DRV_T]);

module assembly() {
    color("DimGray") riser();
    color("#444") panel_ghost();
    color("#333") bezel();
    color("DarkOrange") driver_tray();
    color("SeaGreen") driver_ghost();
}

// ---- Checks --------------------------------------------------------------
// Height of the ramp surface at distance d in from a wall, for a straight chamfer.
function ramp_z(d, run) = d >= run ? 0 : CASE_RAMP_H * (1 - d / run);
plug_room = DRV_Y0 + OYW;
echo(str("Bezel ", BZ_W, " x ", BZ_H, " mm, ", GAP_X, " mm off the side walls, ", GAP_TOP, " mm off the far wall"));
echo(str("Bezel front ", Z_TOP, " mm above the lid floor; lid is ", LID_DEPTH_IN, " mm deep, the base lip takes ",
         BASE_RIM_LIP, Z_TOP > LID_DEPTH_IN - BASE_RIM_LIP ? "  ** TOO DEEP **" : "  OK"));
riser_d = CASE_FLOOR_D + OYW - (RISER_Y1 + RISER_T);   // far wall to the top of the chamfer
echo(str("Riser chamfer top: ", riser_d, " mm from the far wall at z ", Z_RISER, "; ramp there is ",
         ramp_z(riser_d, OYW), " mm high", ramp_z(riser_d, OYW) >= Z_RISER ? "  ** HITS THE RAMP **" : "  OK"));
echo(str("Driver board at y ", DRV_Y0, "..", DRV_Y1, ", z ", Z_DRV, "..", Z_DRV + DRV_T,
         "; ", plug_room, " mm from its connector edge to the hinge wall (use 90-degree / FFC plugs)"));
echo(str("Driver tray hinge edge ", TRAY_Y0, " mm: ramp there is ", ramp_z(TRAY_Y0 + OYW, OYW),
         " mm high vs tray bottom ", PLATE_T, TRAY_Y0 + OYW < OYW && ramp_z(TRAY_Y0 + OYW, OYW) > PLATE_T ? "  ** HITS THE RAMP **" : "  OK"));

// ---- Output --------------------------------------------------------------
module bezel_print() translate([0, 0, Z_TOP]) rotate([0, 180, 0]) bezel();
if (PART == "assembly") assembly();
if (PART == "riser") translate([0, 0, -PLATE_T]) riser();
if (PART == "driver_tray") translate([0, 0, -PLATE_T]) driver_tray();
if (PART == "bezel") bezel_print();
// The two bezel prints. Both halves have two screws; the seam is a butt joint
// lined up by the panel pocket.
module bezel_half(right) intersection() {
    bezel();
    translate(right ? [BEZEL_SPLIT_X, -50, 0] : [-50, -50, 0]) cube([right ? 200 : BEZEL_SPLIT_X + 50, 300, 50]);
}
if (PART == "bezel_left")  translate([0, 0, Z_TOP]) rotate([0, 180, 0]) bezel_half(false);
if (PART == "bezel_right") translate([0, 0, Z_TOP]) rotate([0, 180, 0]) bezel_half(true);
echo(str("Bezel pieces ", BEZEL_SPLIT_X - BZ_X0, " and ", BZ_X0 + BZ_W - BEZEL_SPLIT_X, " mm wide"));
