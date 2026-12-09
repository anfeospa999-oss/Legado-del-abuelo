shader_type canvas_item;

uniform vec4 rim_color : source_color = vec4(0.55, 0.85, 1.0, 0.65);
uniform float rim_intensity : hint_range(0.0, 1.5) = 0.45;
uniform float flash_amount : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	vec2 ps = TEXTURE_PIXEL_SIZE * 2.0;
	float edge = 0.0;
	edge += 1.0 - texture(TEXTURE, UV + vec2(ps.x, 0.0)).a;
	edge += 1.0 - texture(TEXTURE, UV - vec2(ps.x, 0.0)).a;
	edge += 1.0 - texture(TEXTURE, UV + vec2(0.0, ps.y)).a;
	edge += 1.0 - texture(TEXTURE, UV - vec2(0.0, ps.y)).a;
	float rim = clamp(edge * 0.35, 0.0, 1.0) * tex.a;
	vec3 col = mix(tex.rgb, rim_color.rgb, rim * rim_intensity * rim_color.a);
	col = mix(col, vec3(1.0, 0.96, 0.92), flash_amount);
	COLOR = vec4(col, tex.a) * COLOR;
}
