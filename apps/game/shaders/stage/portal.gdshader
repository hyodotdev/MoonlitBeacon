shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

// The moonlight that turns inside an open gate.
uniform vec4 color : source_color = vec4(0.5, 0.75, 1.0, 1.0);
uniform float open = 1.0;

void fragment() {
	vec2 at = UV * 2.0 - 1.0;
	float far = length(at * vec2(1.0, 0.94));
	float turn = atan(at.y, at.x);
	float arms = 0.5 + 0.5 * sin(turn * 3.0 + far * 9.0 - TIME * 2.4);
	float fine = 0.5 + 0.5 * sin(turn * 5.0 - far * 14.0 + TIME * 1.7);
	vec3 deep = color.rgb * 0.45;
	vec3 light = mix(deep, color.rgb, arms);
	light = mix(light, vec3(1.0), smoothstep(0.6, 0.0, far) * 0.75 + fine * arms * 0.25);
	ALBEDO = light;
	ALPHA = smoothstep(1.0, 0.86, far) * open;
}
