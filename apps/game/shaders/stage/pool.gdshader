shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled;

// Lamplight on the ground.
varying vec4 tone;

void vertex() {
	tone = COLOR;
}

void fragment() {
	float far = length(UV * 2.0 - 1.0);
	float soft = clamp(1.0 - far, 0.0, 1.0);
	ALBEDO = tone.rgb;
	ALPHA = soft * soft * tone.a * (0.94 + 0.06 * sin(TIME * 2.3 + tone.r * 40.0));
}
