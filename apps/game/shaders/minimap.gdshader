shader_type canvas_item;

// The place seen from above, no larger than a stamp: its ground, its roads and its water.
uniform sampler2D ground_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D road_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D water_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D road_mask : filter_linear;
uniform sampler2D water_mask : filter_linear;
// How much of the masks lies outside the map, as a share of their size.
uniform vec2 margin = vec2(0.05);
uniform vec2 size = vec2(104.0, 65.0);
uniform float corner = 1.5;

void fragment() {
	vec2 at = mix(margin, vec2(1.0) - margin, UV);
	// A few spots stand for the whole texture, so the map stays calm.
	vec3 ground = vec3(0.0);
	vec3 road = vec3(0.0);
	vec3 water = vec3(0.0);
	for (int i = 0; i < 4; i++) {
		vec2 spot = vec2(0.13, 0.31) + vec2(0.27, 0.19) * float(i);
		ground += textureLod(ground_tex, spot, 6.0).rgb * 0.25;
		road += textureLod(road_tex, spot, 6.0).rgb * 0.25;
		water += textureLod(water_tex, spot, 6.0).rgb * 0.25;
	}
	vec3 colour = ground * 0.55;
	colour = mix(colour, mix(road, vec3(0.9, 0.82, 0.7), 0.35), smoothstep(0.35, 0.6, texture(road_mask, at).r));
	colour = mix(colour, mix(water, vec3(0.2, 0.55, 0.95), 0.4), smoothstep(0.35, 0.6, texture(water_mask, at).r));
	// Watercolour on paper: paler than the place itself, and the paper comes through.
	colour = mix(vec3(0.965, 0.918, 0.808), colour * 1.35, 0.58);
	vec2 from_edge = abs(UV - 0.5) * size - size * 0.5 + corner;
	float away = length(max(from_edge, 0.0)) - corner;
	COLOR = vec4(colour, 1.0 - smoothstep(-1.0, 0.0, away));
}
