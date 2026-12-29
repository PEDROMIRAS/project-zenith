shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;
#include "res://plants.gdshaderinc"

// Leaves, grass and ferns: lit alike from both sides, moved by the wind, and dissolved when they cover the camera.
uniform sampler2D albedo : source_color, repeat_disable;
uniform sampler2D normals : hint_normal, repeat_disable;
uniform vec3 tint : source_color = vec3(1.0);
uniform float brightness = 1.0;
uniform float glow = 0.0;
// How far the wind moves them, in metres; for grass it grows with the height.
uniform float sway = 0.05;
uniform bool rooted = false;
// The crown of a tree clears as soon as it stands between the camera and the player; the undergrowth, only on the lens.
uniform bool crown = false;
// How much small mipmaps are thickened, because they lose coverage; too much turns a crown into a blob.
uniform float fullness = 0.25;
uniform float ragged = 0.0;
// The colour of the ground, which grass takes from afar.
uniform vec3 ground : source_color = vec3(0.0);
uniform float fade_start = 1000.0;
uniform float fade_end = 1001.0;

varying float shade;
varying float earthy;

void vertex() {
	vec3 place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 origin = MODEL_MATRIX[3].xyz;
	float gust = 0.55 + 0.45 * sin(TIME * 0.7 + origin.x * 0.05 + origin.z * 0.03);
	float wave = sin(TIME * 2.1 + place.x * 0.6 + place.z * 0.45) + 0.4 * sin(TIME * 5.3 + place.x * 2.1 + place.y * 3.0);
	float hold = rooted ? max(VERTEX.y, 0.0) : 1.0;
	VERTEX += inverse(mat3(MODEL_MATRIX)) * (vec3(0.8, 0.12, 0.5) * wave * gust * sway * hold);
	// Patches of lighter and darker growth.
	shade = 0.86 + 0.14 * sin(origin.x * 0.37 + sin(origin.z * 0.21) * 2.0) * cos(origin.z * 0.29);
	if (fade_end < 1000.0) {
		VERTEX *= grown(origin, CAMERA_POSITION_WORLD, fade_start, fade_end);
	}
	if (rooted) {
		float far = distance(origin, CAMERA_POSITION_WORLD);
		shade *= mix(0.5, 1.2, smoothstep(1.0, 0.6, UV.y));
		earthy = 0.5 * smoothstep(15.0, fade_end, far);
		// Lit like the ground it grows on.
		NORMAL = vec3(0.0, 1.0, 0.0);
	}
}

void fragment() {
	vec4 texel = texture(albedo, UV);
	// The engine turns the normal of the back faces; both sides of a leaf are lit alike.
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
	NORMAL_MAP = texture(normals, UV).xyz;
	// How much sky reaches the leaf through the crown, from bake_trees.py.
	AO = COLOR.r;
	AO_LIGHT_AFFECT = 0.4;
	// The green of the mesh is paler than its red where a twig turns yellow.
	vec3 colour = texel.rgb * tint * vec3(1.0, COLOR.g / max(COLOR.r, 0.01), 1.0);
	ALBEDO = colour * brightness * shade;
	if (rooted) {
		ALBEDO = mix(ALBEDO, ground * shade, earthy);
	}
	EMISSION = texel.rgb * tint * glow;
	BACKLIGHT = colour * brightness * 0.45;
	ROUGHNESS = 0.85;
	float small = textureQueryLod(albedo, UV).x;
	float alpha = texel.a * (1.0 + small * fullness);
	// Where the photograph is seen small, its gaps have blurred; a grain fixed to the leaf opens them again.
	vec2 grain = floor(UV * vec2(textureSize(albedo, 0)) * exp2(-ceil(small)));
	alpha -= (fract(sin(dot(grain, vec2(12.9898, 78.233))) * 43758.5453) - 0.35) * ragged * clamp(small, 0.0, 1.0);
	if (rooted) {
		// The foot of the photograph is straight: it is frayed, so that the blades come out of the ground one by one.
		alpha -= 2.0 * smoothstep(0.0, 0.05, UV.y - 0.74 - 0.16 * fract(sin(floor(UV.x * 400.0) * 12.9898) * 43758.5453));
	}
	float near = length(VERTEX);
	float dither = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
	if (!rooted && near < 4.2 && dither > smoothstep(crown ? 3.2 : 2.0, crown ? 4.2 : 3.0, near)) {
		discard;
	}
	ALPHA = alpha;
	// No alpha antialiasing: it would draw them after the withering filter, which would then miss them.
	ALPHA_SCISSOR_THRESHOLD = 0.4;
}
