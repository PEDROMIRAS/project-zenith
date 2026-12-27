shader_type spatial;
render_mode specular_schlick_ggx, depth_draw_always;

// A calm lake: clear at the shore, deep in the middle, with slow ripples.
uniform sampler2D ripples : hint_normal, repeat_enable;
uniform sampler2D depth_map : hint_depth_texture, repeat_disable, filter_nearest;
uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform vec3 shallow : source_color = vec3(0.16, 0.3, 0.27);
uniform vec3 deep : source_color = vec3(0.015, 0.05, 0.065);

varying vec3 place;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 a = texture(ripples, place.xz * 0.11 + TIME * vec2(0.012, 0.008)).xyz;
	vec3 b = texture(ripples, place.xz * 0.23 - TIME * vec2(0.009, 0.015)).xyz;
	NORMAL_MAP = mix(a, b, 0.5);
	NORMAL_MAP_DEPTH = 0.35;
	vec2 shift = (mix(a, b, 0.5).xy - 0.5) * 0.04;
	float raw = texture(depth_map, SCREEN_UV + shift).r;
	vec4 behind = INV_PROJECTION_MATRIX * vec4((SCREEN_UV + shift) * 2.0 - 1.0, raw, 1.0);
	float thickness = max(0.0, VERTEX.z - behind.z / behind.w);
	vec3 through = texture(screen, SCREEN_UV + (thickness > 0.05 ? shift : vec2(0.0))).rgb;
	float murk = 1.0 - exp(-thickness * 0.55);
	ALBEDO = mix(shallow, deep, murk) * murk;
	EMISSION = through * (1.0 - murk) * mix(vec3(1.0), shallow * 2.5, clamp(murk * 2.0, 0.0, 1.0));
	ROUGHNESS = 0.06;
	SPECULAR = 0.6;
	// Foam where the water meets the shore.
	ALBEDO += vec3(0.35) * (1.0 - smoothstep(0.0, 0.12, thickness)) * 0.5;
}
