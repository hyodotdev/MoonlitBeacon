shader_type canvas_item;

// The burning hearth. The picture has a teal moon flame; this shader lets the flame lick
// from side to side and gives everything that glows the colour of the chosen lantern.
//
// The sheet holds four states side by side, so the place inside one state is
// `fract(UV.x * 4)` across and `UV.y` down.

uniform vec4 lantern : source_color = vec4(1.0, 0.72, 0.32, 1.0);
uniform float recolor : hint_range(0.0, 1.0) = 1.0;
// Everything above this line of the picture is flame.
uniform float bowl : hint_range(0.0, 1.0) = 0.47;

varying vec4 tint;

void vertex() {
	tint = COLOR;
}

void fragment() {
	float up = clamp((bowl - UV.y) / bowl, 0.0, 1.0);
	float lick = sin(TIME * 5.1 - UV.y * 19.0) + 0.5 * sin(TIME * 8.7 - UV.y * 31.0);
	vec2 uv = UV + vec2(lick * 0.0042 * up, sin(TIME * 6.3) * 0.012 * up);
	vec4 own = texture(TEXTURE, uv);

	// How much of this pixel is moonlight: teal, or nearly white and still a little teal.
	float cool = min(own.g, own.b) - own.r;
	float shine = smoothstep(0.10, 0.34, cool) * smoothstep(0.3, 0.6, own.g);
	float light = max(own.g, own.b);
	vec3 flame = mix(lantern.rgb * light, vec3(light), smoothstep(0.45, 0.95, own.r));
	COLOR = vec4(mix(own.rgb, flame * 1.08, shine * recolor), own.a) * tint;
}
