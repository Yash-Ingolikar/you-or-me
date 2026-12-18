shader_type spatial;
// Ash's guard: a glowing shell of hexagons, bright at the rim. hit flashes it; energy dims it
// and it flickers when almost spent.
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_add;

instance uniform float energy = 1.0;
instance uniform float hit = 0.0;
uniform vec4 tint : source_color = vec4(0.35, 0.65, 1.0, 1.0);

float hex_dist(vec2 p) {
	p = abs(p);
	return max(dot(p, normalize(vec2(1.0, 1.732))), p.x);
}

void fragment() {
	float rim = pow(1.0 - abs(dot(NORMAL, VIEW)), 2.2);
	vec2 g = vec2(UV.x * 26.0, UV.y * 15.0 - TIME * 0.7);
	vec2 rr = vec2(1.0, 1.732);
	vec2 hh = rr * 0.5;
	vec2 a = mod(g, rr) - hh;
	vec2 b = mod(g - hh, rr) - hh;
	vec2 gv = dot(a, a) < dot(b, b) ? a : b;
	float lines = smoothstep(0.40, 0.48, hex_dist(gv));
	float sweep = smoothstep(0.08, 0.0, abs(fract(UV.y * 1.0 - TIME * 0.5) - 0.5)) * 0.4;
	float flicker = energy < 0.3 ? 0.55 + 0.45 * step(0.5, fract(TIME * 11.0)) : 1.0;
	float glow = (rim * 1.5 + lines * (0.25 + rim) * 0.6 + sweep * lines + 0.05) * (0.35 + 0.65 * energy) * flicker;
	ALBEDO = tint.rgb * glow * 1.6 + vec3(0.8, 0.9, 1.0) * hit * (0.4 + rim);
}
