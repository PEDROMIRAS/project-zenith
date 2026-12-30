shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, specular_disabled;

// A dry leaf that tumbles as it falls.
void vertex() {
	float own = fract(sin(float(INSTANCE_ID) * 12.9898) * 43758.5453);
	float turn = TIME * mix(1.2, 3.2, own) + own * 40.0;
	vec3 axis = normalize(vec3(own - 0.5, 0.6, fract(own * 17.0) - 0.5));
	float c = cos(turn);
	float s = sin(turn);
	VERTEX = VERTEX * c + cross(axis, VERTEX) * s + axis * dot(axis, VERTEX) * (1.0 - c);
	NORMAL = NORMAL * c + cross(axis, NORMAL) * s + axis * dot(axis, NORMAL) * (1.0 - c);
}

void fragment() {
	vec2 at = UV * 2.0 - 1.0;
	// Pointed at both ends, wider towards the stalk.
	float edge = 0.62 * (1.0 - at.y * at.y) * (1.0 + 0.35 * at.y);
	if (abs(at.x) > edge || length(VERTEX) < 1.0) {
		discard;
	}
	ALBEDO = COLOR.rgb * mix(0.55, 1.0, smoothstep(0.0, 0.12, abs(at.x)));
	BACKLIGHT = COLOR.rgb * 0.5;
	ROUGHNESS = 0.9;
}
