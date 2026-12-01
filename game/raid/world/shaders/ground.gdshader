// The ground of a tile map: eight photographed layers (grass, dirt, mud, cobbles, flagstones,
// boards, forest floor, silt), one chosen per tile, blended across tile edges by their height
// so stones stand proud of the grass between them. A broad tone map darkens the ground under
// trees and at the foot of walls, as the browser version did.
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform sampler2DArray layer_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray layer_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D layer_index : filter_nearest, repeat_disable;
uniform sampler2D tone : filter_linear, repeat_disable;
uniform sampler2D grime : filter_linear_mipmap, repeat_enable;
uniform sampler2D hole : filter_linear, repeat_disable, hint_default_black;   // white where the ground is cut away (a stream's channel)
uniform vec2 map_tiles = vec2(120.0, 120.0);
uniform float tile_size = 2.0;
uniform float metres_per_repeat = 3.0;
uniform float wetness = 0.15;

const float ROUGH[8] = float[8](0.93, 0.88, 0.64, 0.74, 0.68, 0.78, 0.96, 0.55);
const float NATURAL[8] = float[8](1.0, 1.0, 1.0, 0.0, 0.0, 0.0, 1.0, 1.0);

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float layer_at(ivec2 p) {
	p = clamp(p, ivec2(0), ivec2(map_tiles) - 1);
	return floor(texelFetch(layer_index, p, 0).r * 255.0 + 0.5);
}

void fragment() {
	vec2 wxz = world_pos.xz;
	vec2 map_uv = wxz / tile_size + map_tiles * 0.5;
	if (texture(hole, map_uv / map_tiles).r > 0.5) {
		discard;
	}
	float natural_here = NATURAL[int(layer_at(ivec2(floor(map_uv))))];
	vec2 tp = map_uv - 0.5 + (texture(grime, wxz * 0.041).gb - 0.5) * 1.5 * natural_here;
	vec2 ti = floor(tp);
	vec2 tf = tp - ti;
	vec2 sw = tf * tf * (3.0 - 2.0 * tf);
	ivec2 i0 = ivec2(ti);
	float l0 = layer_at(i0);
	float l1 = layer_at(i0 + ivec2(1, 0));
	float l2 = layer_at(i0 + ivec2(0, 1));
	float l3 = layer_at(i0 + ivec2(1, 1));
	vec2 uv = wxz / metres_per_repeat;
	vec4 a0 = texture(layer_albedo, vec3(uv, l0));
	vec4 a1 = texture(layer_albedo, vec3(uv, l1));
	vec4 a2 = texture(layer_albedo, vec3(uv, l2));
	vec4 a3 = texture(layer_albedo, vec3(uv, l3));
	vec4 corner = vec4((1.0 - sw.x) * (1.0 - sw.y), sw.x * (1.0 - sw.y), (1.0 - sw.x) * sw.y, sw.x * sw.y);
	vec4 hw = vec4(a0.a, a1.a, a2.a, a3.a) + corner * mix(10.0, 3.5, natural_here);
	vec4 bw = max(hw - (max(max(hw.x, hw.y), max(hw.z, hw.w)) - 0.22), 0.0);
	bw /= bw.x + bw.y + bw.z + bw.w;
	vec3 albedo = a0.rgb * bw.x + a1.rgb * bw.y + a2.rgb * bw.z + a3.rgb * bw.w;
	float dominant = bw.x > 0.5 ? l0 : bw.y > 0.5 ? l1 : bw.z > 0.5 ? l2 : bw.w > 0.5 ? l3 : l0;
	float dist = length(world_pos - CAMERA_POSITION_WORLD);
	vec3 far_scale = texture(layer_albedo, vec3(uv.yx * 0.29 + 0.37, dominant)).rgb;
	albedo = mix(albedo, far_scale, smoothstep(5.0, 28.0, dist) * 0.6 * NATURAL[int(dominant)]);
	vec3 n = texture(layer_normal, vec3(uv, l0)).rgb * bw.x + texture(layer_normal, vec3(uv, l1)).rgb * bw.y
		+ texture(layer_normal, vec3(uv, l2)).rgb * bw.z + texture(layer_normal, vec3(uv, l3)).rgb * bw.w;
	vec3 shade = texture(tone, map_uv / map_tiles).rgb * 2.0;
	float rough = ROUGH[int(l0)] * bw.x + ROUGH[int(l1)] * bw.y + ROUGH[int(l2)] * bw.z + ROUGH[int(l3)] * bw.w;
	ALBEDO = albedo * shade * (1.0 - wetness * 0.35);
	NORMAL_MAP = mix(n, vec3(0.5, 0.5, 1.0), smoothstep(12.0, 70.0, dist) * 0.55);
	ROUGHNESS = mix(rough, rough * 0.6, wetness);
}
