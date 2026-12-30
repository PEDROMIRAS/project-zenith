shader_type spatial;
#include "res://plants.gdshaderinc"

// Small stones sown over the ground, dark and shiny where the lake wets them.
uniform sampler2D albedo : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D normals : hint_normal, repeat_enable;
uniform float water = -0.7;
uniform float fade_start = 35.0;
uniform float fade_end = 75.0;

varying float wet;
varying float tone;

void vertex() {
	vec3 origin = MODEL_MATRIX[3].xyz;
	VERTEX *= grown(origin, CAMERA_POSITION_WORLD, fade_start, fade_end);
	// By the height above the water: only the shore lies this low.
	wet = 1.0 - smoothstep(water + 0.02, water + 0.2, (MODEL_MATRIX * vec4(VERTEX, 1.0)).y);
	tone = COLOR.r;
}

void fragment() {
	ALBEDO = texture(albedo, UV).rgb * tone * 1.25 * mix(1.0, 0.45, wet);
	NORMAL_MAP = texture(normals, UV).xyz;
	ROUGHNESS = mix(0.9, 0.2, wet);
}
