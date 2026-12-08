shader_type spatial;
// A person's skin. Faces carry their body region's number in the second UV (forge/body.py); the
// regions whose bit is set in "hidden" (BodyRegions.mask) are dropped, so skin never shows through
// what is worn over it.

uniform sampler2D albedo : source_color, filter_linear_mipmap_anisotropic;
uniform vec3 tint : source_color = vec3(1.0);
uniform float roughness = 0.62;
// One person's own tone of skin: ruddy, weathered, pale (ManLook).
instance uniform vec3 tone : source_color = vec3(1.0);
instance uniform int hidden = 0;
// Regions drawn as linen, not skin: his braies, which are part of the body (bit 3: the hips).
instance uniform int linen = 8;
uniform vec3 linen_colour : source_color = vec3(0.62, 0.57, 0.47);

// Drawn through a lens of its own, this many degrees top to bottom, as arms seen from their
// owner's eyes are (ViewModel); 0: through the camera's own.
instance uniform float lens = 0.0;
// How much of its depth before the eye it keeps where what hides what is decided: less than 1 for
// those arms, so that a wall their owner stands against does not cut them off (ViewHold.DEPTH_KEPT).
instance uniform float depth_kept = 1.0;

varying flat int region_of;

void vertex() {
	int region = int(UV2.x * 16.0);
	region_of = region;
	if (((hidden >> region) & 1) == 1) {
		VERTEX = vec3(0.0);
	}
	if (lens > 0.0) {
		float spread = 1.0 / tan(radians(lens) * 0.5);
		float wide = abs(PROJECTION_MATRIX[1][1] / PROJECTION_MATRIX[0][0]);
		PROJECTION_MATRIX[1][1] = sign(PROJECTION_MATRIX[1][1]) * spread;
		PROJECTION_MATRIX[0][0] = sign(PROJECTION_MATRIX[0][0]) * spread / wide;
	}
	Z_CLIP_SCALE = depth_kept;
}

void fragment() {
	vec3 skin = texture(albedo, UV).rgb;
	if (((linen >> region_of) & 1) == 1) {
		float weave = 0.9 + 0.1 * sin(UV.x * 900.0) * sin(UV.y * 900.0);
		ALBEDO = linen_colour * weave * (0.75 + 0.25 * dot(skin, vec3(0.333)) / 0.6);
		ROUGHNESS = 0.9;
		SPECULAR = 0.2;
	} else {
		ALBEDO = skin * tint * tone;
		ROUGHNESS = roughness;
		SPECULAR = 0.35;
		SSS_STRENGTH = 0.15;
	}
}
