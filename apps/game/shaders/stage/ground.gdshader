shader_type spatial;
render_mode unshaded, shadows_disabled;

// The floor of a place in the 3D view. The same three pictures and the same two painted masks as
// `storybook_ground.gdshader`, so a road is where the rules think it is.
//
// It covers the whole screen, so nothing on a phone costs as much as one more look at a picture in
// here. Where road, water and shadow lie never changes: `ground_plan.gdshader` works that out once
// when a place opens. Reading all of it anew for every pixel, seventeen looks, was two fifths of what
// the graphics chip of an iPhone 13 mini used.

#include "light.gdshaderinc"
#include "grade.gdshaderinc"

// One size each, and only some pixels look at them (`textureLod`).
uniform sampler2D ground_tex : source_color, repeat_enable, filter_linear;
uniform sampler2D road_tex : source_color, repeat_enable, filter_linear;
uniform sampler2D water_tex : source_color, repeat_enable, filter_linear;
uniform sampler2D grain : repeat_enable, filter_linear;

// Red how much of a spot is road, green how much is water, blue how much of the sun reaches it,
// alpha soft patches.
uniform sampler2D plan : repeat_disable, filter_linear, hint_default_white;

// What the fight paints on the floor (`StageFloor`), already multiplied by its own alpha.
uniform sampler2D marks : repeat_disable, filter_linear;

uniform vec3 shaded = vec3(0.44, 0.5, 0.68);

uniform vec2 map_origin = vec2(-100.0);
uniform vec2 map_size = vec2(2100.0, 1380.0);
uniform float ground_span = 190.0;
uniform float road_span = 132.0;
uniform float water_span = 180.0;
uniform float flow = 1.0;
uniform vec4 floor_tint : source_color = vec4(1.0);
uniform vec3 bank = vec3(0.5, 0.38, 0.38);
uniform vec4 foam : source_color = vec4(0.72, 0.95, 0.96, 1.0);
uniform vec3 verge = vec3(0.26, 0.36, 0.33);

// 0 to 1: how many bullets are in the air (`StageShots.pressure`).
uniform float hush = 0.0;

// The floor is flat: sky and sun fall on all of it alike. Only a fire is worked out for every pixel.
varying flat vec3 day;

void vertex() {
	day = stage_sky + stage_sun * max(stage_sun_way.y, 0.0);
}

void fragment() {
	vec2 world = map_origin + UV * map_size;
	vec4 here = texture(plan, UV);
	float road_edge = here.r;
	float water_edge = here.g;
	float patch_of = here.a - 0.5;

	float broad = texture(grain, world / 420.0).r - 0.5;
	float way = smoothstep(0.42, 0.58, road_edge);
	float wet = smoothstep(0.5, 0.56, water_edge);
	vec3 color = vec3(0.0);
	if (way < 1.0) {
		float other = smoothstep(-0.12, 0.12, broad);
		if (other < 1.0) {
			color = textureLod(ground_tex, world / ground_span, 0.0).rgb * (1.0 - other);
		}
		if (other > 0.0) {
			color += textureLod(ground_tex, world.yx / (ground_span * 1.73) + 0.37, 0.0).rgb * other;
		}
		color *= 1.0 + patch_of * 0.34;
		color = mix(color, color * bank, smoothstep(0.3, 0.5, water_edge) * 0.75);
		if (wet > 0.0) {
			vec2 drift = vec2(0.011, 0.007) * TIME * flow;
			vec3 deep = textureLod(water_tex, world / water_span + drift, 0.0).rgb;
			vec3 light = textureLod(water_tex, world.yx / (water_span * 1.4) - drift * 1.3, 0.0).rgb;
			vec3 pool = mix(deep, max(deep, light), 0.55);
			pool = mix(pool, pool * vec3(0.62, 0.76, 0.86), smoothstep(0.62, 1.0, water_edge));
			float ring = smoothstep(0.55, 0.6, water_edge) * (1.0 - smoothstep(0.62, 0.7, water_edge));
			pool = mix(pool, foam.rgb, ring * (0.42 + 0.2 * sin(TIME * 1.3 * flow + patch_of * 24.0)));
			color = mix(color, pool, wet);
			// The road lies over the water as a causeway and throws a shadow on it.
			float above = textureLod(plan, UV - vec2(3.0, 7.0) / map_size, 0.0).r - patch_of * 0.3;
			color *= 1.0 - 0.5 * wet * smoothstep(0.4, 0.6, above);
		}
		color = mix(color, color * verge, smoothstep(0.2, 0.46, road_edge) * (1.0 - way) * 0.75);
	}
	if (way > 0.0) {
		vec3 stones = textureLod(road_tex, world / road_span, 0.0).rgb;
		stones *= 1.0 + broad * 0.24;
		stones *= 1.0 - 0.42 * wet * (1.0 - smoothstep(0.55, 0.78, road_edge));
		color = mix(color, stones, way);
	}
	color *= mix(shaded, vec3(1.0), here.b);

	color = mix(color, vec3(dot(color, vec3(0.3, 0.55, 0.15))) * vec3(0.72, 0.8, 1.08), 0.4 * hush);
	color *= 1.0 - 0.42 * hush;

	vec4 mark = texture(marks, SCREEN_UV);
	vec3 shine = vec3(0.0);
	color *= floor_tint.rgb;
	if (mark.a > 0.0) {
		// The renderer adds colours up as light, so the shares of a mix need the curve of the screen.
		// Without it every warning came out brown.
		color *= pow(1.0 - mark.a, 0.4545);
		shine = mark.rgb / max(mark.a, 0.004) * pow(mark.a, 0.4545);
	}
	ALBEDO = graded(lit(color, day + fire_on(NORMAL, VERTEX, VIEW_MATRIX, 0.0), shine));
}
