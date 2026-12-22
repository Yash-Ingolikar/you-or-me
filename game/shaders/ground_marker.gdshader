// Flat markers on the ground: aim cones, landing rings, enemy wind-ups, heal and revive circles.
// Used on a 2 x 2 PlaneMesh scaled by the radius; local +Z is "forward".
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

instance uniform vec4 color : source_color = vec4(1.0, 0.2, 0.2, 0.5);
instance uniform float fill = 1.0;      // 0..1: the inner part that is "charged" (wind-up, revive)
instance uniform float cone_cos = -1.0; // -1 = full circle, else cos of the half angle
instance uniform float ring = 0.0;      // > 0: outline only, this thick (fraction of the radius)
instance uniform float outline = 0.0;   // build 18: > 0 adds a dark edge (cone sides + rim) this thick, and moving bands
instance uniform vec4 outline_color : source_color = vec4(0.25, 0.03, 0.0, 0.95);

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float r = length(p);
	if (r > 1.0) discard;
	if (cone_cos > -1.0 && r > 0.02 && p.y / r < cone_cos) discard;
	float soft = smoothstep(1.0, 0.95, r);
	float a;
	if (ring > 0.0) {
		if (r < 1.0 - ring) discard;
		a = soft;
	} else {
		float edge = step(0.9, r);
		float inner = r <= fill ? 0.55 : 0.18;
		a = max(inner, edge * 0.9) * soft;
	}
	vec3 col = color.rgb;
	float alpha = color.a * a;
	if (outline > 0.0) {  // readable on bright snow: solid dark rim and sides, flame bands running outward
		float edge_d = 1.0 - r;
		if (cone_cos > -1.0) {
			float s0 = sqrt(max(0.0, 1.0 - cone_cos * cone_cos));
			edge_d = min(edge_d, min(abs(p.x * cone_cos - p.y * s0), abs(p.x * cone_cos + p.y * s0)));
		}
		float band = 0.75 + 0.25 * step(0.5, fract(r * 3.0 - TIME * 1.6));
		alpha = color.a * band * smoothstep(0.0, 0.12, r);
		if (edge_d < outline) {
			col = outline_color.rgb;
			alpha = outline_color.a;
		}
	}
	ALBEDO = col;
	ALPHA = alpha;
}
