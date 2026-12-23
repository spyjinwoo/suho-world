shader_type spatial;
// 윗면에 동그란 돌기(스터드) 무늬가 있는 블록 재질.

uniform vec3 color : source_color = vec3(0.6);
uniform vec3 block_size = vec3(1.0);
uniform float studs : hint_range(0.0, 1.0) = 1.0;

varying vec3 local_pos;
varying vec3 local_normal;

void vertex() {
	local_pos = VERTEX;
	local_normal = NORMAL;
}

void fragment() {
	vec2 p = local_pos.xz + block_size.xz * 0.5;
	vec2 q = fract(p) - 0.5;
	float d = length(q);
	float w = max(fwidth(p.x), fwidth(p.y)) + 0.001;
	float inside = 1.0 - smoothstep(0.30 - w, 0.30 + w, d);
	float rim = 1.0 - smoothstep(0.03, 0.03 + w, abs(d - 0.30));
	float side = dot(q / max(d, 0.001), normalize(vec2(-0.6, -0.8)));
	float top = step(0.9, local_normal.y) * studs;
	// 멀리서는 무늬를 흐려서 자글거림을 막는다.
	float fade = 1.0 - smoothstep(0.12, 0.45, w);
	float shade = (inside * 0.05 + rim * side * 0.16) * top * fade;
	ALBEDO = color * (1.0 + shade);
	ROUGHNESS = 0.75;
	SPECULAR = 0.3;
}
