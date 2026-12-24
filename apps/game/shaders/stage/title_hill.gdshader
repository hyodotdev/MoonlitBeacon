shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled;

// A far range of hills, cut out of one sheet of paper.

uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform vec2 span = vec2(100.0, 20.0);
uniform vec4 dye : source_color = vec4(0.25, 0.3, 0.5, 1.0);
uniform float seed = 1.0;
uniform float steep = 2.6;
uniform float pace = 0.12;
// How far the range has passed by.
uniform float shift = 0.0;
// How high the firs along the ridge stand, and how wide they are.
uniform vec2 firs = vec2(0.0, 1.0);

varying vec2 at;

float ridge(float x) {
	return steep * (0.62 * sin(x * pace + seed) + 0.34 * sin(x * pace * 2.37 + seed * 3.1)
		+ 0.13 * sin(x * pace * 5.9 + seed * 5.3)) + 0.05 * sin(x * 3.1);
}

float cut(float x) {
	float line = ridge(x);
	if (firs.x > 0.0) {
		float each = floor(x / firs.y);
		float luck = fract(sin(each * 91.7 + seed * 13.0) * 4375.5);
		float side = abs(fract(x / firs.y) - 0.5) * 2.0;
		float tall = firs.x * (0.45 + 0.55 * luck) * step(0.24, luck);
		// Three steps of branches, as scissors leave them.
		float tooth = side * 3.0;
		line += tall * max(0.0, 1.0 - side) * (0.8 + 0.2 * (1.0 - fract(tooth)));
	}
	return line;
}

void vertex() {
	at = (UV - vec2(0.5, 0.3)) * vec2(span.x, -span.y) + vec2(shift, 0.0);
}

void fragment() {
	float off = cut(at.x) - at.y;
	if (off < 0.0) {
		discard;
	}
	vec3 color = dye.rgb * mix(1.12, 0.8, smoothstep(0.0, 6.0, off));
	color = mix(mix(dye.rgb, vec3(1.0, 0.96, 0.92), 0.36), color, smoothstep(0.05, 0.13, off));
	ALBEDO = color * pow(texture(grain, at / 13.0 + seed).r, 1.7) * 1.05;
}
