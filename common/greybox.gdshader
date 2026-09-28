// World-space grid for greybox geometry, so distances and heights are easy to judge.
shader_type spatial;

uniform vec4 base_color : source_color = vec4(0.6, 0.6, 0.6, 1.0);
uniform vec4 line_color : source_color = vec4(0.35, 0.35, 0.35, 1.0);
uniform float grid_size = 1.0;
uniform float line_width = 0.03;

varying vec3 world_position;
varying vec3 world_normal;

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

float grid(vec2 p) {
	vec2 distance_to_line = abs(fract(p / grid_size - 0.5) - 0.5) * grid_size;
	return 1.0 - step(line_width, min(distance_to_line.x, distance_to_line.y));
}

void fragment() {
	vec3 n = abs(world_normal);
	float line;
	if (n.y >= n.x && n.y >= n.z) {
		line = grid(world_position.xz);
	} else if (n.x >= n.z) {
		line = grid(world_position.zy);
	} else {
		line = grid(world_position.xy);
	}
	ALBEDO = mix(base_color.rgb, line_color.rgb, line);
	ROUGHNESS = 0.9;
}
