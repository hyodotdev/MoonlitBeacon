shader_type canvas_item;

// The frame of the night, in one layer over the world: the edges go dark, and the far (upper) part of
// the picture fades into the colour of the night. The HUD is drawn after it.

uniform vec3 haze_tone : source_color = vec3(0.09, 0.15, 0.38);
uniform float haze_amount : hint_range(0.0, 0.6) = 0.1;
uniform float haze_falloff : hint_range(0.5, 4.0) = 1.7;

void fragment() {
	vec4 edge = texture(TEXTURE, UV);
	float haze = haze_amount * pow(1.0 - SCREEN_UV.y, haze_falloff);
	float all = 1.0 - (1.0 - haze) * (1.0 - edge.a);
	COLOR = vec4((edge.rgb * edge.a + haze_tone * haze * (1.0 - edge.a)) / max(all, 0.001), all);
}
