shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

// What stands about in a place and has a front and a back.
// 0 trees, bushes and grass: the model says what is leaf, how high it is and which card it belongs
//   to (`tools/stage/plants.py`); the place says the colours.
// 1 a painted piece on an upright card, lit like the ground.
// 2 to 4 the shadow of something solid, of leaves, of a card: pressed flat onto the ground along the
//   sunlight. Seen only by the camera of `StageShade`.
#include "veil.gdshaderinc"
#include "light.gdshaderinc"
#include "grade.gdshaderinc"

uniform int kind = 0;
uniform sampler2D leaves : filter_linear_mipmap, repeat_disable;
uniform sampler2D atlas : source_color, filter_linear, repeat_disable;
uniform vec4 low : source_color = vec4(0.12, 0.3, 0.27, 1.0);
uniform vec4 high : source_color = vec4(0.62, 0.74, 0.36, 1.0);
uniform vec4 wood : source_color = vec4(0.42, 0.29, 0.25, 1.0);
uniform vec4 petal : source_color = vec4(1.0, 0.72, 0.8, 1.0);
uniform float snow = 0.0;
uniform float sway = 0.03;
// A dye over a card.
uniform vec4 tone : source_color = vec4(1.0);
uniform vec2 along = vec2(0.7, 0.7);

varying vec4 part;
// shade, shown, warmth
varying vec3 one;

void vertex() {
	part = COLOR;
	one = INSTANCE_CUSTOM.rgb;
	if (kind == 1 || kind == 4) {
		UV = INSTANCE_CUSTOM.xy + UV * INSTANCE_CUSTOM.zw;
	}
	vec3 root = MODEL_MATRIX[3].xyz;
	if (kind == 0) {
		float bend = sin(TIME * 1.2 + root.x * 0.7 + root.z * 0.5) + 0.4 * sin(TIME * 3.1 + root.x + VERTEX.y * 2.0);
		VERTEX.x += bend * sway * max(VERTEX.y, 0.0);
	} else if (kind == 1) {
		// The upper edge of a card gives way to the wind.
		VERTEX.x += sin(TIME * 1.4 + root.x * 0.9 + root.z) * 0.045 * COLOR.g * step(0.0, VERTEX.y);
	} else {
		vec4 at = MODEL_MATRIX * vec4(VERTEX, 1.0);
		at.xz += along * max(at.y, 0.0);
		at.y *= 0.01;
		// Not through POSITION: once that is written anywhere, every kind has to go through it.
		VERTEX = (inverse(MODEL_MATRIX) * at).xyz;
	}
}

vec3 grown(vec4 leafy, vec3 normal, vec3 up) {
	vec4 ink = part.r > 0.9 ? leafy : vec4(0.62, 0.62, 0.62, 1.0);
	float flower = step(0.4, ink.r - ink.g);
	float heart = step(0.4, ink.g - ink.b) * (1.0 - flower);
	float light = clamp(part.b * 0.72 + (part.g - 0.5) * 0.3 + (ink.r - 0.7) * 0.9 + 0.12, 0.0, 1.0);
	vec3 leaf = mix(low.rgb, high.rgb, light);
	leaf = mix(leaf, leaf * vec3(1.22, 1.02, 0.7), one.z);
	leaf = mix(leaf, petal.rgb, flower);
	leaf = mix(leaf, vec3(1.0, 0.8, 0.32), heart);
	float cover = smoothstep(0.35, 0.75, dot(normal, up) * 0.7 + ink.r * 0.5 - 0.1) * snow;
	leaf = mix(leaf, vec3(0.86, 0.93, 1.0) * mix(0.72, 1.0, ink.r), cover);
	vec3 bark = wood.rgb * mix(0.62, 1.15, part.b);
	return mix(bark, leaf, step(0.5, part.r)) * one.x;
}

void fragment() {
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
	// Read before anything is thrown away: next to a hole the chip picks the smallest picture.
	vec4 leafy = texture(leaves, UV);
	vec4 card = texture(atlas, UV);
	vec3 up = (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz;
	if (kind == 0) {
		// Cards of leaves are 1, the dark hearts of a crown 0.75 and wood 0. The models carry no alpha.
		if (veiled(FRAGCOORD.xy, one.y) || (part.r > 0.9 && leafy.a < 0.45)) {
			discard;
		}
		ALBEDO = graded(lit(grown(leafy, NORMAL, up), light_on(NORMAL, VERTEX, VIEW_MATRIX, 1.0), vec3(0.0)));
	} else if (kind == 1) {
		if (card.a < 0.5 || veiled(FRAGCOORD.xy, part.a)) {
			discard;
		}
		ALBEDO = graded(lit(card.rgb * tone.rgb * part.r, light_on(up, VERTEX, VIEW_MATRIX, 0.0), vec3(0.0)));
	} else {
		if ((kind == 3 && part.r > 0.9 && leafy.a < 0.45) || (kind == 4 && card.a < 0.45)) {
			discard;
		}
		ALBEDO = vec3(0.0);
	}
}
