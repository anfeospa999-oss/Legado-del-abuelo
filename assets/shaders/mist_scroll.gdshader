shader_type canvas_item;

uniform vec4 mist_color : source_color = vec4(0.78, 0.88, 0.94, 0.14);
uniform float scroll_speed : hint_range(0.005, 0.2) = 0.028;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453123);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(hash(i + vec2(0.0, 0.0)), hash(i + vec2(1.0, 0.0)), u.x),
		mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x),
		u.y
	);
}

void fragment() {
	vec2 uv1 = vec2(UV.x * 3.5 + TIME * scroll_speed, UV.y * 2.0);
	vec2 uv2 = vec2(UV.x * 6.0 - TIME * scroll_speed * 0.6, UV.y * 3.0 + 1.7);
	float n = noise(uv1) * 0.65 + noise(uv2) * 0.35;
	float vertical_fade = smoothstep(0.0, 0.35, UV.y) * smoothstep(1.0, 0.55, UV.y);
	float alpha = smoothstep(0.35, 0.82, n) * vertical_fade * mist_color.a;
	COLOR = vec4(mist_color.rgb, alpha);
}
