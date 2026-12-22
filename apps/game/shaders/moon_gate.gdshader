shader_type canvas_item;

// The open moon gate: the light inside the ring turns slowly.
//
// The sheet holds the closed and the open gate side by side; only the open one uses this.
// The ring is seen from an angle, so the disc is straightened first (a shear and two
// radii), turned, and bent back.

uniform vec2 heart = vec2(0.395, 0.545);
uniform vec2 radii = vec2(0.262, 0.30);
uniform float lean = 0.30;
uniform float turn_speed = 0.7;

varying vec4 tint;

void vertex() {
	tint = COLOR;
}

void fragment() {
	vec2 at = vec2(fract(UV.x * 2.0), UV.y) - heart;
	vec2 flat_at = vec2(at.x, at.y - at.x * lean) / radii;
	float far = length(flat_at);
	vec4 still = texture(TEXTURE, UV);
	float angle = -TIME * turn_speed * (1.4 - far);
	vec2 turned = mat2(vec2(cos(angle), sin(angle)), vec2(-sin(angle), cos(angle))) * flat_at * radii;
	turned.y += turned.x * lean;
	vec4 moving = texture(TEXTURE, vec2((turned.x + heart.x + 1.0) * 0.5, turned.y + heart.y));
	COLOR = mix(moving, still, smoothstep(0.62, 0.86, far)) * tint;
}
