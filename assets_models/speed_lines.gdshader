shader_type canvas_item;

uniform float strength : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec2 p = UV - 0.5;
	float a = (atan(p.y, p.x) / TAU + 0.5) * 120.0;
	float random = fract(sin(floor(a) * 91.7 + floor(TIME * 14.0) * 37.3) * 43758.5453);
	float streak = step(0.85, random) * (1.0 - smoothstep(0.1, 0.5, abs(fract(a) - 0.5)));
	float edge = smoothstep(0.25, 0.65, length(p));
	COLOR = vec4(1.0, 1.0, 1.0, streak * edge * strength * 0.7);
}
