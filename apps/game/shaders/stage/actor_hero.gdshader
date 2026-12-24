shader_type spatial;
render_mode diffuse_lambert_wrap, specular_disabled;
stencil_mode write, compare_always, 1;

// The hero: as `actor.gdshader`, and leaves a mark where it is seen, for `actor_behind`.
#include "veil.gdshaderinc"
#include "actor_move.gdshaderinc"

uniform sampler2D paint : source_color, filter_linear_mipmap;
uniform vec4 tint : source_color = vec4(1.0);
uniform vec4 flash : source_color = vec4(1.0, 1.0, 1.0, 0.0);
uniform float lift = 1.12;
uniform float glow = 0.0;
uniform float rim = 1.0;
uniform float shown = 1.0;

void vertex() {
	VERTEX = moved(VERTEX, TIME, 0.0);
}

void fragment() {
	vec3 color = texture(paint, UV).rgb * lift * tint.rgb;
	if (veiled(FRAGCOORD.xy, shown)) {
		discard;
	}
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.6) * rim;
	// A blow brightens the hero and leaves the face to be seen under it.
	ALBEDO = mix(color, vec3(0.0), flash.a * 0.4);
	ROUGHNESS = 1.0;
	EMISSION = mix(color * edge * vec3(0.35, 0.45, 0.75) + color * glow, flash.rgb, flash.a);
}
