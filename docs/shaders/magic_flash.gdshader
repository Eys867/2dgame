// Вспышка магии на весь экран: расходящееся кольцо + яркое ядро.
// progress = 0..1 задаёт анимацию, power — силу заряда (уровень магии).
shader_type canvas_item;
render_mode unshaded;

uniform vec4 flash_color : source_color = vec4(0.45, 0.7, 1.0, 1.0);
uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform float power : hint_range(0.0, 1.0) = 1.0;

void fragment() {
	vec2 uv = UV - vec2(0.5);
	float dist = length(uv * vec2(1.0, 1.55));

	float ring_radius = progress * 0.8;
	float ring = smoothstep(0.12, 0.0, abs(dist - ring_radius)) * (1.0 - progress);
	float core = smoothstep(0.55, 0.0, dist) * (1.0 - progress);

	float alpha = clamp((ring + core * 1.2) * power, 0.0, 1.0);
	COLOR = vec4(flash_color.rgb, alpha);
}
