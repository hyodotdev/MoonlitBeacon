shader_type spatial;
render_mode diffuse_lambert_wrap, specular_disabled, cull_disabled;

// Trees, bushes and grass. The model says what is leaf, how high it is and which card it
// belongs to (`tools/stage/plants.py`); the place says the colours.
#include "veil.gdshaderinc"

uniform sampler2D leaves : filter_linear_mipmap, repeat_disable;
uniform vec4 low : source_color = vec4(0.12, 0.3, 0.27, 1.0);
uniform vec4 high : source_color = vec4(0.62, 0.74, 0.36, 1.0);
uniform vec4 wood : source_color = vec4(0.42, 0.29, 0.25, 1.0);
uniform vec4 petal : source_color = vec4(1.0, 0.72, 0.8, 1.0);
uniform float snow = 0.0;
uniform float sway = 0.03;

varying vec4 part;
// shade, shown, warmth
varying vec3 one;

void vertex() {
	part = COLOR;
	one = INSTANCE_CUSTOM.rgb;
	vec3 root = MODEL_MATRIX[3].xyz;
	float bend = sin(TIME * 1.2 + root.x * 0.7 + root.z * 0.5) + 0.4 * sin(TIME * 3.1 + root.x + VERTEX.y * 2.0);
	VERTEX.x += bend * sway * max(VERTEX.y, 0.0);
}

void fragment() {
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
	// Read before anything is thrown away: next to a hole the chip picks the smallest picture.
	vec4 leafy = texture(leaves, UV);
	if (veiled(FRAGCOORD.xy, one.y)) {
		discard;
	}
	vec4 ink = vec4(0.62, 0.62, 0.62, 1.0);
	// Cards of leaves are 1, the dark hearts of a crown 0.75 and wood 0. The models carry no alpha.
	if (part.r > 0.9) {
		ink = leafy;
		if (ink.a < 0.45) {
			discard;
		}
	}
	float flower = step(0.4, ink.r - ink.g);
	float heart = step(0.4, ink.g - ink.b) * (1.0 - flower);
	float light = clamp(part.b * 0.72 + (part.g - 0.5) * 0.3 + (ink.r - 0.7) * 0.9 + 0.12, 0.0, 1.0);
	vec3 leaf = mix(low.rgb, high.rgb, light);
	leaf = mix(leaf, leaf * vec3(1.22, 1.02, 0.7), one.z);
	leaf = mix(leaf, petal.rgb, flower);
	leaf = mix(leaf, vec3(1.0, 0.8, 0.32), heart);
	vec3 up = (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz;
	float cover = smoothstep(0.35, 0.75, dot(NORMAL, up) * 0.7 + ink.r * 0.5 - 0.1) * snow;
	leaf = mix(leaf, vec3(0.86, 0.93, 1.0) * mix(0.72, 1.0, ink.r), cover);
	vec3 bark = wood.rgb * mix(0.62, 1.15, part.b);
	ALBEDO = mix(bark, leaf, step(0.5, part.r)) * one.x;
	ROUGHNESS = 1.0;
}
