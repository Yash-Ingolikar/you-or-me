// Red screen edge when your hero takes a hit.
shader_type canvas_item;
uniform float strength = 0.0;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float v = smoothstep(0.55, 1.35, length(p));
	COLOR = vec4(0.85, 0.05, 0.08, v * strength);
}
