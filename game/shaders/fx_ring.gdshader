shader_type spatial;
// Ground effects on a 2x2 plane scaled by radius. style 0 heal range, 1 healing bloom,
// 2 vine trap, 3 shock ring. life fades it in and out (0..1).
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_mix;

instance uniform vec4 color = vec4(0.4, 1.0, 0.6, 1.0);
instance uniform vec4 color2 = vec4(1.0, 1.0, 1.0, 1.0);
instance uniform float style = 0.0;
instance uniform float life = 1.0;

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float r = length(p);
	float a = atan(p.y, p.x);
	float t = TIME;
	float alpha = 0.0;
	vec3 col = color.rgb;
	if (style < 0.5) {
		float edge = smoothstep(0.90, 0.97, r) * (1.0 - smoothstep(0.97, 1.0, r));
		float dash = step(0.6, fract(a / 6.2832 * 36.0 + t * 0.12)) * smoothstep(0.83, 0.845, r) * (1.0 - smoothstep(0.865, 0.88, r));
		float fill = (1.0 - smoothstep(0.0, 0.95, r)) * 0.10 * (0.8 + 0.2 * sin(t * 3.0));
		float wave = smoothstep(0.04, 0.0, abs(r - fract(t * 0.45))) * 0.35 * (1.0 - r);
		alpha = edge * 0.9 + dash * 0.5 + fill + wave;
		col = mix(color.rgb, color2.rgb, (dash + wave) * 0.5);
	} else if (style < 1.5) {
		float petal = 0.62 + 0.2 * cos(a * 6.0 + t * 0.6);
		float flower = smoothstep(petal, petal - 0.05, r) * (0.14 + 0.06 * sin(t * 4.0 + r * 9.0));
		float core = smoothstep(0.16, 0.06, r) * 0.35;
		float edge = smoothstep(0.9, 0.96, r) * (1.0 - smoothstep(0.97, 1.0, r));
		float rings = smoothstep(0.03, 0.0, abs(r - fract(t * 0.6 + 0.3))) * 0.4 * step(r, 1.0);
		alpha = flower + core + edge * 0.6 + rings * 0.7;
		col = mix(color.rgb, color2.rgb, core + flower * 1.5);
	} else if (style < 2.5) {
		float spikes = 0.80 + 0.12 * abs(sin(a * 9.0 + sin(a * 3.0) * 2.0));
		float thorns = smoothstep(spikes - 0.03, spikes, r) * (1.0 - smoothstep(0.97, 1.0, r));
		float veins = smoothstep(0.08, 0.0, abs(sin(a * 5.0 + r * 7.0 + sin(r * 11.0)))) * (1.0 - smoothstep(0.7, 0.95, r));
		float fill = (1.0 - smoothstep(0.6, 1.0, r)) * 0.22;
		alpha = thorns * 0.95 + veins * 0.5 + fill;
		col = mix(color.rgb, color2.rgb, veins);
	} else {
		float ring = smoothstep(0.08, 0.0, abs(r - 0.92));
		alpha = ring + (1.0 - smoothstep(0.0, 0.92, r)) * 0.12;
		col = color.rgb;
	}
	alpha *= step(r, 1.0) * color.a * clamp(life, 0.0, 1.0);
	ALBEDO = col * (style > 0.5 && style < 1.5 ? 1.4 : 2.2);
	ALPHA = clamp(alpha, 0.0, 1.0);
}
