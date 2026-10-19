// World-space chequered pattern for start/finish lines and race banners.
shader_type spatial;

uniform vec4 color_a : source_color = vec4(0.97, 0.97, 0.97, 1.0);
uniform vec4 color_b : source_color = vec4(0.08, 0.08, 0.1, 1.0);
uniform float square_size = 1.0;

varying vec3 world_position;
varying vec3 world_normal;

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 n = abs(world_normal);
	vec2 p;
	if (n.y >= n.x && n.y >= n.z) {
		p = world_position.xz;
	} else if (n.x >= n.z) {
		p = world_position.zy;
	} else {
		p = world_position.xy;
	}
	vec2 cell = floor(p / square_size + 0.001);
	ALBEDO = mix(color_a.rgb, color_b.rgb, mod(cell.x + cell.y, 2.0));
	ROUGHNESS = 0.8;
}
