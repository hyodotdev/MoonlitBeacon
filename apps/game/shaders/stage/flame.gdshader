shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

// A living flame on a card that always faces the camera.
uniform vec4 warm : source_color = vec4(1.0, 0.4, 0.12, 1.0);
uniform float size = 1.0;
uniform float shown = 1.0;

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
	VERTEX.xy *= size;
}

void fragment() {
	vec2 at = vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y);
	at.x += (smoke(vec2(at.x * 2.0, at.y * 3.0 - TIME * 2.6)) - 0.5) * 0.75 * at.y;
	float wide = 0.62 * pow(max(1.0 - at.y, 0.0), 0.7) * smoothstep(-0.02, 0.22, at.y) + 0.02;
	float far = abs(at.x) / wide;
	float body = smoothstep(1.0, 0.7, far) * smoothstep(1.0, 0.8, at.y);
	float core = smoothstep(0.62, 0.2, far + at.y * 0.75);
	vec3 bright = mix(warm.rgb, vec3(1.0, 0.8, 0.35), 0.65);
	vec3 color = mix(warm.rgb, bright, smoothstep(0.9, 0.3, far + at.y * 0.35));
	ALBEDO = mix(color, vec3(1.0, 0.97, 0.8), core);
	ALPHA = body * shown;
}
