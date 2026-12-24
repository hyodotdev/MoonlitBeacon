shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;

// The light that stands over a beacon nobody has lit yet, to be seen from far away.
uniform vec4 warm : source_color = vec4(1.0, 0.78, 0.38, 1.0);
uniform float shown = 1.0;

void vertex() {
	mat4 facing = mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = VIEW_MATRIX * facing;
}

void fragment() {
	float up = 1.0 - UV.y;
	float across = abs(UV.x * 2.0 - 1.0);
	float wide = mix(0.95, 0.55, up);
	float body = pow(clamp(1.0 - across / wide, 0.0, 1.0), 1.4);
	float core = pow(clamp(1.0 - across / (wide * 0.35), 0.0, 1.0), 2.0);
	float fade = smoothstep(0.0, 0.08, up) * pow(1.0 - up, 1.3);
	float drift = 0.85 + 0.15 * sin(up * 16.0 - TIME * 2.6);
	ALBEDO = mix(warm.rgb, vec3(1.0, 0.95, 0.8), core * 0.6);
	ALPHA = (body * 0.6 + core * 0.45) * fade * drift * shown;
}
