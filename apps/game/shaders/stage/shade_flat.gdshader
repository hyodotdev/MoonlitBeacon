shader_type spatial;
render_mode unshaded, world_vertex_coords, cull_disabled, shadows_disabled;

// A tree or a house pressed flat onto the ground along the sunlight: its shadow. Seen only by
// the camera of `StageShade`.
uniform vec2 along = vec2(0.7, 0.7);
// 0 a solid model, 1 leaf cards, 2 a painted card.
uniform int kind = 0;
uniform sampler2D ink : filter_linear_mipmap, repeat_disable;

varying float leaf;

void vertex() {
	leaf = COLOR.r;
	if (kind == 2) {
		UV = INSTANCE_CUSTOM.xy + UV * INSTANCE_CUSTOM.zw;
	}
	VERTEX.xz += along * max(VERTEX.y, 0.0);
	VERTEX.y *= 0.01;
}

void fragment() {
	if (kind == 2 || (kind == 1 && leaf > 0.9)) {
		if (texture(ink, UV).a < 0.45) {
			discard;
		}
	}
	ALBEDO = vec3(0.0);
}
