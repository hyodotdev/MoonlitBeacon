shader_type spatial;
render_mode unshaded, shadows_disabled;

// The floor of a place in the 3D view. The same three pictures and the same two painted masks as
// `storybook_ground.gdshader`, so a road is where the rules think it is.

#include "light.gdshaderinc"

uniform sampler2D ground_tex : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D road_tex : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D water_tex : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D road_mask : repeat_disable, filter_linear;
uniform sampler2D water_mask : repeat_disable, filter_linear;
uniform sampler2D grain : repeat_enable, filter_linear;

// What the fight paints on the floor (`StageFloor`), already multiplied by its own alpha.
uniform sampler2D marks : repeat_disable, filter_linear;

// White where the sun reaches, black in the shadow of a tree or a house (`StageShade`).
uniform sampler2D shade : repeat_disable, filter_linear, hint_default_white;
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

void fragment() {
	vec2 world = map_origin + UV * map_size;
	vec2 soft = vec2(texture(grain, world / 420.0).r, texture(grain, world.yx / 510.0 + 0.4).r) - 0.5;
	vec2 fine = vec2(texture(grain, world / 96.0).r, texture(grain, world.yx / 120.0 + 0.7).r) - 0.5;
	vec2 areas = vec2(texture(road_mask, UV).r, texture(water_mask, UV).r);
	float road_edge = areas.r + fine.r * 0.62 + soft.g * 0.3;
	float water_edge = areas.g + soft.r * 0.36 + fine.g * 0.2;

	vec3 near = texture(ground_tex, world / ground_span).rgb;
	vec3 wide = texture(ground_tex, world.yx / (ground_span * 1.73) + 0.37).rgb;
	vec3 color = mix(near, wide, smoothstep(-0.12, 0.12, soft.r));
	color *= 1.0 + soft.g * 0.34;

	float shore = smoothstep(0.3, 0.5, water_edge);
	color = mix(color, color * bank, shore * 0.75);
	float wet = smoothstep(0.5, 0.56, water_edge);
	vec2 drift = vec2(0.011, 0.007) * TIME * flow;
	vec3 deep = texture(water_tex, world / water_span + drift).rgb;
	vec3 light = texture(water_tex, world.yx / (water_span * 1.4) - drift * 1.3).rgb;
	vec3 pool = mix(deep, max(deep, light), 0.55);
	pool = mix(pool, pool * vec3(0.62, 0.76, 0.86), smoothstep(0.62, 1.0, water_edge));
	float ring = smoothstep(0.55, 0.6, water_edge) * (1.0 - smoothstep(0.62, 0.7, water_edge));
	pool = mix(pool, foam.rgb, ring * (0.42 + 0.2 * sin(TIME * 1.3 * flow + soft.g * 24.0)));
	color = mix(color, pool, wet);

	// The road lies over the water as a causeway and throws a shadow on it.
	float above = texture(road_mask, UV - vec2(3.0, 7.0) / map_size).r + fine.r * 0.62;
	color *= 1.0 - 0.5 * wet * smoothstep(0.4, 0.6, above);
	float edge = smoothstep(0.2, 0.46, road_edge);
	float way = smoothstep(0.42, 0.58, road_edge);
	color = mix(color, color * verge, edge * (1.0 - way) * 0.75);
	vec3 stones = texture(road_tex, world / road_span).rgb;
	stones *= 1.0 + soft.r * 0.24;
	stones *= 1.0 - 0.42 * wet * (1.0 - smoothstep(0.55, 0.78, road_edge));
	color = mix(color, stones, way);

	vec2 step_to = 0.6 / vec2(textureSize(shade, 0));
	float sunny = 0.25 * (texture(shade, UV + step_to).r + texture(shade, UV - step_to).r
		+ texture(shade, UV + vec2(step_to.x, -step_to.y)).r
		+ texture(shade, UV + vec2(-step_to.x, step_to.y)).r);
	color *= mix(shaded, vec3(1.0), sunny);

	color = mix(color, vec3(dot(color, vec3(0.3, 0.55, 0.15))) * vec3(0.72, 0.8, 1.08), 0.4 * hush);
	color *= 1.0 - 0.42 * hush;

	vec4 mark = texture(marks, SCREEN_UV);
	// The renderer adds colours up as light, so the shares of a mix need the curve of the screen.
	// Without it every warning came out brown.
	ALBEDO = lit(color * floor_tint.rgb * pow(1.0 - mark.a, 0.4545), light_on(NORMAL, VERTEX, VIEW_MATRIX, 0.0),
		mark.rgb / max(mark.a, 0.004) * pow(mark.a, 0.4545));
}
