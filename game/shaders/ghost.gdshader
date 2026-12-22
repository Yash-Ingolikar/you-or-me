shader_type spatial;
// Build 20: the hero who stayed walks on as a spirit: a glowing see-through outline of light.
// Build 23 (Yash): a proper ghost. From the belt down the body is gone; a soft veil (ghost_veil.gdshader) hangs there instead.
render_mode unshaded, blend_add, depth_draw_never, cull_back;

uniform vec4 tint : source_color = vec4(0.55, 0.82, 1.0, 1.0);
uniform float cut_y = -100.0;  // world height of the belt: nothing of the body shows below it

varying float world_y;

void vertex() {
	world_y = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
}

void fragment() {
	float keep = smoothstep(cut_y - 0.01, cut_y + 0.07, world_y);
	if (keep <= 0.0) {
		discard;
	}
	float rim = 1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float flick = 0.82 + 0.18 * sin(TIME * 3.0 + world_y * 5.0);
	ALBEDO = tint.rgb * (0.18 + 1.7 * pow(rim, 2.2)) * flick * keep;
}
