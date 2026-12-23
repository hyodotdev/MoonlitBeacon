// Life for models without bones: wings that beat, a wolf cub that lopes.
uniform float flap = 0.0;
uniform float flap_from = 0.16;
uniform float flap_rate = 14.0;
uniform float gait = 0.0;

vec3 moved(vec3 at, float time, float offset) {
	float wing = max(abs(at.x) - flap_from, 0.0) * sign(at.x);
	float beat = sin(time * flap_rate + offset) * flap;
	at.y += abs(wing) * beat;
	at.x -= wing * abs(beat) * 0.28;
	at.y += at.z * sin(time * 13.0 + offset) * 0.3 * gait;
	at.x += sin(time * 6.5 + offset + at.z * 4.0) * 0.05 * gait;
	return at;
}
