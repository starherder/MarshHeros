shader_type canvas_item;

uniform float flash : hint_range(0.0, 1.0) = 0.0;
uniform float bleed : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	COLOR.rgb = mix(COLOR.rgb, vec3(1.0, 0.035, 0.07), bleed * 0.80);
	COLOR.rgb = mix(COLOR.rgb, vec3(1.0), flash);
}
