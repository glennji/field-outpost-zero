// lid_assembly.scad - preview of the lid layout (not for printing).
// Imports the rendered STLs from ../stl, so render those first.
// Shows: lid cavity (grey, measured floor + 10 mm ramp + walls), lid_plate,
// display module on the top six grid rows, driver board tray in the rows
// below it (hinge is along the bottom edge in this view). The antenna jacks
// went to the base (lid_antenna.scad, WALL_SIDE = "base"), so they aren't
// shown here.

include <bugout.scad>

SHOW_DRIVER = true;

// origin = floor corner of the cavity; the plate sits CASE_CLEAR in
%case_cavity(LID_DEPTH_IN);
translate([CASE_CLEAR, CASE_CLEAR, 0]) {
    color("SteelBlue") import("../stl/lid_plate_full.stl");
    // display module: clamp + bezel (bezel flipped front-up), top six rows
    translate([CP_GX0 + 17.5, CP_GY0 + (CP_NY - 6) * PITCH, 4]) {
        color("DimGray") import("../stl/lid_display_clamp.stl");
        color("#333") translate([185, 0, 4.5 + 8.5]) rotate([0, 180, 0]) import("../stl/lid_display_bezel.stl");
    }
    // driver tray in the rows below the display. With 9 rows there are only
    // 3 left (60 mm), and the placeholder tray is 80 mm deep: it overlaps.
    if (SHOW_DRIVER)
        color("DarkOrange") translate([CP_GX0 + 60, CP_GY0, 4]) import("../stl/driver_tray.stl");
}
