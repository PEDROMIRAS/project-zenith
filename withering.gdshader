shader_type spatial;
render_mode unshaded, depth_test_disabled, depth_draw_never, shadows_disabled, fog_disabled;

// Full-screen pass: the land within `blight` of the tree looks withered, except where the wave has healed it.
uniform vec3 center;
uniform float blight = 72.0;
uniform float gloom = 0.0;
uniform float radius = 0.0;
uniform float max_radius = 100.0;
uniform sampler2D screen : hint_screen_texture, filter_nearest;
uniform sampler2D depth_map : hint_depth_texture, filter_nearest;

const vec3 DARK = vec3(0.012, 0.004, 0.03);
const vec3 PALE = vec3(0.37, 0.3, 0.52);
const vec3 MIST = vec3(0.06, 0.025, 0.13);
const vec3 GOLD = vec3(1.6, 1.1, 0.4);

void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

void fragment() {
	vec3 color = texture(screen, SCREEN_UV).rgb;
	float depth = texture(depth_map, SCREEN_UV).r;
	vec4 view = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, depth, 1.0);
	view.xyz /= view.w;
	bool is_sky = depth <= 0.00001;

	vec2 ground = (INV_VIEW_MATRIX * vec4(view.xyz, 1.0)).xz;
	float from_tree = distance(ground, center.xz);
	float distance_to_edge = from_tree - radius;
	float ragged = 4.0 * sin(ground.x * 0.21 + sin(ground.y * 0.13)) + 3.0 * sin(ground.y * 0.17 + ground.x * 0.1);
	float withered = is_sky ? gloom : smoothstep(0.0, 3.0, distance_to_edge) * (1.0 - smoothstep(blight - 14.0, blight, from_tree + ragged));

	// From inside, everything that is seen beyond has lost its colour too.
	withered = max(withered, gloom * smoothstep(0.0, 3.0, distance_to_edge));

	// Seen from the living land, the far withered hills are only a purple haze.
	withered *= is_sky ? 1.0 : mix(1.0 - 0.8 * smoothstep(70.0, 170.0, length(view.xyz)), 1.0, gloom);

	float light = dot(color, vec3(0.3, 0.59, 0.11));
	// Its own colour is still there, faint and cold, so that stone, wood and grass can be told apart.
	vec3 dead = mix(mix(DARK, PALE, clamp(light * 1.7, 0.0, 1.0)), mix(vec3(light), color, 0.75) * vec3(0.72, 0.78, 1.05), 0.5);
	dead = mix(dead, MIST, is_sky ? 0.75 : smoothstep(25.0, 150.0, length(view.xyz)) * 0.85);

	// What shines by itself keeps its colour: flames and amber, and the violet veins of the roots. Sunlight never gets this far.
	dead = mix(dead, color, max(smoothstep(1.3, 2.0, color.r - color.b), smoothstep(0.35, 0.8, color.b - color.g)));

	float edge = is_sky || radius <= 0.0 ? 0.0 : 1.0 - smoothstep(0.0, 1.5, abs(distance_to_edge - 1.5));
	ALBEDO = mix(color, dead, withered) + GOLD * edge * (1.0 - smoothstep(blight, max_radius, radius));
}
