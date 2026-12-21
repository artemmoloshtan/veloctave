shader_type spatial;
// Scenery material with a dithered cross-fade at its distance range (mid and far detail
// levels). Kept separate so near geometry, which fills the screen, never pays for discard.
#define LOD_DITHER
#include "res://scripts/scenery.gdshaderinc"
