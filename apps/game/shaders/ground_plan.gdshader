shader_type canvas_item;
render_mode unshaded, blend_disabled;

// Where road, water and shadow lie in a place, worked out once for `stage/ground.gdshader`.
// Red road and green water: the painted masks with an edge frayed by noise. Blue: how much of the sun
// gets past trees and houses. Alpha: the soft patches that keep one ground from looking printed.

uniform sampler2D road_mask : repeat_disable, filter_linear;
uniform sampler2D water_mask : repeat_disable, filter_linear;
uniform sampler2D grain : repeat_enable, filter_linear;
// White where the sun reaches, black in the shadow of a tree or a house (`StageShade`).
uniform sampler2D shade : repeat_disable, filter_linear, hint_default_white;
uniform vec2 map_origin = vec2(-100.0);
uniform vec2 map_size = vec2(2100.0, 1380.0);

void fragment() {
	vec2 world = map_origin + UV * map_size;
	vec2 soft = vec2(texture(grain, world / 420.0).r, texture(grain, world.yx / 510.0 + 0.4).r) - 0.5;
	vec2 fine = vec2(texture(grain, world / 96.0).r, texture(grain, world.yx / 120.0 + 0.7).r) - 0.5;
	float road = texture(road_mask, UV).r + fine.r * 0.62 + soft.g * 0.3;
	float water = texture(water_mask, UV).r + soft.r * 0.36 + fine.g * 0.2;
	vec2 step_to = 0.6 / vec2(textureSize(shade, 0));
	float sunny = 0.25 * (texture(shade, UV + step_to).r + texture(shade, UV - step_to).r
		+ texture(shade, UV + vec2(step_to.x, -step_to.y)).r
		+ texture(shade, UV + vec2(-step_to.x, step_to.y)).r);
	// Nothing below 0.2 or above 1 is ever asked for, so the ends may be cut off.
	COLOR = vec4(clamp(road, 0.0, 1.0), clamp(water, 0.0, 1.0), sunny, soft.g + 0.5);
}
