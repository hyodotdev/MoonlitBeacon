shader_type spatial;
render_mode diffuse_lambert, specular_disabled, cull_disabled, shadows_disabled;

// A painted piece standing in the scene: its picture on an upright card, lit like the ground.
#include "veil.gdshaderinc"

uniform sampler2D atlas : source_color, filter_linear, repeat_disable;

varying vec4 one;

void vertex() {
	one = COLOR;
	float sway = sin(TIME * 1.4 + MODEL_MATRIX[3].x * 0.9 + MODEL_MATRIX[3].z) * 0.045 * COLOR.g;
	VERTEX.x += sway * (1.0 - UV.y);
	UV = INSTANCE_CUSTOM.xy + UV * INSTANCE_CUSTOM.zw;
}

void fragment() {
	vec4 ink = texture(atlas, UV);
	if (ink.a < 0.5 || veiled(FRAGCOORD.xy, one.a)) {
		discard;
	}
	NORMAL = (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz;
	ALBEDO = ink.rgb * one.r;
	ROUGHNESS = 1.0;
}
