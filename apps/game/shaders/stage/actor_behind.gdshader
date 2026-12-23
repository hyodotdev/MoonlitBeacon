shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, depth_test_inverted, shadows_disabled;
stencil_mode read, compare_not_equal, 1;

// The hero where something stands in front: the painted figure itself, lit up, with a bright line round
// it. A flat shape in the hero's colour was lost on a guardian of the same colour.
uniform sampler2D paint : source_color, filter_linear_mipmap;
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
	// Plain to see even behind a guardian: whoever has to dodge must never lose sight of the hero.
	vec3 seen = texture(paint, UV).rgb * 1.1;
	ALBEDO = mix(mix(seen, color.rgb, 0.12), vec3(1.0), smoothstep(0.35, 0.7, edge) * 0.7);
	ALPHA = 0.92;
}
