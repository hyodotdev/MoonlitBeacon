shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, cull_disabled;

// The streak behind a shot that can hurt: where it comes from, and by that where it goes.
varying vec4 tone;

void vertex() {
	tone = COLOR;
}

void fragment() {
	float along = UV.x;
	float across = abs(UV.y * 2.0 - 1.0) / max(along, 0.02);
	float soft = clamp(1.0 - across, 0.0, 1.0);
	ALBEDO = mix(tone.rgb, vec3(1.0), 0.35 * along * soft);
	ALPHA = soft * along * along * tone.a;
}
