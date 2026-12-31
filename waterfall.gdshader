shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, specular_disabled, depth_draw_never, shadows_disabled;

// Falling water. V is the seconds that a drop has been falling, so the streaks stretch as they speed up.
// UV2: which of the sheets it is, and how far down it is (0 to 1).

float grain(vec2 at) {
	vec2 cell = floor(at);
	vec2 f = fract(at);
	f = f * f * (3.0 - 2.0 * f);
	vec4 r = fract(sin(vec4(dot(cell, vec2(12.99, 78.23)), dot(cell + vec2(1, 0), vec2(12.99, 78.23)), dot(cell + vec2(0, 1), vec2(12.99, 78.23)), dot(cell + vec2(1, 1), vec2(12.99, 78.23)))) * 43758.55);
	return mix(mix(r.x, r.y, f.x), mix(r.z, r.w, f.x), f.y);
}

void fragment() {
	float own = UV2.x * 17.0;
	float down = UV2.y;
	float when = UV.y - mod(TIME, 1000.0);
	// Threads that waver, thinner and more broken the longer they fall.
	float across = UV.x * 9.0 + own + (grain(vec2(own, when * 1.5)) - 0.5) * 0.8;
	float threads = grain(vec2(across * 2.2, when * 2.6)) * 0.5 + grain(vec2(across * 5.0, when * 4.5 + own)) * 0.3 + grain(vec2(across * 11.0, when * 8.0)) * 0.2;
	float clumps = grain(vec2(across * 0.5, when * 1.7 + own));
	float side = abs(UV.x * 2.0 - 1.0);
	float ragged = 1.0 - smoothstep(0.55, 1.0, side + (threads - 0.5) * 0.7);
	float body = smoothstep(mix(0.2, 0.42, down), mix(0.6, 0.85, down), threads + clumps * 0.25);
	ALPHA = ragged * mix(body, 1.0, 0.2 * (1.0 - down)) * (1.0 - smoothstep(0.93, 1.0, down)) * 0.92;
	ALBEDO = mix(vec3(0.3, 0.38, 0.4), vec3(0.72, 0.76, 0.78), body * (0.55 + 0.45 * threads));
	// Light that comes through from behind.
	BACKLIGHT = vec3(0.15);
	ROUGHNESS = 1.0;
}
