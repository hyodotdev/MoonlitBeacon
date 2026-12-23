shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, depth_test_inverted, shadows_disabled;
stencil_mode read, compare_not_equal, 1;

// The hero where something stands in front: a flat shape in the hero's own colour.
uniform vec4 color : source_color = vec4(0.45, 0.75, 1.0, 0.55);

varying float high;

void vertex() {
	high = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
}

void fragment() {
	// What dips into the ground is not behind anything.
	if (high < 0.12) {
		discard;
	}
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 1.6);
	ALBEDO = mix(color.rgb, vec3(1.0), edge * 0.6);
	ALPHA = color.a * (0.55 + 0.45 * edge);
}
