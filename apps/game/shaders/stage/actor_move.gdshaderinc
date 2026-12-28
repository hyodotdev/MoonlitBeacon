// Life for models without bones: wings that beat, a wolf cub that lopes.
uniform float flap = 0.0;
uniform float flap_from = 0.16;
uniform float flap_rate = 14.0;
uniform float gait = 0.0;

// Four legs under the body: the front pair reaches while the hind pair pushes, left and right a
// little apart. The higher up the leg, the less it swings.
vec3 stepping(vec3 at, float beat) {
	float leg = smoothstep(0.27, 0.12, at.y) * smoothstep(0.02, 0.07, abs(at.x)) * smoothstep(0.02, 0.1, abs(at.z));
	float front = step(0.0, at.z);
	float swing = sin(beat + front * 2.5 + step(0.0, at.x) * 0.7);
	float angle = swing * 0.95 * leg * gait;
	vec2 hip = vec2(0.27, mix(-0.24, 0.2, front));
	vec2 off = at.yz - hip;
	off = vec2(off.x * cos(angle) - off.y * sin(angle), off.y * cos(angle) + off.x * sin(angle));
	at.yz = hip + off;
	// The paw is lifted on its way forward.
	at.y += max(cos(beat + front * 2.5 + step(0.0, at.x) * 0.7), 0.0) * 0.07 * leg * gait;
	return at;
}

vec3 moved(vec3 at, float time, float offset) {
	float wing = max(abs(at.x) - flap_from, 0.0) * sign(at.x);
	float beat = sin(time * flap_rate + offset) * flap;
	at.y += abs(wing) * beat;
	at.x -= wing * abs(beat) * 0.28;
	if (gait > 0.0) {
		at = stepping(at, time * 13.0 + offset);
	}
	at.y += at.z * sin(time * 13.0 + offset) * 0.3 * gait;
	at.x += sin(time * 6.5 + offset + at.z * 4.0) * 0.05 * gait;
	return at;
}
