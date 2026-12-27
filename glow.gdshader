shader_type spatial;
render_mode unshaded, blend_mix, shadows_disabled;

// Drawn over a character to warn of attacks and to flash when hurt; alpha is the strength.
uniform vec4 glow : source_color = vec4(0.0);

void fragment() {
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 1.5);
	ALBEDO = glow.rgb;
	ALPHA = glow.a * mix(0.3, 1.0, rim);
}
