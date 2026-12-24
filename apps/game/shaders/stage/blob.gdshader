shader_type spatial;
render_mode unshaded, depth_draw_never, shadows_disabled;

// The soft shadow under someone who moves.
varying float dark;

void vertex() {
	dark = COLOR.a;
}

void fragment() {
	float soft = clamp(1.25 - length(UV * 2.0 - 1.0) * 1.25, 0.0, 1.0);
	ALBEDO = vec3(0.02, 0.03, 0.09);
	ALPHA = smoothstep(0.0, 0.62, soft) * dark;
}
