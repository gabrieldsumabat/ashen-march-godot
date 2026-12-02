// A flame on a card, on the torch in your own hand: part of the torch, drawn through the same
// lens as everything you hold and hidden by whatever of it stands before it (ViewModel). The
// flame itself is flame.gdshaderinc.
shader_type spatial;
render_mode blend_add, unshaded, cull_disabled, depth_draw_never, fog_disabled;

uniform float lens = 62.0;         // degrees top to bottom (ViewHold.VIEW_FOV)
uniform float depth_kept = 0.85;   // ViewHold.DEPTH_KEPT

void vertex() {
	float spread = 1.0 / tan(radians(lens) * 0.5);
	float wide = abs(PROJECTION_MATRIX[1][1] / PROJECTION_MATRIX[0][0]);
	PROJECTION_MATRIX[1][1] = sign(PROJECTION_MATRIX[1][1]) * spread;
	PROJECTION_MATRIX[0][0] = sign(PROJECTION_MATRIX[0][0]) * spread / wide;
	Z_CLIP_SCALE = depth_kept;
}

#include "flame.gdshaderinc"
