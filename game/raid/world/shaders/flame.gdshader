// A flame on a card: noise drawn up through a flame's shape, white-hot at the root.
shader_type spatial;
render_mode blend_add, unshaded, cull_disabled, depth_draw_never, fog_disabled;

uniform sampler2D noise : filter_linear, repeat_enable;

void fragment() {
	float seed = fract(NODE_POSITION_WORLD.x * 0.37 + NODE_POSITION_WORLD.z * 0.73);
	float t = TIME * 1.5 + seed * 10.0;
	vec2 uv = vec2(UV.x, 1.0 - UV.y);
	float n = texture(noise, vec2(uv.x * 0.45 + seed, uv.y * 0.5 - t * 0.42)).r * 0.6 + texture(noise, vec2(uv.x * 1.1 - seed, uv.y * 1.1 - t * 0.8)).g * 0.4;
	float shape = (1.0 - uv.y) * (1.0 - pow(abs(uv.x - 0.5) * 2.0, 1.6));
	float f = smoothstep(0.3, 0.62, shape * 0.95 + n * 0.6 - uv.y * 0.4);
	ALBEDO = mix(vec3(1.0, 0.2, 0.02), vec3(1.0, 0.72, 0.22), smoothstep(0.25, 0.8, f * shape * 2.2)) * f * 4.5;
	ALPHA = 1.0;
}
