shader_type canvas_item;

uniform float speed : hint_range(0.1, 5.0) = 1.6;
uniform float strength : hint_range(0.0, 12.0) = 3.2;
uniform float phase_offset = 0.0;

void vertex() {
	float weight = clamp(1.0 - UV.y, 0.0, 1.0);
	float sway = sin(TIME * speed + VERTEX.x * 0.02 + phase_offset) * strength;
	VERTEX.x += sway * weight * weight;
}
