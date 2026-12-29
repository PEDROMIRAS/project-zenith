// How large a plant is drawn: each one shrinks away at a distance of its own, so that they thin out little by little instead of
// appearing all at once. At "end" none is left.
float grown(vec3 origin, vec3 eye, float start, float end) {
	float part = (end - start) * 0.3;
	float own = mix(start, end - part, fract(sin(dot(origin.xz, vec2(12.9898, 78.233))) * 43758.5453));
	return 1.0 - smoothstep(own, own + part, distance(origin, eye));
}
