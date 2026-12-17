// A small health bar that always faces the camera (used over enemies).
shader_type spatial;
render_mode unshaded, cull_disabled, depth_test_disabled, shadows_disabled;

instance uniform float value = 1.0;

void vertex() {
	// billboard: keep the quad's centre, turn it to face the camera
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}

void fragment() {
	vec2 uv = UV;
	float border = 0.06;
	bool inside = uv.x > border * 0.2 && uv.x < 1.0 - border * 0.2 && uv.y > border && uv.y < 1.0 - border;
	vec3 col = vec3(0.05);
	if (inside) {
		float x = (uv.x - border * 0.2) / (1.0 - border * 0.4);
		col = x <= value ? mix(vec3(0.95, 0.2, 0.15), vec3(1.0, 0.75, 0.2), value) : vec3(0.18, 0.16, 0.16);
	}
	ALBEDO = col;
	ALPHA = 0.92;
}
