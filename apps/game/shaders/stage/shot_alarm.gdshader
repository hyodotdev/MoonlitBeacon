shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, cull_disabled, depth_test_disabled;

// Light of a shot that can hurt. Nothing hides it: a bullet behind a tree must still be seen.
varying vec4 tone;

void vertex() {
	tone = COLOR;
}

void fragment() {
	float far = length(UV * 2.0 - 1.0);
	float soft = clamp(1.0 - far, 0.0, 1.0);
	ALBEDO = tone.rgb;
	// A halo: the shot in the middle keeps its own colours.
	ALPHA = soft * (0.12 + 0.88 * smoothstep(0.2, 0.55, far)) * tone.a;
}
