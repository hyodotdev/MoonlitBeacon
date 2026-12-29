shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

// Everything one can see through.
// 0 the soft shadow under someone who moves, 1 a living fire, 2 the moonlight that turns inside an
// open gate, 3 a cloud cut from paper as it is painted under temple eaves, 4 the shadow play on the
// far ridge of the title, 5 a rug, a lily pad or a paving slab that lies on the ground.
#include "title_night.gdshaderinc"
#include "light.gdshaderinc"
#include "grade.gdshaderinc"

uniform int kind = 0;
uniform float shown = 1.0;
// A fire: its colour and its size.
uniform vec4 warm : source_color = vec4(1.0, 0.4, 0.12, 1.0);
uniform float size = 1.0;
// A gate.
uniform vec4 color : source_color = vec4(0.5, 0.75, 1.0, 1.0);
uniform float open = 1.0;
// Paper.
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform vec4 dye : source_color = vec4(0.7, 0.68, 0.86, 1.0);
uniform float seed = 0.0;
// The play: on the sheet black is shadow, white is a cut that lets some light through, and blue is
// the flour that flies up.
uniform sampler2D sheet : filter_linear_mipmap, repeat_disable;
uniform float depth : hint_range(0.0, 1.0) = 0.62;
uniform sampler2D atlas : source_color, filter_linear, repeat_disable;

varying vec2 at;
varying vec4 tone;
varying float own;

float smoke(vec2 spot) {
	vec2 cell = floor(spot);
	vec2 in_cell = fract(spot);
	in_cell = in_cell * in_cell * (3.0 - 2.0 * in_cell);
	return mix(mix(dice(cell), dice(cell + vec2(1.0, 0.0)), in_cell.x),
		mix(dice(cell + vec2(0.0, 1.0)), dice(cell + vec2(1.0, 1.0)), in_cell.x), in_cell.y);
}

// Tongues that lick up, part and let go of a scrap of flame now and then, red at the rim and white
// where it is hottest.
vec4 fire(vec2 spot, float time) {
	// The whole fire leans one way and then the other, more the higher it gets.
	spot.x += (sin(time * 2.3) * 0.09 + sin(time * 3.9 + 1.0) * 0.05) * spot.y * spot.y;
	// Slow big tongues, quick small ones, all of it rising.
	float big = smoke(vec2(spot.x * 2.3 + own, spot.y * 1.5 - time * 2.1));
	float small = smoke(vec2(spot.x * 5.2 - own, spot.y * 3.4 - time * 4.3));
	float lick = (big - 0.5) * 1.15 + (small - 0.5) * 0.55;
	// A bed of embers that is round below and narrows upwards.
	float wide = mix(0.62, 0.2, smoothstep(0.1, 1.1, spot.y)) * smoothstep(-0.16, 0.2, spot.y);
	float heat = 1.0 - pow(abs(spot.x) / max(wide, 0.02), 1.7) * 0.8 - spot.y * 0.92
		+ lick * smoothstep(0.02, 0.55, spot.y) * 1.25;
	heat *= smoothstep(0.0, 0.06, spot.y) * smoothstep(1.3, 1.1, spot.y);
	float edge = 0.05;
	vec3 deep = warm.rgb * vec3(0.86, 0.55, 0.6);
	vec3 bright = mix(warm.rgb, vec3(1.0, 0.76, 0.22), 0.72);
	vec3 tongue = mix(deep, warm.rgb, smoothstep(0.1 - edge, 0.1 + edge, heat));
	tongue = mix(tongue, bright, smoothstep(0.3 - edge, 0.3 + edge, heat));
	tongue = mix(tongue, vec3(1.0, 0.95, 0.68), smoothstep(0.58 - edge, 0.58 + edge * 2.0, heat));
	float body = smoothstep(0.0, 0.04, heat);
	// The air round it glows.
	float air = 0.3 * pow(max(1.0 - length((spot - vec2(0.0, 0.4)) / vec2(1.2, 0.85)), 0.0), 1.6);
	return vec4(mix(warm.rgb, tongue, body), max(body, air) * shown);
}

vec4 gate(vec2 spot) {
	float far = length(spot * vec2(1.0, 0.94));
	float turn = atan(spot.y, spot.x);
	float arms = 0.5 + 0.5 * sin(turn * 3.0 + far * 9.0 - TIME * 2.4);
	float fine = 0.5 + 0.5 * sin(turn * 5.0 - far * 14.0 + TIME * 1.7);
	vec3 deep = color.rgb * 0.45;
	vec3 light = mix(deep, color.rgb, arms);
	light = mix(light, vec3(1.0), smoothstep(0.6, 0.0, far) * 0.75 + fine * arms * 0.25);
	return vec4(light, smoothstep(1.0, 0.86, far) * open);
}

float luck(float n) {
	return fract(sin(n * 78.233 + seed * 37.7) * 43758.5);
}

float cloud(vec2 spot) {
	float shape = 9.0;
	for (int i = 0; i < 5; i++) {
		float n = float(i);
		vec2 head = vec2(-1.3 + n * 0.65 + 0.16 * (luck(n) - 0.5), 0.0);
		float wide = (0.3 + 0.3 * luck(n + 5.0)) * (1.0 - 0.17 * abs(n - 2.0));
		shape = min(shape, length((spot - head - vec2(0.0, wide * 0.45)) / vec2(1.25, 1.0)) - wide);
	}
	shape = min(shape, max(abs(spot.x) - 1.95, abs(spot.y - 0.02) - 0.1 * smoothstep(2.0, 1.2, abs(spot.x))));
	return max(shape, -spot.y - 0.08);
}

vec4 cut_cloud(vec2 spot) {
	float shape = cloud(spot);
	float shade = cloud(spot + vec2(-0.03, 0.09));
	float solid = smoothstep(0.012, -0.012, shape);
	float cast = smoothstep(0.03, -0.05, shade) * 0.3;
	vec3 leaf = mix(vec3(1.0, 0.97, 0.94), dye.rgb * mix(0.88, 1.06, smoothstep(-0.1, 0.7, spot.y)),
		smoothstep(-0.015, -0.045, shape));
	// A line of the scissors inside, following the edge.
	leaf *= 1.0 - 0.14 * smoothstep(0.018, 0.0, abs(shape + 0.13));
	vec3 seen = mix(vec3(0.05, 0.04, 0.14), leaf * pow(texture(grain, spot / 2.6 + seed).r, 1.6) * 1.05, solid);
	return vec4(seen, max(solid, cast) * shown);
}

// It is only the night behind it, a little darker, so that it is found rather than shown.
vec4 play(vec4 piece, vec2 spot) {
	vec3 behind = night(spot);
	vec3 seen = behind * mix(vec3(1.0), vec3(0.42, 0.44, 0.62), depth * 1.4 * (1.0 - 0.45 * piece.r));
	seen = mix(seen, behind + vec3(0.3, 0.27, 0.2), clamp(piece.b - piece.r, 0.0, 1.0));
	return vec4(seen * pow(texture(grain, spot / 17.0).r, 1.6) * 1.06,
		piece.a * tone.a * smoothstep(-0.02, 0.06, spot.y - ridge(spot.x)));
}

void vertex() {
	tone = COLOR;
	if (kind == 1) {
		mat4 facing = mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
		MODELVIEW_MATRIX = VIEW_MATRIX * facing;
		// Two fires side by side do not burn alike. Taken from the depth: it hardly moves.
		own = floor(MODEL_MATRIX[3].z * 0.5) * 3.7;
		// Room round the fire for the tongues.
		VERTEX.xy *= size * vec2(1.5, 1.3);
		at = vec2((UV.x * 2.0 - 1.0) * 1.5, (1.0 - UV.y) * 1.3);
	} else if (kind == 3) {
		at = (UV - vec2(0.5, 0.62)) * vec2(4.6, -2.3);
	} else if (kind == 4) {
		at = VERTEX.xy * moon_size + moon;
	} else if (kind == 5) {
		UV = INSTANCE_CUSTOM.xy + UV * INSTANCE_CUSTOM.zw;
	} else {
		at = UV * 2.0 - 1.0;
	}
}

void fragment() {
	vec4 seen;
	if (kind == 0) {
		float round_off = clamp(1.25 - length(at) * 1.25, 0.0, 1.0);
		seen = vec4(0.02, 0.03, 0.09, smoothstep(0.0, 0.62, round_off) * tone.a);
	} else if (kind == 1) {
		seen = fire(at, TIME + own);
	} else if (kind == 2) {
		seen = gate(at);
	} else if (kind == 3) {
		seen = cut_cloud(at);
	} else if (kind == 4) {
		// Read from a smaller picture: from this far away an edge is soft.
		seen = play(texture(sheet, UV, 1.2), at);
	} else {
		seen = texture(atlas, UV);
		seen.rgb = lit(seen.rgb * tone.r,
			light_on((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz, VERTEX, VIEW_MATRIX, 0.0), vec3(0.0));
	}
	// A shadow only darkens what lies under it, and that is graded already.
	ALBEDO = kind == 0 ? seen.rgb : graded(seen.rgb);
	ALPHA = seen.a;
}
