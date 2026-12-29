shader_type canvas_item;
// A picture painted on glass already has its colours weighed by how much they cover.
render_mode blend_premul_alpha, unshaded;

varying vec4 tint;

void vertex() {
	tint = COLOR;
}

void fragment() {
	vec4 seen = texture(TEXTURE, UV);
	COLOR = vec4(seen.rgb * tint.rgb * tint.a, seen.a * tint.a);
}
