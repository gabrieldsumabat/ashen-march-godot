// Tufts of grass, weeds and reeds built from bent blades, coloured per vertex and per tuft.
// They shrink away with distance so the edge of the drawn patch never shows.
shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_disabled;

uniform float sway = 0.24;
uniform float wind = 1.0;
uniform float fade_from = 33.0;
uniform float fade_to = 50.0;

void vertex() {
	vec3 origin = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float h = max(VERTEX.y, 0.0);
	float ph = origin.x * 0.61 + origin.z * 0.47;
	VERTEX.x += sin(TIME * 1.7 + ph) * sway * wind * h * h;
	VERTEX.z += cos(TIME * 1.4 + ph) * sway * wind * h * h * 0.6;
	VERTEX *= 1.0 - smoothstep(fade_from, fade_to, distance(origin.xz, CAMERA_POSITION_WORLD.xz));
	NORMAL = normalize(vec3(NORMAL.x * 0.3, 1.0, NORMAL.z * 0.3));
}

void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 0.95;
	BACKLIGHT = vec3(0.12, 0.16, 0.06);
}
