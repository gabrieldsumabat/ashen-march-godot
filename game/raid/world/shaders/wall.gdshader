// Masonry and daub laid on in world space, so a long wall is one continuous piece. Broad stains
// hide the repeat; moss climbs from the ground; a burnt wall is black at the top.
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grime : filter_linear_mipmap, repeat_enable;
uniform vec3 tint = vec3(1.0);
uniform vec2 repeats_per_metre = vec2(0.25, 0.25);
uniform float moss = 0.0;
uniform float burnt = 0.0;
uniform float roughness_value = 0.94;

varying vec3 world_pos;
varying float below_top;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 wn = abs(normalize(mat3(MODEL_MATRIX) * NORMAL));
	below_top = (0.5 - VERTEX.y) * length(MODEL_MATRIX[1].xyz);
	vec2 s = repeats_per_metre;
	UV = wn.y > max(wn.x, wn.z) ? world_pos.xz * s.x : (wn.x > wn.z ? vec2(world_pos.z * s.x, -world_pos.y * s.y) : vec2(world_pos.x * s.x, -world_pos.y * s.y));
}

void fragment() {
	vec3 c = texture(albedo_tex, UV).rgb * tint;
	float wn1 = texture(grime, vec2(UV.x * 1.7, world_pos.y * 0.11)).g;
	c *= 0.78 + 0.44 * texture(grime, UV * 0.13 + world_pos.y * 0.02).g;
	float m = smoothstep(1.2, 0.0, world_pos.y) * smoothstep(0.2, 0.7, wn1 + (1.0 - world_pos.y) * 0.3) * 0.8 * moss;
	c = mix(c, vec3(0.03, 0.042, 0.015), m);
	c *= 1.0 - smoothstep(1.8, 0.0, below_top) * texture(grime, vec2(UV.x * 2.3, 0.5)).b * 0.6 * moss;
	c = mix(c, vec3(0.007, 0.006, 0.005), smoothstep(1.1, 0.0, below_top + (wn1 - 0.5) * 0.9) * 0.94 * burnt);
	ALBEDO = c;
	NORMAL_MAP = texture(normal_tex, UV).rgb;
	ROUGHNESS = roughness_value;
}
