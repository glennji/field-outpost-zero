// lid_antenna.scad - weatherproof antenna bulkheads through the case lid.
//
// The connectors themselves keep the water out: use SMA (or BNC/N) bulkhead
// jacks that come with an O-ring, fitted with the O-ring on the OUTSIDE of
// the lid, plus a dust cap on each when not in use. These printed parts
// make the install clean and strong:
//   "template" - drill guide. Tape it to the outside of the lid, drill
//                a 2 mm pilot through each hole, then step up to 6.5 mm (SMA).
//   "backer"   - inside plate, bonded to the wall with epoxy or VHB. The
//                bulkhead nuts clamp the wall between the O-ring and this
//                plate, and its D-flat holes stop the jacks spinning when you
//                screw an antenna on. The case wall is 5 mm (CASE_WALL_T), so
//                stiffness isn't the issue: the backer is mainly the anti-spin
//                key. It also adds 3 mm the jack thread has to reach through,
//                so check THREAD_L below before you buy jacks.
// Where: WALL_SIDE picks the half, WALL_FACE the wall of that half.
//   "lid"  - 17 mm of flat wall above the ramp (27 mm deep lid), and the
//            pigtails cross the hinge. Ruled out by glennji, 2026-11-26.
//   "base" - 38 mm of flat wall, short pigtails, nothing crosses the hinge,
//            and the radio works with the lid shut. (chosen)
//   WALL_FACE "end"   - a short side wall. Folding antennas stand vertical
//                       beside the open lid at ANY lid angle. (chosen by
//                       glennji 2026-11-26; template test-fitted, all three
//                       holes land on flat plastic)
//             "back"  - between the hinges (110 x 35 mm clear outside).
//                       The open lid swings down behind the back wall, so
//                       antennas folded up vertical there get hit by the lid.
//                       Fine with the lid shut; fold them flat (pointing
//                       back) before opening. See the echo and
//                       docs/diagrams/antenna_option_c_back_vs_end.png.
//             "front" - too crowded on glennji's case (latches + handle).
// The wall is only flat ABOVE the 10 mm ramp (CASE_RAMP_H), so the backer
// must sit between the top of the ramp and the rim (minus any lip). The echo
// at the bottom checks this and says where to centre the holes.
// The template's top edge butts against the top edge of the wall (lid open),
// which puts the holes at the right height without measuring. Its centre
// notch lines up with a pencil mark at the middle of the clear patch.
// Print flat. PETG or ASA for the backer if the case lives in a hot car.

include <bugout.scad>

PART  = "backer";
WALL_SIDE = "base";  // "lid" or "base", see above
WALL_FACE = "end";   // "end" (chosen), "back" or "front" (base only), see above

N     = 3;        // number of connectors
SPACE = 25;       // centre spacing (enough for fingers and SMA wrenches)
HOLE_D = 6.5;     // SMA 1/4-36 bulkhead. BNC: 9.7, N-type: 16
FLAT   = 5.9;     // across the D-flat. BNC: 8.9
BACKER_T = 3;
MARGIN = 10;
BACKER_H = 14;    // backer height on the wall; needs a flat band this tall above the ramp.
                  // 14 clears an SMA nut + lock washer (~9.5 mm) with ~2 mm each side
// Thread length check. Measure on your jacks from the flange face (where the
// O-ring sits) to the end of the thread. Typical SMA bulkhead hardware, not
// from a datasheet: nut ~2.4 mm thick, lock washer ~0.5 mm. Leave >= 1 mm of
// thread showing past the nut. 0 = not measured yet.
THREAD_L = 0;
NUT_T    = 2.4;
WASHER_T = 0.5;
GRIP     = CASE_WALL_T + BACKER_T;              // what the nut clamps
THREAD_NEED = GRIP + WASHER_T + NUT_T + 1;      // 11.9 mm with the 3 mm backer

W = (N - 1) * SPACE + 2 * MARGIN;
D = BACKER_H;

DEPTH = WALL_SIDE == "base" ? BASE_DEPTH_IN : LID_DEPTH_IN;
LIP   = WALL_SIDE == "base" ? BASE_RIM_LIP  : LID_RIM_LIP;
BAND  = DEPTH - LIP - CASE_RAMP_H;   // flat wall above the ramp
HOLE_Z   = CASE_RAMP_H + BAND / 2;   // hole centre above the inside floor (29 mm in the base)
// Hole centre below the top edge of the wall, not counting the lip. Assumes
// the lip is a tongue on the inside of the wall top, so the outside edge is
// at DEPTH - LIP. If your outside edge is level with the lip top, the holes
// land 2 mm lower, which the 12 mm of spare band each side easily absorbs.
HOLE_TOP = DEPTH - LIP - HOLE_Z;     // 19 mm in the base
TEMPLATE_D = HOLE_TOP + 10;          // template strip height

module dhole(d, f, h) {
    linear_extrude(h) intersection() {
        circle(d = d);
        square([f, d + 1], center = true);
    }
}

module template() {
    // The top edge (y = TEMPLATE_D, by the engraved TOP) goes against the wall's
    // top edge. Holes are HOLE_TOP below it.
    difference() {
        rplate(W, TEMPLATE_D, 1.6, 3);
        for (i = [0 : N - 1]) translate([MARGIN + i * SPACE, TEMPLATE_D - HOLE_TOP, -0.01]) {
            cylinder(d = 2, h = 2);
        }
        // centre notch, top and bottom, to line up on a pencil mark
        for (y = [-0.01, TEMPLATE_D - 3 + 0.01]) translate([W / 2 - 0.4, y, -0.01]) cube([0.8, 3, 2]);
        // "TOP" engraved by the top edge so it can't go on upside down
        translate([W / 2 + 4, TEMPLATE_D - 7, 1.0])
            linear_extrude(1) text("TOP", size = 4, halign = "left", valign = "baseline");
    }
}

module backer() {
    difference() {
        rplate(W, D, BACKER_T, 3);
        for (i = [0 : N - 1]) translate([MARGIN + i * SPACE, D / 2, -0.01]) {
            // D-flat through hole keys the jack body
            dhole(HOLE_D, FLAT, BACKER_T + 0.02);
        }
    }
}

if (PART == "template") template();
if (PART == "backer") backer();

echo(str("Antenna backer (", WALL_SIDE, " wall) needs ", BACKER_H, " mm of flat wall; there is ", BAND,
         " mm (", CASE_RAMP_H, " to ", DEPTH - LIP, " mm above the floor)",
         BACKER_H > BAND ? "  ** DOESN'T FIT: shrink the backer or use the other wall **"
                         : str("  OK, spare ", BAND - BACKER_H, " mm. Hole centres ",
                               HOLE_Z, " mm above the inside floor = ", HOLE_TOP,
                               " mm below the top edge of the wall (the template's TOP edge)")));
if (WALL_FACE == "back")
    echo(str("Back wall: the lid stops at ~", LID_OPEN_DEG, " deg and swings down behind the back wall to about ",
             "20 mm above the jacks. Antennas folded up vertical with the knuckle ~3-35 mm out ",
             "from the wall will be hit by the lid. Fold them flat (pointing back) to open the lid, ",
             "or use WALL_FACE = \"end\"."));
if (WALL_FACE == "front")
    echo("Front wall: glennji's front is too crowded (latches + handle). Use \"end\" or \"back\".");
echo(str("Jack thread: needs ", THREAD_NEED, " mm (", CASE_WALL_T, " wall + ", BACKER_T,
         " backer + washer + nut + 1 spare). Without the backer: ", THREAD_NEED - BACKER_T, " mm. ",
         THREAD_L == 0 ? "THREAD_L not measured yet."
         : THREAD_L >= THREAD_NEED ? str("Yours: ", THREAD_L, " mm  OK")
         : THREAD_L >= THREAD_NEED - BACKER_T ? str("Yours: ", THREAD_L, " mm  ** too short with the backer: thin it (BACKER_T) or drop it **")
         : str("Yours: ", THREAD_L, " mm  ** too short even without the backer: get long-thread bulkheads **")));
