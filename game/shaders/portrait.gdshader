// Round portrait with a coloured ring, for the HUD.
shader_type canvas_item;
uniform vec4 ring_color : source_color = vec4(1.0);
uniform float grey = 0.0;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	vec4 c = texture(TEXTURE, UV);
	vec4 bg = vec4(0.10, 0.11, 0.15, 0.92);
	vec3 col = mix(bg.rgb, c.rgb, c.a);
	col = mix(col, vec3(dot(col, vec3(0.3, 0.59, 0.11))) * 0.6, grey);
	float ring = smoothstep(0.84, 0.87, r);
	col = mix(col, ring_color.rgb, ring);
	COLOR = vec4(col, smoothstep(1.0, 0.97, r));
}
