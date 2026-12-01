// Cartoon water: gentle waves, flowing ripple lines, and foam where the water meets anything
// (banks, stones, rafts). Put it on a flat, subdivided PlaneMesh (about 1 m per square) that
// isn't rotated or scaled. Patterns are in world space, so pieces of water line up.
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, specular_schlick_ggx;

group_uniforms colors;
/** Water color where it's shallow (just in front of whatever is under it). */
uniform vec4 shallow_color : source_color = vec4(0.3, 0.9, 1.0, 1.0);
/** Water color where it's deep. */
uniform vec4 deep_color : source_color = vec4(0.06, 0.32, 0.62, 1.0);
/** Meters of water before it looks fully deep. */
uniform float deep_distance = 2.5;
uniform vec4 ripple_color : source_color = vec4(0.55, 0.92, 1.0, 1.0);
/** How strongly the ripple lines show (0 to 1). */
uniform float ripple_strength = 0.55;
uniform vec4 foam_color : source_color = vec4(0.95, 1.0, 1.0, 1.0);
/** How much the water glows by itself (it's lit by crystals in a dark cave). */
uniform float glow = 0.5;
/** 1 hides everything under the water. */
uniform float opacity = 0.88;

group_uniforms flow;
/** Which way and how fast (m/s) the ripples drift. */
uniform vec2 flow = vec2(1.2, 0.0);
/** Size of the ripple cells, in meters. */
uniform float ripple_size = 3.5;
/** Thickness of the ripple lines (0 to 0.5). */
uniform float ripple_width = 0.025;

group_uniforms foam;
/** How far from things (in meters of water) the foam reaches. */
uniform float foam_distance = 0.7;

group_uniforms waves;
uniform float wave_height = 0.06;
uniform float wave_length = 7.0;
uniform float wave_speed = 1.4;

uniform sampler2D depth_texture : hint_depth_texture, repeat_disable, filter_nearest;

varying vec3 world_position;

vec2 hash2(vec2 p) {
	p = vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)));
	return fract(sin(p) * 43758.5453);
}

// Distance from p to the nearest edge between wobbling cells (F2 - F1 of a Voronoi pattern):
// near 0 on the edges, which makes a web of lines like light on a pool floor.
float cell_edge(vec2 p, float t) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	float f1 = 8.0;
	float f2 = 8.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 o = vec2(float(x), float(y));
			vec2 h = hash2(cell + o);
			vec2 point = o + 0.5 + 0.4 * sin(t + 6.2831 * h);
			float d = length(point - f);
			if (d < f1) {
				f2 = f1;
				f1 = d;
			} else if (d < f2) {
				f2 = d;
			}
		}
	}
	return f2 - f1;
}

// A crisp, anti-aliased line where e is under width.
float line(float e, float width) {
	float aa = fwidth(e);
	return 1.0 - smoothstep(width - aa, width + aa, e);
}

void vertex() {
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float k = 6.2831 / wave_length;
	float t = TIME * wave_speed;
	float a1 = wp.x * k + t;
	float a2 = (wp.x * 0.7 + wp.z * 1.3) * k - t * 1.3;
	VERTEX.y += (sin(a1) * 0.6 + sin(a2) * 0.4) * wave_height;
	float dx = (cos(a1) * 0.6 + cos(a2) * 0.4 * 0.7) * k * wave_height;
	float dz = cos(a2) * 0.4 * 1.3 * k * wave_height;
	NORMAL = normalize(vec3(-dx, 1.0, -dz));
	world_position = wp;
}

void fragment() {
	vec2 p = world_position.xz;

	// How much water is between the surface and whatever is behind it (view-space meters).
	float raw = texture(depth_texture, SCREEN_UV).r;
	vec4 under = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, raw, 1.0);
	float below = max(-under.z / under.w + VERTEX.z, 0.0);

	// Two layers of ripple lines drifting with the flow at different speeds.
	float e1 = cell_edge((p - flow * TIME) / ripple_size, TIME * 0.8);
	float e2 = cell_edge((p - flow * TIME * 0.6) / (ripple_size * 1.7) + 13.7, TIME * 0.6);
	float ripples = max(line(e1, ripple_width), line(e2, ripple_width * 0.8) * 0.6) * ripple_strength;

	// Foam hugs anything in the water, with a wobbly edge.
	float wobble = cell_edge(p * 0.9 - flow * TIME * 0.5, TIME);
	float reach = foam_distance * (0.55 + 0.9 * wobble);
	float foam = 1.0 - smoothstep(reach - 0.06, reach + 0.06, below);

	vec3 color = mix(shallow_color.rgb, deep_color.rgb, clamp(below / deep_distance, 0.0, 1.0));
	color = mix(color, ripple_color.rgb, ripples * (1.0 - foam));
	color = mix(color, foam_color.rgb, foam);

	ALBEDO = color;
	EMISSION = color * glow;
	ROUGHNESS = mix(0.05, 0.6, foam);
	SPECULAR = 0.6;
	ALPHA = mix(opacity, 1.0, max(foam, ripples * 0.5));
}
