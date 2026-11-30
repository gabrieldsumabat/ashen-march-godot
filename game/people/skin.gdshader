shader_type spatial;
// A person's skin. Faces carry their body region's number in the second UV (forge/body.py); the
// regions whose bit is set in "hidden" (BodyRegions.mask) are dropped, so skin never shows through
// what is worn over it.

uniform sampler2D albedo : source_color, filter_linear_mipmap_anisotropic;
uniform vec3 tint : source_color = vec3(1.0);
uniform float roughness = 0.62;
instance uniform int hidden = 0;

void vertex() {
	int region = int(UV2.x * 16.0);
	if (((hidden >> region) & 1) == 1) {
		VERTEX = vec3(0.0);
	}
}

void fragment() {
	ALBEDO = texture(albedo, UV).rgb * tint;
	ROUGHNESS = roughness;
	SPECULAR = 0.35;
	SSS_STRENGTH = 0.15;
}
