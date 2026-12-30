shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

// A thin blade of light: a sharp edge ahead and a glow that dies behind it.
uniform vec3 tint : source_color = vec3(1.0, 0.8, 0.5);

void fragment() {
	float side = UV.x * 2.0 - 1.0;
	// Metres-like distance behind the curved edge, which is at v = 0 in the middle.
	float behind = UV.y - 0.06 - 0.6 * side * side;
	float tips = pow(max(1.0 - side * side, 0.0), 0.7);
	float edge = smoothstep(-0.03, 0.0, behind) * exp(-max(behind, 0.0) * 28.0);
	float wake = smoothstep(-0.02, 0.02, behind) * exp(-max(behind, 0.0) * 9.0);
	ALBEDO = (vec3(1.0, 0.95, 0.85) * edge * 5.0 + tint * wake * 0.7) * tips;
}
