shader_type spatial;
render_mode unshaded, shadows_disabled, depth_draw_never, cull_disabled;

// How much life is left, from 0 to 1.
instance uniform float ratio = 1.0;

void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}

void fragment() {
	ALBEDO = UV.x < ratio ? vec3(0.75, 0.16, 0.13) : vec3(0.02);
	ALPHA = UV.x < ratio ? 0.95 : 0.6;
}
