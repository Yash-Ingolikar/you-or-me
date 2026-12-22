shader_type spatial;
// Build 20: the hero who stayed walks on as a spirit: a glowing see-through outline of light.
render_mode unshaded, blend_add, depth_draw_never, cull_back;

uniform vec4 tint : source_color = vec4(0.55, 0.82, 1.0, 1.0);

void fragment() {
	float rim = 1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float flick = 0.82 + 0.18 * sin(TIME * 3.0 + VERTEX.y * 5.0);
	ALBEDO = tint.rgb * (0.18 + 1.7 * pow(rim, 2.2)) * flick;
}
