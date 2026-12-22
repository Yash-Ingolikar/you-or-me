shader_type spatial;
// Build 20: real-looking ice for Manali (frozen puddles, the cave trap, Ana's ice wall): deep blue inside,
// white cracks at two sizes, frost, a bright rim, sparkling glints, and the world seen bent through it.
render_mode blend_mix, cull_back, specular_schlick_ggx;

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform vec4 deep : source_color = vec4(0.1, 0.36, 0.62, 1.0);
uniform vec4 pale : source_color = vec4(0.8, 0.94, 1.0, 1.0);
uniform float body = 0.72;       // how much of the ice's own colour covers what is behind it
uniform float crack_scale = 1.4;
uniform float bend = 0.035;      // how much it bends what is behind it
uniform sampler2D reflection_tex : source_color, filter_linear, repeat_disable;  // build 21: the mirror camera
uniform float reflect_amount = 0.0;
varying vec3 wpos;
varying vec3 wnrm;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

vec2 hash2(vec2 p) {
	p = vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)));
	return fract(sin(p) * 43758.5453);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash2(i).x;
	float b = hash2(i + vec2(1.0, 0.0)).x;
	float c = hash2(i + vec2(0.0, 1.0)).x;
	float d = hash2(i + vec2(1.0, 1.0)).x;
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

// distance to the nearest cell border of a Voronoi pattern: the cracks
float crack_edge(vec2 x) {
	vec2 n = floor(x);
	vec2 f = fract(x);
	vec2 mg = vec2(0.0);
	vec2 mr = vec2(0.0);
	float md = 8.0;
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 g = vec2(float(i), float(j));
			vec2 r = g + hash2(n + g) - f;
			float d = dot(r, r);
			if (d < md) { md = d; mr = r; mg = g; }
		}
	}
	md = 8.0;
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 g = mg + vec2(float(i), float(j));
			vec2 r = g + hash2(n + g) - f;
			if (dot(mr - r, mr - r) > 0.00001) {
				md = min(md, dot(0.5 * (mr + r), normalize(r - mr)));
			}
		}
	}
	return md;
}

void fragment() {
	vec3 an = abs(wnrm);
	vec2 uv = an.y > max(an.x, an.z) ? wpos.xz : (an.x > an.z ? wpos.zy : wpos.xy);
	float c1 = 1.0 - smoothstep(0.0, 0.03, crack_edge(uv * crack_scale));
	float c2 = 1.0 - smoothstep(0.0, 0.02, crack_edge(uv * crack_scale * 2.9 + 3.7));
	float crack = clamp(c1 + 0.55 * c2, 0.0, 1.0);
	float frost = smoothstep(0.5, 0.95, vnoise(uv * 5.0) * 0.6 + vnoise(uv * 13.0) * 0.4) * 0.6;
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	float depth = 0.45 + 0.35 * vnoise(uv * 0.9);
	vec3 col = mix(deep.rgb, pale.rgb, depth);
	col = mix(col, vec3(1.0), clamp(crack * 0.8 + frost + fres * 0.55, 0.0, 1.0));
	vec2 suv = SCREEN_UV + NORMAL.xy * bend * (0.6 + vnoise(uv * 3.0));
	vec3 behind = textureLod(screen_tex, suv, 1.5).rgb * vec3(0.55, 0.82, 1.0);
	ALBEDO = mix(behind, col, clamp(body + crack * 0.3, 0.0, 1.0));
	ROUGHNESS = 0.05 + crack * 0.35 + frost * 0.5;
	SPECULAR = 0.9;
	float glint = smoothstep(0.93, 1.0, vnoise(uv * 38.0 + VIEW.xy * 4.0)) * (1.0 - frost);
	EMISSION = pale.rgb * (glint * 2.2 + fres * 0.3 + crack * 0.08);
	if (reflect_amount > 0.0) {  // build 21: planar reflection (Manali's frozen puddles, high quality)
		vec2 ruv = vec2(SCREEN_UV.x, 1.0 - SCREEN_UV.y) + (vec2(vnoise(uv * 6.0), vnoise(uv * 6.0 + 9.1)) - 0.5) * 0.012;
		float k = reflect_amount * (0.45 + 0.55 * fres) * (1.0 - crack) * (1.0 - frost);
		ALBEDO *= 1.0 - 0.7 * k;
		EMISSION += texture(reflection_tex, ruv).rgb * k * vec3(0.8, 0.93, 1.0);
	}
}
