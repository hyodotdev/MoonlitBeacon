shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled;
stencil_mode write, compare_always, 1;

// The ink line round the hero (see `figure_hero`): the same model a little thicker, seen from inside.
#include "veil.gdshaderinc"
#include "actor_move.gdshaderinc"

uniform float width = 0.022;
uniform vec4 ink : source_color = vec4(0.13, 0.11, 0.28, 1.0);
uniform float shown = 1.0;

void vertex() {
	VERTEX = moved(VERTEX, TIME, 0.0) + NORMAL * width;
}

void fragment() {
	if (veiled(FRAGCOORD.xy, shown)) {
		discard;
	}
	ALBEDO = ink.rgb;
}
