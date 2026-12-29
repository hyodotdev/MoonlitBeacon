// The colour grade of the night: what turns a flat teal night into a lit one. The places are painted
// by moonlight already, so this only ties them together: a cool cast in the shadows, warm light kept
// warm. The far edge of the picture sinks into the dark in `night_vignette.gdshader`.
//
// Every paint of the world does it to its own colour. Done afterwards over the finished picture, a
// phone had to copy the whole screen and paint all of it a second time, sixty times a second.
//
// 1 in a night, 0 on the title (`StageLight.grade`).
global uniform float stage_grade;

vec3 graded(vec3 color) {
	float luma = dot(color, vec3(0.299, 0.587, 0.114));
	vec3 seen = mix(vec3(luma), color, 1.08);
	seen = (seen - 0.3) * 1.05 + 0.3;
	seen += vec3(0.10, 0.17, 0.5) * 0.06 * (1.0 - smoothstep(0.0, 0.34, luma));
	seen += vec3(1.0, 0.8, 0.52) * 0.05 * smoothstep(0.26, 0.85, luma);
	return mix(color, clamp(seen, 0.0, 1.0), stage_grade);
}
