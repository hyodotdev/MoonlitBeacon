shader_type spatial;
render_mode unshaded, shadows_disabled;

// A character, a building or a whole flock of small spirits: the painted picture under soft light,
// with a cool rim. In a flock (`many`) what differs from one spirit to the next comes with it.
// Colour: tint and how much of it is shown. Custom: how white it glows from a blow, and where in
// its wing beat it is.
#include "veil.gdshaderinc"
#include "actor_move.gdshaderinc"
#include "light.gdshaderinc"
#include "grade.gdshaderinc"

uniform bool many = false;
// The clock of the fight, for a flock: wings stop with it.
uniform float clock = 0.0;
uniform sampler2D paint : source_color, filter_linear_mipmap;
uniform vec4 tint : source_color = vec4(1.0);
uniform vec4 flash : source_color = vec4(1.0, 1.0, 1.0, 0.0);
uniform float lift = 1.12;
uniform float glow = 0.0;
uniform float rim = 1.0;
uniform float shown = 1.0;

varying flat vec4 own;
varying flat vec4 blow;

void vertex() {
	if (many) {
		own = COLOR;
		blow = vec4(1.0, 1.0, 1.0, INSTANCE_CUSTOM.x);
		VERTEX = moved(VERTEX, clock, INSTANCE_CUSTOM.y);
	} else {
		own = vec4(tint.rgb, shown);
		blow = flash;
		VERTEX = moved(VERTEX, TIME, 0.0);
	}
}

void fragment() {
	vec3 color = texture(paint, UV).rgb * lift * own.rgb;
	if (veiled(FRAGCOORD.xy, own.a)) {
		discard;
	}
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.6) * rim;
	vec3 shine = mix(color * edge * vec3(0.35, 0.45, 0.75) + color * glow, blow.rgb, blow.a);
	ALBEDO = graded(lit(color * (1.0 - blow.a), light_on(NORMAL, VERTEX, VIEW_MATRIX, 1.0), shine));
}
