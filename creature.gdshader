shader_type spatial;
render_mode unshaded, cull_disabled, depth_prepass_alpha;

uniform sampler2D sheet : source_color, filter_nearest;
// Sprite3D cannot brighten its texture, so warnings and hits are mixed in here; alpha is the strength.
instance uniform vec4 glow : source_color = vec4(0.0);

void vertex() {
	// Faces the camera but stays upright.
	vec3 side = normalize(cross(vec3(0.0, 1.0, 0.0), MAIN_CAM_INV_VIEW_MATRIX[2].xyz));
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(side, 0.0), vec4(0.0, 1.0, 0.0, 0.0), vec4(cross(side, vec3(0.0, 1.0, 0.0)), 0.0), MODEL_MATRIX[3]);
}

void fragment() {
	vec4 texel = texture(sheet, UV);
	ALBEDO = mix(texel.rgb, glow.rgb, glow.a);
	ALPHA = texel.a;
}
