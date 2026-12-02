// A flame on a card: a tongue of fire that narrows to a wandering point, dull red at its edge and
// tip, orange through its body and yellow only low down in its heart, with noise drawn up through
// it so that it licks and breaks. It is kept from burning out to white: a flame that does reads
// as a lamp, not a fire (the user, 2026-12-01: "more like a fire and less like a lightbulb").
uniform sampler2D noise : filter_linear, repeat_enable;
uniform float strength = 1.0;   // how bright one card is: less where many cards of one flame lie over each other

const vec3 EMBER = vec3(0.7, 0.09, 0.015);
const vec3 BODY = vec3(1.0, 0.42, 0.05);
const vec3 HEART = vec3(1.0, 0.8, 0.36);

void fragment() {
	float seed = fract(NODE_POSITION_WORLD.x * 0.37 + NODE_POSITION_WORLD.z * 0.73);
	float t = TIME * 1.7 + seed * 10.0;
	vec2 uv = vec2(UV.x, 1.0 - UV.y);   // y: 0 at the root, 1 at the tip
	float slow = texture(noise, vec2(uv.x * 0.6 + seed, uv.y * 0.7 - t * 0.55)).r;
	float quick = texture(noise, vec2(uv.x * 1.7 - seed, uv.y * 1.6 - t * 1.15)).g;
	float across = (uv.x - 0.5 + (slow - 0.5) * 0.34 * uv.y) * 2.0;   // the tip wanders, the root does not
	float tall = 0.78 + 0.22 * sin(t * 2.3 + slow * 6.0);             // it leaps and sinks
	float up = uv.y / tall;
	float wide = 0.72 * (1.0 - pow(clamp(up, 0.0, 1.0), 0.9)) * (0.8 + 0.4 * quick);
	float shape = (1.0 - smoothstep(wide * 0.45, wide, abs(across))) * smoothstep(0.0, 0.14, uv.y) * step(up, 1.0);
	shape *= smoothstep(0.18, 0.5, quick + (1.0 - up) * 0.75);        // torn into tongues toward the tip
	float heat = shape * (1.0 - up * 0.9) * (0.75 + 0.5 * quick) * (1.0 - abs(across) / max(wide, 0.001) * 0.5);
	vec3 colour = mix(EMBER, BODY, smoothstep(0.12, 0.45, heat));
	colour = mix(colour, HEART, smoothstep(0.55, 0.95, heat));
	ALBEDO = colour * shape * mix(0.55, 1.05, heat) * strength;
	ALPHA = 1.0;
}
