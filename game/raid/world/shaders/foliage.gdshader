// Leaves, boughs, ferns and grass clumps: cut-out cards tinted by vertex and instance colour,
// swaying in the wind more the higher they stand. A rounded crown shades as one soft mass.
shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_disabled;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D alpha_tex : filter_linear_mipmap, repeat_enable;
uniform bool use_alpha_tex = false;
uniform float alpha_cut = 0.36;
uniform float sway = 0.01;
uniform float wind = 1.0;
uniform bool rounded = false;
uniform float fade_from = 1000.0;
uniform float fade_to = 1001.0;

varying vec3 crown_normal;

void vertex() {
	vec3 origin = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float h = max(VERTEX.y, 0.0);
	float ph = origin.x * 0.37 + origin.z * 0.29;
	VERTEX.x += sin(TIME * 1.3 + ph) * sway * wind * h * h;
	VERTEX.z += cos(TIME * 1.1 + ph * 1.3) * sway * wind * h * h * 0.7;
	VERTEX *= 1.0 - smoothstep(fade_from, fade_to, distance(origin.xz, CAMERA_POSITION_WORLD.xz));
	crown_normal = NORMAL;
}

void fragment() {
	vec4 t = texture(albedo_tex, UV);
	float a = use_alpha_tex ? texture(alpha_tex, UV).r : t.a;
	if (a < alpha_cut) {
		discard;
	}
	ALBEDO = t.rgb * COLOR.rgb;
	ROUGHNESS = 1.0;
	if (rounded) {
		NORMAL = normalize((VIEW_MATRIX * vec4(crown_normal, 0.0)).xyz);
	}
	BACKLIGHT = vec3(0.18, 0.22, 0.1);
}
