shader_type spatial;
render_mode unshaded, shadows_disabled;

// Everything that flies. The corners carry a recipe (`ShotShapes`): red is the shot's own colour,
// green how white-hot, blue ink. What differs from shot to shot comes with it: its colour, and how
// much of it is still there.
#include "grade.gdshaderinc"

varying flat vec4 own;
// 1 for what hurts: white-hot in the middle and deep at the rim from wherever it is seen, the look a
// bullet has had since the first shooting games.
uniform float heart = 0.0;

void vertex() {
	own = INSTANCE_CUSTOM;
}

void fragment() {
	if (own.a < 0.99) {
		// Whatever fades does so in a pattern, so it needs no sorting.
		vec2 cell = floor(mod(FRAGCOORD.xy * 0.5, 4.0));
		float grain = fract(dot(cell, vec2(0.4375, 0.1875)) + 0.05);
		if (grain > own.a) {
			discard;
		}
	}
	// The light of the night comes from the upper left.
	float lit = 0.5 + 0.5 * dot(NORMAL, normalize(vec3(-0.45, 0.75, 0.5)));
	vec3 tint = own.rgb * mix(0.62, 1.12, smoothstep(0.1, 0.85, lit));
	float shine = pow(max(dot(NORMAL, normalize(vec3(-0.35, 0.6, 0.72))), 0.0), 22.0);
	vec3 color = mix(tint, mix(own.rgb, vec3(1.0), 0.86), clamp(COLOR.g, 0.0, 1.0)) * clamp(COLOR.r + COLOR.g, 0.0, 1.0);
	color = mix(color, vec3(1.0, 0.97, 0.98), heart * smoothstep(0.72, 0.9, NORMAL.z) * step(COLOR.g, 0.05));
	color = mix(color, vec3(0.1, 0.07, 0.2), COLOR.b);
	ALBEDO = graded(color + vec3(shine * 0.75 * (1.0 - heart)));
}
