// The light of the 3D view, worked out here and not by the engine.
//
// There is one moon or sun, the light of the sky and at most one fire. The engine's own lighting is
// written for every kind of lamp, and an older phone needs more than a second to prepare it for a
// single paint: with a dozen lit paints the first start took half a minute. `StageLight` sets these.
global uniform vec3 stage_sky;
global uniform vec3 stage_sun;
// Towards the sun, in the world.
global uniform vec3 stage_sun_way;
global uniform vec3 stage_fire;
global uniform vec3 stage_fire_at;

const float FIRE_REACH = 12.0;
const float FIRE_FADE = 1.1;

// How much of a light meets a face. A soft body is still lit a little on its far side.
float met(vec3 normal, vec3 way, float soft) {
	float straight = dot(normal, way);
	return mix(max(straight, 0.0), max((straight + 1.0) * 0.25, 0.0), soft);
}

// The light of the fire on a spot. `normal` and `at` are as the camera sees them.
vec3 fire_on(vec3 normal, vec3 at, mat4 view, float soft) {
	if (stage_fire.r <= 0.0) {
		return vec3(0.0);
	}
	vec3 off = (view * vec4(stage_fire_at, 1.0)).xyz - at;
	float far = length(off);
	if (far >= FIRE_REACH) {
		return vec3(0.0);
	}
	float near = far / FIRE_REACH;
	near *= near;
	near = 1.0 - near * near;
	return stage_fire * near * near * pow(max(far, 0.0001), -FIRE_FADE) * met(normal, off / max(far, 0.0001), soft);
}

// All the light on a spot.
vec3 light_on(vec3 normal, vec3 at, mat4 view, float soft) {
	return stage_sky + stage_sun * met(normal, (view * vec4(stage_sun_way, 0.0)).xyz, soft) + fire_on(normal, at, view, soft);
}

// Light adds up as light, colours are written as the screen shows them: there and back again, with
// the same short curves as the engine. `shine` is what comes from the thing itself.
vec3 as_light(vec3 color) {
	return color * (color * (color * 0.305306011 + 0.682171111) + 0.012522878);
}

vec3 lit(vec3 color, vec3 light, vec3 shine) {
	vec3 seen = as_light(color) * light + as_light(shine);
	return max(1.055 * pow(max(seen, vec3(0.0)), vec3(0.416666667)) - 0.055, vec3(0.0));
}
