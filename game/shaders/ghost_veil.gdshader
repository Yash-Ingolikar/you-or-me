shader_type spatial;
// Build 23: the ghost's veil, in place of legs (the same look as the finale films). UV.x = angle round the waist (0..1),
// UV.y = 0 at the belt, 1 at the hem. Wavy scalloped hem, strength 100% at the belt to 45% at the hem, a thin bright hem line.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled;

uniform vec4 tint : source_color = vec4(0.55, 0.82, 1.0, 1.0);
uniform float trail = 0.0;  // 0 at rest, 1 when gliding at full speed: the hem streams back further

varying float q;
varying float rim_n;

void vertex() {
	float a = UV.x * TAU;
	q = UV.y;
	float len = 0.52 * (1.0 + q * (0.17 * sin(6.0 * a + 0.9 * TIME) + 0.07 * sin(2.0 * a - 0.7 * TIME)));
	vec2 r = mix(vec2(0.142, 0.108), vec2(0.217, 0.193), q);
	float fold = 1.0 + 0.06 * q * sin(9.0 * a + 1.3 * TIME);
	VERTEX = vec3(sin(a) * r.x * fold, -len * q, cos(a) * r.y * fold);
	VERTEX.z -= (0.14 + 0.22 * trail) * q * q;  // curves back, more when moving
	VERTEX.x += 0.02 * q * sin(TIME * 1.7);
	vec3 n = normalize(vec3(sin(a), 0.25, cos(a)));
	NORMAL = n;
	rim_n = 0.0;
}

void fragment() {
	float rim = 1.0 - abs(dot(normalize(NORMAL), normalize(VIEW)));
	float strength = mix(1.0, 0.45, q);
	float hem = smoothstep(0.9, 0.985, q) * (1.0 - smoothstep(0.985, 1.0, q));
	float flick = 0.85 + 0.15 * sin(TIME * 3.0 + q * 6.0);
	float side = FRONT_FACING ? 1.0 : 0.45;  // the inside of the veil adds less, so the two layers don't burn white
	ALBEDO = tint.rgb * ((0.07 + 0.95 * pow(rim, 2.0)) * strength * side + 1.1 * hem) * flick;
}
