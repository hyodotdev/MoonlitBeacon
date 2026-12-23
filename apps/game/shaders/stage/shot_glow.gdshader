shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, cull_disabled;

// Soft light round a shot and along its tail.
varying vec4 tone;

void vertex() {
	tone = COLOR;
}

void fragment() {
	float soft = clamp(1.0 - length(UV * 2.0 - 1.0), 0.0, 1.0);
	ALBEDO = tone.rgb;
	ALPHA = soft * soft * tone.a;
}
