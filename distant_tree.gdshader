shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;
#include "res://plants.gdshaderinc"

// A tree or a plant seen from afar: a sheet that turns to the camera and shows, of its eight photographs, the one taken from that side.
uniform sampler2D albedo : source_color, repeat_disable;
uniform sampler2D normals : hint_normal, repeat_disable;
uniform vec3 tint : source_color = vec3(1.0);
uniform float brightness = 1.0;
uniform float fade_start = 1000.0;
uniform float fade_end = 1001.0;

varying vec3 right;
varying vec3 toward;

void vertex() {
	vec3 eye = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
	float side = mod(round(atan(eye.x, -eye.z) / (TAU / 8.0)) + 8.0, 8.0);
	toward = normalize(vec3(eye.x, 0.0, eye.z));
	right = vec3(toward.z, 0.0, -toward.x);
	VERTEX = right * VERTEX.x + vec3(0.0, VERTEX.y, 0.0);
	if (fade_end < 1000.0) {
		VERTEX *= grown(MODEL_MATRIX[3].xyz, CAMERA_POSITION_WORLD, fade_start, fade_end);
	}
	UV = (UV + vec2(mod(side, 4.0), floor(side / 4.0))) / vec2(4.0, 2.0);
	toward = normalize(mat3(MODEL_MATRIX) * toward);
	right = normalize(mat3(MODEL_MATRIX) * right);
	NORMAL = vec3(0.0, 1.0, 0.0);
}

void fragment() {
	vec4 texel = texture(albedo, UV);
	vec2 flat_normal = texture(normals, UV).xy * 2.0 - 1.0;
	float out_normal = sqrt(max(0.0, 1.0 - dot(flat_normal, flat_normal)));
	NORMAL = normalize(mat3(VIEW_MATRIX) * (right * flat_normal.x + vec3(0.0, flat_normal.y, 0.0) + toward * out_normal));
	ALBEDO = texel.rgb * tint * brightness;
	BACKLIGHT = ALBEDO * 0.25;
	ROUGHNESS = 0.9;
	ALPHA = texel.a * (1.0 + textureQueryLod(albedo, UV).x * 0.25);
	ALPHA_SCISSOR_THRESHOLD = 0.4;
}
