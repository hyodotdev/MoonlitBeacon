shader_type spatial;
render_mode diffuse_lambert_wrap, specular_disabled;

// The small spirits: like `actor`, but a whole kind is one drawing, so what differs from one
// spirit to the next comes with it. Colour: tint and how much of it is shown. Custom: how white
// it glows from a blow, and where in its wing beat it is.
#include "veil.gdshaderinc"
#include "actor_move.gdshaderinc"

uniform float clock = 0.0;

uniform sampler2D paint : source_color, filter_linear_mipmap;
uniform float lift = 1.12;
uniform float glow = 0.0;
uniform float rim = 1.0;

varying flat vec4 own;
varying flat float flash;

void vertex() {
	own = COLOR;
	flash = INSTANCE_CUSTOM.x;
	VERTEX = moved(VERTEX, clock, INSTANCE_CUSTOM.y);
}

void fragment() {
	vec3 color = texture(paint, UV).rgb * lift * own.rgb;
	if (veiled(FRAGCOORD.xy, own.a)) {
		discard;
	}
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.6) * rim;
	ALBEDO = mix(color, vec3(0.0), flash);
	ROUGHNESS = 1.0;
	EMISSION = mix(color * edge * vec3(0.35, 0.45, 0.75) + color * glow, vec3(1.0), flash);
}
