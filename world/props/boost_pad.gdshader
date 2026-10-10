// Glowing chevrons that scroll toward the front (-Z) of a boost pad.
shader_type spatial;
render_mode unshaded;

uniform vec4 color_a : source_color = vec4(1.0, 0.5, 0.08, 1.0);
uniform vec4 color_b : source_color = vec4(1.0, 0.92, 0.35, 1.0);
uniform float chevrons = 3.0;
uniform float speed = 1.5;

void fragment() {
	// UV.y is 0 at the front of the pad. Arrow tips (the middle) sit further forward than the edges.
	float v = UV.y * chevrons - abs(UV.x - 0.5) * 2.0 + TIME * speed;
	ALBEDO = mix(color_a.rgb, color_b.rgb, step(0.5, fract(v)));
}
