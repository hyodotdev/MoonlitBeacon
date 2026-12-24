shader_type spatial;
render_mode diffuse_lambert, specular_disabled, cull_disabled, blend_mix, depth_draw_never, shadows_disabled;

// A rug, a lily pad, a paving slab: a painted piece lying on the ground.
uniform sampler2D atlas : source_color, filter_linear, repeat_disable;

varying float shade;

void vertex() {
	shade = COLOR.r;
	UV = INSTANCE_CUSTOM.xy + UV * INSTANCE_CUSTOM.zw;
}

void fragment() {
	vec4 ink = texture(atlas, UV);
	ALBEDO = ink.rgb * shade;
	ALPHA = ink.a;
	ROUGHNESS = 1.0;
}
