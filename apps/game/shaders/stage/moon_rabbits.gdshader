shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled, depth_draw_never;

// The shadow play on the far ridge of the title. It is only the night behind it, a little darker, so
// that it is found rather than shown. On the sheet black is shadow, white is a cut that lets some
// light through, and blue is the flour that flies up.
#include "title_night.gdshaderinc"

uniform sampler2D sheet : filter_linear_mipmap, repeat_disable;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform float depth : hint_range(0.0, 1.0) = 0.62;

varying vec2 at;

void vertex() {
	at = VERTEX.xy * moon_size + moon;
}

void fragment() {
	// Read from a smaller picture: from this far away an edge is soft.
	vec4 piece = texture(sheet, UV, 1.2);
	vec3 behind = night(at);
	vec3 color = behind * mix(vec3(1.0), vec3(0.42, 0.44, 0.62), depth * 1.4 * (1.0 - 0.45 * piece.r));
	color = mix(color, behind + vec3(0.3, 0.27, 0.2), clamp(piece.b - piece.r, 0.0, 1.0));
	ALBEDO = color * pow(texture(grain, at / 17.0).r, 1.6) * 1.06;
	ALPHA = piece.a * COLOR.a * smoothstep(-0.02, 0.06, at.y - ridge(at.x));
}
