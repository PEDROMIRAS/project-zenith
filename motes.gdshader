shader_type spatial;
render_mode blend_add, cull_disabled, depth_draw_never, ambient_light_disabled, specular_disabled, shadows_disabled, fog_disabled;

// Specks that float in the air: dust shines only where some light falls on it, and spores by themselves.
uniform float own_light = 0.0;
uniform float caught = 1.1;

varying float close;

void vertex() {
	// Always facing the camera.
	float size = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * size, INV_VIEW_MATRIX[1] * size, INV_VIEW_MATRIX[2] * size, MODEL_MATRIX[3]);
	// Never a blot on the lens, and never less than a pixel, which would flicker.
	float away = length((MODELVIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz);
	close = smoothstep(1.5, 4.0, away);
	VERTEX *= max(1.0, away * 0.1);
}

void fragment() {
	float soft = 1.0 - smoothstep(0.1, 0.5, length(UV - 0.5));
	ALBEDO = COLOR.rgb;
	EMISSION = COLOR.rgb * own_light;
	ALPHA = soft * COLOR.a * close;
}

void light() {
	DIFFUSE_LIGHT += ATTENUATION * LIGHT_COLOR * caught;
}
