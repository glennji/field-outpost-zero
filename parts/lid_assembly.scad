// lid_assembly.scad - preview of the lid layout (not for printing).
// Shows: lid cavity (grey, measured floor + 10 mm ramp + walls), lid_plate,
// and the lid_display module (riser, 10.1" panel, bezel, driver tray and
// board) in place. The hinge is along the bottom edge in this view. The
// antenna jacks went to the base (lid_antenna.scad, WALL_SIDE = "base"), so
// they aren't shown here.

include <bugout.scad>
use <lid_display.scad>

// origin = floor corner of the cavity; the plate sits CASE_CLEAR in
%case_cavity(LID_DEPTH_IN);
translate([CASE_CLEAR, CASE_CLEAR, 0]) color("SteelBlue") case_plate(t = 4, half = -1);
assembly();
