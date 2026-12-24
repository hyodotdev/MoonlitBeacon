shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled;

// The ink line round everything: the same model a little thicker, seen from inside.
// 0 one figure, 1 a flock (see `figure.gdshader`), 2 whatever flies (see `shot.gdshader`): dark
// round what hurts, the shot's own light round the hero's.
#include "veil.gdshaderinc"
#include "actor_move.gdshaderinc"

uniform int kind = 0;
uniform float clock = 0.0;
uniform float width = 0.022;
uniform vec4 ink : source_color = vec4(0.13, 0.11, 0.28, 1.0);
uniform float shown = 1.0;
uniform float own_light = 0.0;

varying flat vec4 own;

void vertex() {
	if (kind == 2) {
		own = INSTANCE_CUSTOM;
	} else if (kind == 1) {
		own = vec4(ink.rgb, COLOR.a);
		VERTEX = moved(VERTEX, clock, INSTANCE_CUSTOM.y);
	} else {
		own = vec4(ink.rgb, shown);
		VERTEX = moved(VERTEX, TIME, 0.0);
	}
	VERTEX += NORMAL * width;
}

void fragment() {
	if (kind == 2 ? own.a < 0.5 : veiled(FRAGCOORD.xy, own.a)) {
		discard;
	}
	ALBEDO = mix(ink.rgb, own.rgb * 0.8, own_light);
}
