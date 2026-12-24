shader_type canvas_item;
// 위험할 때 화면 가장자리를 붉게 물들인다.

uniform float strength : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	float edge = smoothstep(0.35, 0.8, distance(UV, vec2(0.5)));
	COLOR = vec4(0.8, 0.02, 0.05, edge * strength * 0.75);
}
