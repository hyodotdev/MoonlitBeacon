shader_type spatial;
render_mode unshaded, depth_draw_never, shadows_disabled;

// The mark under the hero: a thin bright ring and a breath of light inside it. Every bullet that only
// brushes past fills it with gold, from the far side round both ways to the near one.
uniform vec4 color : source_color = vec4(0.31, 0.76, 1.0, 1.0);
uniform float filled = 0.0;
uniform float heat = 0.0;

void fragment() {
	vec2 at = UV * 2.0 - 1.0;
	float far = length(at);
	float inside = smoothstep(1.0, 0.96, far);
	float line = smoothstep(0.84, 0.92, far) * inside;
	float round_way = abs(atan(at.x, -at.y)) / PI;
	float gold = step(round_way, filled) * step(0.001, filled);
	float band = smoothstep(0.7, 0.78, far) * inside * gold;
	float beat = 0.8 + 0.2 * sin(TIME * 9.0) * step(0.8, filled);
	vec3 paint = mix(color.rgb, vec3(1.0), line * 0.45);
	ALBEDO = mix(paint, vec3(1.0, 0.82, 0.3), band * beat);
	ALPHA = max((inside * (0.16 + 0.14 * heat) + line * 0.6) * color.a, band * 0.95 * beat);
}
