shader_type canvas_item;

// The floor of a place: ground, a road and water, melted together by one painted mask.
//
// Two masks cover the whole map, one for the road and one for the water. Both fade over a
// few world pixels at the edge. A slow noise pushes the edge about, so a road drawn as a chain of
// discs ends in tufts and not in a ruler line. Water moves: two copies of its picture
// slide over each other, and its shore has a dark bank and a pale line of foam.

uniform sampler2D ground_tex : source_color, repeat_enable, filter_linear;
uniform sampler2D road_tex : source_color, repeat_enable, filter_linear;
uniform sampler2D water_tex : source_color, repeat_enable, filter_linear;
uniform sampler2D road_mask : repeat_disable, filter_linear;
uniform sampler2D water_mask : repeat_disable, filter_linear;
uniform sampler2D grain : repeat_enable, filter_linear;

uniform vec2 map_origin = vec2(-100.0);
uniform vec2 map_size = vec2(2100.0, 1380.0);
// World pixels one repeat of each picture covers.
uniform float ground_span = 190.0;
uniform float road_span = 132.0;
uniform float water_span = 180.0;
uniform float flow = 1.0;
uniform vec4 bank : source_color = vec4(0.16, 0.13, 0.13, 1.0);
uniform vec4 foam : source_color = vec4(0.72, 0.95, 0.96, 1.0);
uniform vec4 verge : source_color = vec4(0.12, 0.16, 0.14, 1.0);

varying vec2 world;
// In `fragment` COLOR already holds the picture, so the modulate is carried by hand.
varying vec4 tint;

void vertex() {
	tint = COLOR;
	world = map_origin + UV * map_size;
}

void fragment() {
	vec2 soft = vec2(texture(grain, world / 420.0).r, texture(grain, world.yx / 510.0 + 0.4).r) - 0.5;
	vec2 fine = vec2(texture(grain, world / 96.0).r, texture(grain, world.yx / 120.0 + 0.7).r) - 0.5;
	vec2 spot = (world - map_origin) / map_size;
	vec2 areas = vec2(texture(road_mask, spot).r, texture(water_mask, spot).r);
	float road_edge = areas.r + fine.r * 0.62 + soft.g * 0.3;
	float water_edge = areas.g + soft.r * 0.36 + fine.g * 0.2;

	// Two scales of the same grass, traded by a slow noise, hide the repeat.
	vec3 near = texture(ground_tex, world / ground_span).rgb;
	vec3 wide = texture(ground_tex, world.yx / (ground_span * 1.73) + 0.37).rgb;
	vec3 color = mix(near, wide, smoothstep(-0.12, 0.12, soft.r));
	color *= 1.0 + soft.g * 0.34;

	float shore = smoothstep(0.3, 0.5, water_edge);
	color = mix(color, color * bank.rgb * 2.2, shore * 0.75);
	float wet = smoothstep(0.5, 0.56, water_edge);
	vec2 drift = vec2(0.011, 0.007) * TIME * flow;
	vec3 deep = texture(water_tex, world / water_span + drift).rgb;
	vec3 light = texture(water_tex, world.yx / (water_span * 1.4) - drift * 1.3).rgb;
	vec3 pool = mix(deep, max(deep, light), 0.55);
	pool = mix(pool, pool * vec3(0.62, 0.76, 0.86), smoothstep(0.62, 1.0, water_edge));
	float ring = smoothstep(0.55, 0.6, water_edge) * (1.0 - smoothstep(0.62, 0.7, water_edge));
	pool = mix(pool, foam.rgb, ring * (0.42 + 0.2 * sin(TIME * 1.3 * flow + soft.g * 24.0)));
	color = mix(color, pool, wet);

	// The road lies over the water as a causeway, with a dark verge where it meets grass.
	// Over water it also throws a shadow, which is what makes it stand proud of it.
	float above = texture(road_mask, spot - vec2(3.0, 7.0) / map_size).r + fine.r * 0.62;
	color *= 1.0 - 0.5 * wet * smoothstep(0.4, 0.6, above);
	float edge = smoothstep(0.2, 0.46, road_edge);
	float way = smoothstep(0.42, 0.58, road_edge);
	color = mix(color, color * verge.rgb * 3.6, edge * (1.0 - way) * 0.55);
	vec3 stones = texture(road_tex, world / road_span).rgb;
	stones *= 1.0 + soft.r * 0.24;
	stones *= 1.0 - 0.42 * wet * (1.0 - smoothstep(0.55, 0.78, road_edge));
	color = mix(color, stones, way);

	COLOR = vec4(color, 1.0) * tint;
}
