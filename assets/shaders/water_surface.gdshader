shader_type canvas_item;

uniform float wave_speed : hint_range(0.2, 6.0) = 2.0;
uniform float wave_amp : hint_range(0.0, 0.03) = 0.006;
uniform vec4 shimmer_color : source_color = vec4(0.75, 0.92, 1.0, 0.22);

void fragment() {
	vec2 uv = UV;
	uv.x += sin(uv.y * 18.0 + TIME * wave_speed) * wave_amp;
	vec4 base = texture(TEXTURE, uv);
	float glint = smoothstep(0.65, 0.98, sin(uv.x * 26.0 - TIME * (wave_speed * 1.3) + uv.y * 10.0));
	float top_mask = smoothstep(0.55, 0.0, uv.y);
	base.rgb = mix(base.rgb, shimmer_color.rgb, glint * shimmer_color.a * top_mask);
	COLOR = base * COLOR;
}
