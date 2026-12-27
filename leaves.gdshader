shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;

// Leaves, grass and ferns: lit alike from both sides, moved by the wind, and dissolved when they cover the camera.
uniform sampler2D albedo : source_color, repeat_disable;
uniform vec3 tint : source_color = vec3(1.0);
uniform float brightness = 1.0;
uniform float glow = 0.0;
// How far the wind moves them, in metres; for grass it grows with the height.
uniform float sway = 0.05;
uniform bool rooted = false;
// The colour of the ground, which grass takes at its foot and from afar.
uniform vec3 ground : source_color = vec3(0.0);
uniform float fade_start = 1000.0;
uniform float fade_end = 1001.0;

varying float shade;
varying float earthy;

void vertex() {
	vec3 place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 origin = MODEL_MATRIX[3].xyz;
	float gust = 0.55 + 0.45 * sin(TIME * 0.7 + origin.x * 0.05 + origin.z * 0.03);
	float wave = sin(TIME * 2.1 + place.x * 0.6 + place.z * 0.45) + 0.4 * sin(TIME * 5.3 + place.x * 2.1 + place.y * 3.0);
	float hold = rooted ? max(VERTEX.y, 0.0) : 1.0;
	VERTEX += inverse(mat3(MODEL_MATRIX)) * (vec3(0.8, 0.12, 0.5) * wave * gust * sway * hold);
	// Patches of lighter and darker growth.
	shade = 0.86 + 0.14 * sin(origin.x * 0.37 + sin(origin.z * 0.21) * 2.0) * cos(origin.z * 0.29);
	if (rooted) {
		float far = distance(origin, CAMERA_POSITION_WORLD);
		shade *= mix(0.7, 1.12, clamp(1.0 - UV.y, 0.0, 1.0));
		earthy = max(0.75 * smoothstep(0.55, 1.0, UV.y), 0.65 * smoothstep(6.0, fade_end, far));
		VERTEX *= 1.0 - smoothstep(fade_start, fade_end, far);
		// Lit like the ground it grows on.
		NORMAL = vec3(0.0, 1.0, 0.0);
	}
}

void fragment() {
	vec4 texel = texture(albedo, UV);
	NORMAL = FRONT_FACING || rooted ? NORMAL : -NORMAL;
	ALBEDO = texel.rgb * tint * brightness * shade;
	if (rooted) {
		ALBEDO = mix(ALBEDO, ground * shade, earthy);
	}
	EMISSION = texel.rgb * tint * glow;
	BACKLIGHT = texel.rgb * tint * 0.55;
	ROUGHNESS = 0.85;
	// Small mipmaps lose coverage; this keeps the crowns full from afar.
	float alpha = texel.a * (1.0 + textureQueryLod(albedo, UV).x * (rooted ? 0.12 : 0.25));
	float near = length(VERTEX);
	float dither = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
	if (!rooted && near < 3.0 && dither > smoothstep(0.8, 3.0, near)) {
		discard;
	}
	ALPHA = alpha;
	// No alpha antialiasing: it would draw them after the withering filter, which would then miss them.
	ALPHA_SCISSOR_THRESHOLD = 0.4;
}
