// The night over the title: dyed paper torn into strips and laid one over the other, the light of a
// moon that has not come up yet behind the far ridge, and stars cut out of what was left.
// `title_sky` draws it, and `moon_rabbits` asks it what a shadow falls on.

// Where the two rabbits have their mortar on the far ridge, and how far they reach.
uniform vec2 moon = vec2(-22.4, -1.6);
uniform float moon_size = 4.4;
// How high the uppermost strip reaches.
uniform float crest = 3.4;
uniform vec4 high : source_color = vec4(0.082, 0.09, 0.216, 1.0);
uniform vec4 upper : source_color = vec4(0.125, 0.149, 0.329, 1.0);
uniform vec4 middle : source_color = vec4(0.2, 0.224, 0.443, 1.0);
uniform vec4 low : source_color = vec4(0.353, 0.318, 0.557, 1.0);
uniform vec4 last : source_color = vec4(0.62, 0.443, 0.596, 1.0);
uniform vec4 paper : source_color = vec4(1.0, 0.9, 0.62, 1.0);

float dice(vec2 cell) {
	return fract(sin(dot(cell, vec2(127.1, 311.7))) * 43758.5);
}

float wander(float x, float seed) {
	return sin(x * 0.11 + seed) * 1.5 + sin(x * 0.29 + seed * 2.3) * 0.55 + sin(x * 0.83 + seed * 4.1) * 0.16
		+ sin(x * 2.9 + seed * 1.7) * 0.07 + sin(x * 6.7 + seed) * 0.035;
}

// One strip lies below `line`: its torn white edge first, and its shadow on what is above it.
vec3 strip(vec3 under, vec3 dye, float line, vec2 at) {
	float off = at.y - line;
	under *= 1.0 - 0.34 * smoothstep(1.3, 0.0, off) * step(0.0, off);
	float torn = 0.13 + 0.1 * sin(at.x * 1.9 + line);
	vec3 pulp = mix(dye, vec3(1.0, 0.97, 0.93), 0.42);
	return mix(under, mix(pulp, dye, smoothstep(-torn, -torn - 0.06, off)), smoothstep(0.05, -0.05, off));
}

// How much a place belongs to the rabbits.
float near_them(float x) {
	return smoothstep(1.9, 1.0, abs(x - moon.x) / moon_size);
}

// The far ridge. Where the rabbits work it is trodden flat.
float ridge(float x) {
	float line = -6.2 + wander(x - 11.0, 4.0) * 0.8;
	return mix(line, moon.y - 0.6 * moon_size + 0.05 * sin(x * 2.3), near_them(x));
}

// Everything behind the far ridge.
vec3 night(vec2 at) {
	vec3 color = high.rgb;
	color = strip(color, upper.rgb, crest + wander(at.x, 1.0), at);
	vec2 cells = at / 3.1;
	vec2 cell = floor(cells);
	float luck = dice(cell);
	if (luck > 0.6 && at.y > 0.0 + wander(at.x + 30.0, 2.4) - 2.6
			&& length(cell * 3.1 + 1.55 - moon) > moon_size * 1.25) {
		vec2 spot = (fract(cells) - 0.5 - 0.5 * (vec2(dice(cell + 3.1), dice(cell + 7.7)) - 0.5)) * 3.1;
		spot = abs(spot);
		float size = 0.1 + 0.34 * pow(dice(cell + 1.3), 3.0);
		float star = pow(spot.x / size, 0.62) + pow(spot.y / size, 0.62);
		float blink = 0.68 + 0.32 * sin(TIME * (0.7 + luck) + luck * 60.0);
		color = mix(color, paper.rgb * vec3(1.0, 0.97, 0.9), smoothstep(1.12, 0.92, star) * blink);
	}
	// The strip in between stoops behind the ridge there, so that no torn edge runs through them.
	color = strip(color, middle.rgb, mix(-2.6 + wander(at.x + 30.0, 2.4), moon.y - 1.1 * moon_size, near_them(at.x)), at);
	// The glow has no edge: the moon itself stays behind the hill.
	vec2 off = (at - moon - vec2(0.1, -0.35) * moon_size) / (moon_size * vec2(1.8, 1.35));
	return color + vec3(0.5, 0.37, 0.33) * (0.96 + 0.04 * sin(TIME * 0.9)) * exp(-1.5 * dot(off, off));
}
