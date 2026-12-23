shader_type spatial;
render_mode unshaded, depth_draw_never, shadows_disabled;

// The mark under the hero: a thin bright ring and a breath of light inside it.
uniform vec4 color : source_color = vec4(0.31, 0.76, 1.0, 1.0);

void fragment() {
	float far = length(UV * 2.0 - 1.0);
	float inside = smoothstep(1.0, 0.96, far);
	float line = smoothstep(0.84, 0.92, far) * inside;
	ALBEDO = mix(color.rgb, vec3(1.0), line * 0.45);
	ALPHA = (inside * 0.16 + line * 0.6) * color.a;
}
