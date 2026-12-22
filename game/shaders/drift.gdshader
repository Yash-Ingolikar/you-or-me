shader_type spatial;
// Build 21: snow (Manali) and sand (Hampi) drifting over the ground. A flow map (RG = direction, drawn in code)
// moves stretched streaks along a wind that bends in eddies; two phases half a cycle apart hide the reset.
render_mode blend_mix, depth_draw_never, cull_back;

uniform sampler2D flow_tex : filter_linear, repeat_enable;
uniform sampler2D streak_tex : filter_linear_mipmap, repeat_enable;
uniform vec4 tint : source_color = vec4(1.0);
uniform float strength = 0.4;
uniform float speed = 0.5;
varying vec2 wxz;

void vertex() {
	wxz = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	vec2 f = texture(flow_tex, wxz / 90.0).rg * 2.0 - 1.0;
	float t = TIME * speed;
	float p0 = fract(t);
	float p1 = fract(t + 0.5);
	float w = abs(p0 - 0.5) * 2.0;
	vec2 q = mat2(vec2(0.97, -0.24), vec2(0.24, 0.97)) * wxz;  // the main wind along x
	vec2 suv = q * vec2(0.022, 0.11);
	float s0 = texture(streak_tex, suv - f * p0 * 0.4).r;
	float s1 = texture(streak_tex, suv - f * p1 * 0.4 + vec2(0.37, 0.61)).r;
	float s = smoothstep(0.5, 0.88, mix(s0, s1, w));
	float edge = 1.0 - smoothstep(0.7, 1.0, max(abs(UV.x - 0.5), abs(UV.y - 0.5)) * 2.0);
	ALBEDO = tint.rgb;
	ROUGHNESS = 0.95;
	ALPHA = s * strength * edge;
}
