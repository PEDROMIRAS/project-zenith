shader_type spatial;
render_mode specular_schlick_ggx, depth_draw_always;

// A calm lake: clear at the shore, deep in the middle, with slow ripples.
uniform sampler2D ripples : hint_normal, repeat_enable;
uniform sampler2D depth_map : hint_depth_texture, repeat_disable, filter_nearest;
uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear_mipmap;
// What lake.gd sees from under the water, turned left to right, and how much of it is used instead of the sky.
uniform sampler2D mirror : repeat_disable, filter_linear;
uniform float mirrored = 0.0;
uniform vec3 shallow : source_color = vec3(0.16, 0.3, 0.27);
uniform vec3 deep : source_color = vec3(0.015, 0.05, 0.065);

varying vec3 place;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

// Metres of water behind the surface, along the view.
float depth_below(vec2 at, mat4 unproject, float surface) {
	vec4 behind = unproject * vec4(at * 2.0 - 1.0, texture(depth_map, at).r, 1.0);
	return surface - behind.z / behind.w;
}

void fragment() {
	vec3 a = texture(ripples, place.xz * 0.11 + TIME * vec2(0.012, 0.008)).xyz;
	vec3 b = texture(ripples, place.xz * 0.23 - TIME * vec2(0.009, 0.015)).xyz;
	NORMAL_MAP = mix(a, b, 0.5);
	NORMAL_MAP_DEPTH = 0.35;
	vec2 shift = (mix(a, b, 0.5).xy - 0.5) * 0.04;
	float thickness = depth_below(SCREEN_UV + shift, INV_PROJECTION_MATRIX, VERTEX.z);
	// The bent ray found something that stands before the water: look straight, or it would get a white edge.
	if (thickness < 0.05) {
		shift = vec2(0.0);
		thickness = max(0.0, depth_below(SCREEN_UV, INV_PROJECTION_MATRIX, VERTEX.z));
	}
	vec3 through = texture(screen, SCREEN_UV + shift).rgb;
	float murk = 1.0 - exp(-thickness * 0.55);
	ALBEDO = mix(shallow, deep, murk) * murk;
	EMISSION = through * (1.0 - murk) * mix(vec3(1.0), shallow * 2.5, clamp(murk * 2.0, 0.0, 1.0));
	ROUGHNESS = 0.06;
	SPECULAR = 0.6;
	vec2 ripple = mix(a, b, 0.5).xy - 0.5;
	RADIANCE = vec4(texture(mirror, vec2(1.0 - SCREEN_UV.x, SCREEN_UV.y) + ripple * vec2(0.1, 0.22)).rgb, mirrored);
	// Foam where the water meets the shore.
	ALBEDO += vec3(0.35) * (1.0 - smoothstep(0.0, 0.12, thickness)) * 0.5;
}
