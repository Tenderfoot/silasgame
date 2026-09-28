// Shimmering rainbow for special balls: hue bands that slide over the surface.
shader_type spatial;

uniform float band_scale = 1.5;
uniform float speed = 0.35;
uniform float glow = 0.35;

varying vec3 local_position;

void vertex() {
	local_position = VERTEX;
}

vec3 hue_to_rgb(float hue) {
	vec3 rgb = abs(fract(hue + vec3(0.0, 2.0 / 3.0, 1.0 / 3.0)) * 6.0 - 3.0) - 1.0;
	return clamp(rgb, 0.0, 1.0);
}

void fragment() {
	float hue = fract(local_position.y * band_scale + local_position.x * 0.5 + TIME * speed);
	vec3 color = mix(vec3(1.0), hue_to_rgb(hue), 0.85);
	ALBEDO = color;
	EMISSION = color * glow;
	ROUGHNESS = 0.3;
	SPECULAR = 0.7;
}
