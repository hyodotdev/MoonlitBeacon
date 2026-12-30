shader_type canvas_item;
render_mode unshaded;

// The night while something in it is being explained: dark, but for a pool of light on the thing itself.

uniform vec2 size = vec2(808.0, 360.0);
uniform vec4 pool_a = vec4(0.0); // middle and half the size; no size, no pool
uniform vec4 pool_b = vec4(0.0);
uniform float there : hint_range(0.0, 1.0) = 0.0;
uniform vec4 dark : source_color = vec4(0.05, 0.04, 0.1, 0.7);
uniform vec4 warm : source_color = vec4(1.0, 0.8, 0.42, 1.0);

float away(vec2 at, vec4 pool) {
	if (pool.z <= 0.0) {
		return 9.0;
	}
	// Round for somebody who stands there, with corners for a row of cards or lanterns.
	float corners = mix(2.0, 4.0, smoothstep(1.2, 2.0, max(pool.z / pool.w, pool.w / pool.z)));
	vec2 off = abs(at - pool.xy) / pool.zw;
	return pow(pow(off.x, corners) + pow(off.y, corners), 1.0 / corners);
}

void fragment() {
	vec2 at = UV * size;
	float far = min(away(at, pool_a), away(at, pool_b));
	float shut = smoothstep(0.86, 1.16, far);
	// A breath of lamplight where the light ends, so that the edge is no hard ring.
	float glow = 0.34 * smoothstep(0.7, 1.02, far) * (1.0 - smoothstep(1.02, 1.5, far));
	COLOR = vec4(mix(dark.rgb, warm.rgb, glow), (dark.a * shut + glow * 0.5 * (1.0 - shut)) * there);
}
