shader_type spatial;
render_mode unshaded, shadows_disabled;

// The ground of the small round world: six places on one ring, dyed one after the other, and a
// road that never ends. `UV.x` runs once round, `UV.y` is how far across the road.

#include "light.gdshaderinc"

uniform sampler2D grass : source_color, repeat_enable, filter_linear_mipmap, hint_default_white;
uniform sampler2D earth : source_color, repeat_enable, filter_linear_mipmap, hint_default_white;
uniform sampler2D snow : source_color, repeat_enable, filter_linear_mipmap, hint_default_white;
uniform sampler2D road_tex : source_color, repeat_enable, filter_linear_mipmap, hint_default_white;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
// Units of ground once round the world.
uniform float around = 120.0;

// How much grass, earth and snow a place has, and its dye.
const vec3 MADE[6] = vec3[6](vec3(1.0, 0.0, 0.0), vec3(1.0, 0.0, 0.0), vec3(0.0, 1.0, 0.0),
	vec3(0.0, 0.0, 1.0), vec3(1.0, 0.0, 0.0), vec3(0.35, 0.65, 0.0));
const vec3 DYE[6] = vec3[6](vec3(1.15, 1.2, 1.1), vec3(2.1, 1.65, 0.75), vec3(1.15, 1.0, 0.95),
	vec3(1.05, 1.08, 1.15), vec3(0.72, 1.12, 1.35), vec3(1.15, 1.1, 1.5));

void fragment() {
	vec2 at = vec2(UV.x * around, UV.y);
	float torn = (texture(grain, vec2(UV.x * 9.0, UV.y / 13.0)).r - 0.94) * 9.0;
	// One place ends in a torn edge where the next begins.
	float ring = UV.x * 6.0 + torn * 0.03 + 0.06 * sin(UV.y * 0.7);
	int here = int(mod(floor(ring), 6.0));
	int next = int(mod(floor(ring) + 1.0, 6.0));
	float over = smoothstep(0.975, 0.985, fract(ring));
	float rim = smoothstep(0.955, 0.972, fract(ring)) * (1.0 - smoothstep(0.978, 0.986, fract(ring)));
	vec2 tile = vec2(UV.x * 17.0, UV.y / 7.0);
	vec3 made = mix(MADE[here], MADE[next], over);
	vec3 color = texture(grass, tile).rgb * made.x + texture(earth, tile).rgb * made.y
		+ texture(snow, tile).rgb * made.z;
	color *= mix(DYE[here], DYE[next], over);
	color = mix(color, vec3(0.9, 0.86, 0.82), rim * 0.55);
	float way = 2.75 - abs(at.y - 1.9 - 0.35 * sin(UV.x * 6.2832 * 5.0)) + torn * 0.5;
	color *= 1.0 - 0.4 * smoothstep(-0.45, 0.05, way) * (1.0 - smoothstep(0.05, 0.2, way));
	vec3 paved = texture(road_tex, vec2(UV.x * 24.0, UV.y / 5.0)).rgb * mix(vec3(1.0), DYE[here], 0.25);
	color = mix(color, paved, smoothstep(0.02, 0.16, way));
	// Down the front of the world it gets dark, and the writing stands out there.
	color *= mix(1.0, 0.42, smoothstep(5.0, 11.0, at.y));
	ALBEDO = lit(color * pow(texture(grain, vec2(UV.x * 10.0, UV.y / 12.0)).r, 1.3),
		light_on(NORMAL, VERTEX, VIEW_MATRIX, 0.0), vec3(0.0));
}
