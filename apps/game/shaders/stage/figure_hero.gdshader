shader_type spatial;
render_mode unshaded, shadows_disabled;
stencil_mode write, compare_always, 1;

// The hero: as `figure.gdshader`, and leaves a mark where it is seen, for `figure_behind`.
#include "veil.gdshaderinc"
#include "actor_move.gdshaderinc"
#include "light.gdshaderinc"
#include "grade.gdshaderinc"

uniform sampler2D paint : source_color, filter_linear_mipmap;
uniform vec4 tint : source_color = vec4(1.0);
uniform vec4 flash : source_color = vec4(1.0, 1.0, 1.0, 0.0);
uniform float lift = 1.12;
uniform float glow = 0.0;
uniform float rim = 1.0;
uniform float shown = 1.0;
// On a sheet of its own (`FigureView`) the hero has a light of its own, whatever the night does.
uniform vec3 own_sky = vec3(0.0);
uniform vec3 own_sun = vec3(0.0);
uniform vec3 own_sun_way = vec3(0.0, 1.0, 0.0);

void vertex() {
	VERTEX = moved(VERTEX, TIME, 0.0);
}

void fragment() {
	vec3 color = texture(paint, UV).rgb * lift * tint.rgb;
	if (veiled(FRAGCOORD.xy, shown)) {
		discard;
	}
	vec3 light;
	if (own_sun.r > 0.0) {
		light = own_sky + own_sun * met(NORMAL, (VIEW_MATRIX * vec4(own_sun_way, 0.0)).xyz, 1.0);
	} else {
		light = light_on(NORMAL, VERTEX, VIEW_MATRIX, 1.0);
	}
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.6) * rim;
	vec3 shine = mix(color * edge * vec3(0.35, 0.45, 0.75) + color * glow, flash.rgb, flash.a);
	// A blow brightens the hero and leaves the face to be seen under it.
	vec3 seen = lit(color * (1.0 - flash.a * 0.4), light, shine);
	ALBEDO = own_sun.r > 0.0 ? seen : graded(seen);
}
