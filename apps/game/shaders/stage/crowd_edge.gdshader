shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled;

// The ink line round the small spirits. See `crowd` for what comes with each of them.
#include "veil.gdshaderinc"
#include "actor_move.gdshaderinc"

uniform float clock = 0.0;

uniform float width = 0.022;
uniform vec4 ink : source_color = vec4(0.13, 0.11, 0.28, 1.0);

varying flat float shown;

void vertex() {
	shown = COLOR.a;
	VERTEX = moved(VERTEX, clock, INSTANCE_CUSTOM.y) + NORMAL * width;
}

void fragment() {
	if (veiled(FRAGCOORD.xy, shown)) {
		discard;
	}
	ALBEDO = ink.rgb;
}
