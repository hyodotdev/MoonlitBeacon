shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled, blend_mix, depth_draw_never;

// A cloud cut from paper as it is painted under temple eaves: round heads on a flat foot.

uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform vec4 dye : source_color = vec4(0.7, 0.68, 0.86, 1.0);
uniform float seed = 0.0;
uniform float shown = 1.0;

varying vec2 at;

float dice(float n) {
	return fract(sin(n * 78.233 + seed * 37.7) * 43758.5);
}

float cloud(vec2 spot) {
	float shape = 9.0;
	for (int i = 0; i < 5; i++) {
		float n = float(i);
		vec2 head = vec2(-1.3 + n * 0.65 + 0.16 * (dice(n) - 0.5), 0.0);
		float size = (0.3 + 0.3 * dice(n + 5.0)) * (1.0 - 0.17 * abs(n - 2.0));
		shape = min(shape, length((spot - head - vec2(0.0, size * 0.45)) / vec2(1.25, 1.0)) - size);
	}
	shape = min(shape, max(abs(spot.x) - 1.95, abs(spot.y - 0.02) - 0.1 * smoothstep(2.0, 1.2, abs(spot.x))));
	return max(shape, -spot.y - 0.08);
}

void vertex() {
	at = (UV - vec2(0.5, 0.62)) * vec2(4.6, -2.3);
}

void fragment() {
	float shape = cloud(at);
	float shade = cloud(at + vec2(-0.03, 0.09));
	float solid = smoothstep(0.012, -0.012, shape);
	float cast = smoothstep(0.03, -0.05, shade) * 0.3;
	vec3 color = mix(vec3(1.0, 0.97, 0.94), dye.rgb * mix(0.88, 1.06, smoothstep(-0.1, 0.7, at.y)),
		smoothstep(-0.015, -0.045, shape));
	// A line of the scissors inside, following the edge.
	color *= 1.0 - 0.14 * smoothstep(0.018, 0.0, abs(shape + 0.13));
	ALBEDO = mix(vec3(0.05, 0.04, 0.14), color * pow(texture(grain, at / 2.6 + seed).r, 1.6) * 1.05, solid);
	ALPHA = max(solid, cast) * shown;
}
