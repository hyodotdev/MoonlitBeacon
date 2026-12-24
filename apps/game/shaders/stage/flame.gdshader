shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

// A living fire on a card that always faces the camera: tongues that lick up, part and let go of
// a scrap of flame now and then, red at the rim and white where it is hottest.
uniform vec4 warm : source_color = vec4(1.0, 0.4, 0.12, 1.0);
uniform float size = 1.0;
uniform float shown = 1.0;

varying float own;

float dice(vec2 at) {
	return fract(sin(dot(at, vec2(127.1, 311.7))) * 43758.5);
}

float smoke(vec2 at) {
	vec2 cell = floor(at);
	vec2 in_cell = fract(at);
	in_cell = in_cell * in_cell * (3.0 - 2.0 * in_cell);
	return mix(mix(dice(cell), dice(cell + vec2(1.0, 0.0)), in_cell.x),
		mix(dice(cell + vec2(0.0, 1.0)), dice(cell + vec2(1.0, 1.0)), in_cell.x), in_cell.y);
}

void vertex() {
	mat4 facing = mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = VIEW_MATRIX * facing;
	// Two fires side by side do not burn alike. Taken from the depth: it hardly moves.
	own = floor(MODEL_MATRIX[3].z * 0.5) * 3.7;
	// Room round the fire for the tongues.
	VERTEX.xy *= size * vec2(1.5, 1.3);
}

void fragment() {
	vec2 at = vec2((UV.x * 2.0 - 1.0) * 1.5, (1.0 - UV.y) * 1.3);
	float time = TIME + own;
	// The whole fire leans one way and then the other, more the higher it gets.
	at.x += (sin(time * 2.3) * 0.09 + sin(time * 3.9 + 1.0) * 0.05) * at.y * at.y;
	// Slow big tongues, quick small ones, all of it rising.
	float big = smoke(vec2(at.x * 2.3 + own, at.y * 1.5 - time * 2.1));
	float small = smoke(vec2(at.x * 5.2 - own, at.y * 3.4 - time * 4.3));
	float lick = (big - 0.5) * 1.15 + (small - 0.5) * 0.55;
	// A bed of embers that is round below and narrows upwards.
	float wide = mix(0.62, 0.2, smoothstep(0.1, 1.1, at.y)) * smoothstep(-0.16, 0.2, at.y);
	float heat = 1.0 - pow(abs(at.x) / max(wide, 0.02), 1.7) * 0.8 - at.y * 0.92
		+ lick * smoothstep(0.02, 0.55, at.y) * 1.25;
	heat *= smoothstep(0.0, 0.06, at.y) * smoothstep(1.3, 1.1, at.y);
	float soft = 0.05;
	vec3 deep = warm.rgb * vec3(0.86, 0.55, 0.6);
	vec3 bright = mix(warm.rgb, vec3(1.0, 0.76, 0.22), 0.72);
	vec3 color = mix(deep, warm.rgb, smoothstep(0.1 - soft, 0.1 + soft, heat));
	color = mix(color, bright, smoothstep(0.3 - soft, 0.3 + soft, heat));
	color = mix(color, vec3(1.0, 0.95, 0.68), smoothstep(0.58 - soft, 0.58 + soft * 2.0, heat));
	float body = smoothstep(0.0, 0.04, heat);
	// The air round it glows.
	float air = 0.3 * pow(max(1.0 - length((at - vec2(0.0, 0.4)) / vec2(1.2, 0.85)), 0.0), 1.6);
	ALBEDO = mix(warm.rgb, color, body);
	ALPHA = max(body, air) * shown;
}
