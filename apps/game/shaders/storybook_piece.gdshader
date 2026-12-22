shader_type canvas_item;

// Lights a painted piece the way the ground is lit, and lets the leaves move.
//
// A piece is drawn with its foot on the node's origin, so a vertex above the origin is
// the crown and one below it is the foot, whatever the size of the picture. One material
// serves every still piece and one every growing piece, so the y-sorted room keeps
// drawing in a few batches.

uniform float crown_lift : hint_range(0.0, 0.5) = 0.08;
uniform float foot_shade : hint_range(0.0, 0.6) = 0.2;
// How far the crown leans, as a share of its height. Zero for stone and wood.
uniform float sway : hint_range(0.0, 0.05) = 0.0;
uniform float sway_speed : hint_range(0.0, 4.0) = 0.9;

varying float crown;
// In `fragment` COLOR already holds the picture, so the modulate is carried by hand.
varying vec4 tint;

void vertex() {
	tint = COLOR;
	crown = step(VERTEX.y, -1.0);
	float lag = MODEL_MATRIX[3].x * 0.043 + MODEL_MATRIX[3].y * 0.021;
	float wind = sin(TIME * sway_speed + lag) + 0.4 * sin(TIME * sway_speed * 2.3 + lag * 1.7);
	VERTEX.x += wind * sway * -VERTEX.y * crown;
}

void fragment() {
	vec4 own = texture(TEXTURE, UV);
	float shade = 1.0 + crown_lift * smoothstep(0.45, 1.0, crown)
			- foot_shade * (1.0 - smoothstep(0.0, 0.34, crown));
	COLOR = vec4(own.rgb * shade, own.a) * tint;
}
