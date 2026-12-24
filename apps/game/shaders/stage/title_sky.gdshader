shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled;

#include "title_night.gdshaderinc"

uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform vec2 span = vec2(120.0, 80.0);

varying vec2 at;

void vertex() {
	at = (UV - 0.5) * vec2(span.x, -span.y);
}

void fragment() {
	vec3 color = strip(night(at), low.rgb, ridge(at.x), at);
	color = strip(color, last.rgb, -9.0 + wander(at.x + 5.0, 5.2) * 0.6, at);
	ALBEDO = color * pow(texture(grain, at / 17.0).r, 1.6) * 1.06;
}
