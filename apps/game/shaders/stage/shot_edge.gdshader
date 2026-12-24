shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled;

// The line round everything that flies. Dark round what hurts, the shot's own light round the hero's.
uniform float width = 0.06;
uniform float own_light = 0.0;
uniform vec4 ink : source_color = vec4(0.16, 0.05, 0.22, 1.0);

varying flat vec4 own;

void vertex() {
	own = INSTANCE_CUSTOM;
	VERTEX += NORMAL * width;
}

void fragment() {
	if (own.a < 0.5) {
		discard;
	}
	ALBEDO = mix(ink.rgb, own.rgb * 0.8, own_light);
}
