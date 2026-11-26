// base_plate.scad - floor plate for the base of the case.
//
// Replaces a floor of 100 mm base_tiles now the case is measured. The base
// floor is the same shape as the lid floor (224 x 192 R6, then a 10 mm ramp
// up to the walls), so this is the lid plate made thicker, with grip
// grooves. Two dovetailed halves, 101 and 121 mm wide, fit a 220 bed.
//
// Why a plate, not tiles: rectangular tiles can't follow the R6 corners, and
// 222 x 190 doesn't divide into 100 mm tiles without thin trimmed strips.
// The ramp around the plate locates it, so the wall_jacks and wedges in
// shims.scad are no longer needed in the base. VHB it down.
//
// Print flat, top face up. No supports: the nut traps open on the underside.

include <bugout.scad>

T       = BASE_PLATE_T;   // 5 mm, same as base_tile (set in bugout.scad)
HALF    = 0;      // 0 = left half, 1 = right half, 2 = both laid out, -1 = one piece
WINDOWS = true;   // diamond windows between holes; false for a solid floor
USE_INSERTS = false;  // true: heat-set insert holes instead of nut traps

case_plate(t = T, half = HALF, windows = WINDOWS, grooves = true, inserts = USE_INSERTS);
