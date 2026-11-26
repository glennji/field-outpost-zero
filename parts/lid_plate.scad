// lid_plate.scad - grid carrier plate for the floor of the case lid.
//
// The same 20 mm M3 grid as the base, cut to the lid's floor outline. It
// sticks to the lid floor with VHB (which also keeps the captive nuts in),
// and the display module, driver board tray and antenna backers bolt to it.
//
// Sizes come from the measured case constants in bugout.scad: floor
// 224 x 192 R6, minus 1 mm clearance each side = 222 x 190 R5, grid 11 x 9.
// The 10 mm ramp from floor to wall sits around the plate and stops it
// sliding, so it only needs VHB to stop it lifting.
//
// 222 mm is too wide for a 220 bed, so it prints as two halves that dovetail
// together (101 and 121 mm wide). Print flat, no supports.

include <bugout.scad>

T       = 4;      // plate thickness (fits the M3 nut traps)
HALF    = 0;      // 0 = left half, 1 = right half, 2 = both laid out, -1 = one piece
WINDOWS = true;   // small diamond windows between grid holes, saves filament

case_plate(t = T, half = HALF, windows = WINDOWS, grooves = false);
