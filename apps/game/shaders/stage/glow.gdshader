shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;

// Everything that only adds light.
// 0 soft light round a shot, 1 lamplight on the ground, 2 the streak behind a shot that can hurt:
// where it comes from, and by that where it goes, 3 the halo of a shot that can hurt, 4 the light
// that stands over a beacon nobody has lit yet, to be seen from far away.
uniform int kind = 0;
uniform vec4 warm : source_color = vec4(1.0, 0.78, 0.38, 1.0);
uniform float shown = 1.0;
// Just behind the front glass of the camera (`StageView.DEPTH_NEAR`).
uniform float front = 12.5;

varying vec4 tone;

void vertex() {
	tone = COLOR;
	if (kind == 4) {
		mat4 facing = mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
		MODELVIEW_MATRIX = VIEW_MATRIX * facing;
	} else if (kind == 3) {
		// Nothing hides it: a bullet behind a tree must still be seen. The camera looks along
		// parallel lines, so coming nearer changes nothing else.
		MODELVIEW_MATRIX[0].z = 0.0;
		MODELVIEW_MATRIX[1].z = 0.0;
		MODELVIEW_MATRIX[2].z = 0.0;
		MODELVIEW_MATRIX[3].z = -front;
	}
}

void fragment() {
	float far = length(UV * 2.0 - 1.0);
	float soft = clamp(1.0 - far, 0.0, 1.0);
	vec3 color = tone.rgb;
	float much = soft * soft * tone.a;
	if (kind == 1) {
		much *= 0.94 + 0.06 * sin(TIME * 2.3 + tone.r * 40.0);
	} else if (kind == 2) {
		float across = abs(UV.y * 2.0 - 1.0) / max(UV.x, 0.02);
		soft = clamp(1.0 - across, 0.0, 1.0);
		color = mix(tone.rgb, vec3(1.0), 0.35 * UV.x * soft);
		much = soft * UV.x * UV.x * tone.a;
	} else if (kind == 3) {
		// The shot in the middle keeps its own colours.
		much = soft * (0.12 + 0.88 * smoothstep(0.2, 0.55, far)) * tone.a;
	} else if (kind == 4) {
		float up = 1.0 - UV.y;
		float across = abs(UV.x * 2.0 - 1.0);
		float wide = mix(0.95, 0.55, up);
		float body = pow(clamp(1.0 - across / wide, 0.0, 1.0), 1.4);
		float core = pow(clamp(1.0 - across / (wide * 0.35), 0.0, 1.0), 2.0);
		float fade = smoothstep(0.0, 0.08, up) * pow(1.0 - up, 1.3);
		float drift = 0.85 + 0.15 * sin(up * 16.0 - TIME * 2.6);
		color = mix(warm.rgb, vec3(1.0, 0.95, 0.8), core * 0.6);
		much = (body * 0.6 + core * 0.45) * fade * drift * shown;
	}
	ALBEDO = color;
	ALPHA = much;
}
