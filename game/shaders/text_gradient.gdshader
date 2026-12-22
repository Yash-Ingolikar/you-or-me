shader_type canvas_item;
// Build 20: title words filled top to bottom with two colours (the title, the credits).
uniform vec4 top : source_color = vec4(0.75, 0.88, 1.0, 1.0);
uniform vec4 bottom : source_color = vec4(0.35, 0.6, 0.95, 1.0);
uniform float height = 100.0;
varying float y;

void vertex() {
	y = VERTEX.y;
}

void fragment() {
	float f = clamp(y / height, 0.0, 1.0);
	vec4 c = mix(top, bottom, smoothstep(0.2, 0.85, f));
	COLOR = vec4(c.rgb, c.a * texture(TEXTURE, UV).a * COLOR.a);
}
