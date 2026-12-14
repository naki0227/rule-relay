shader_type spatial;
// UV.y は丘の縁からの落下時間。筋ごとに速度を変えて流れと白い泡を描く。
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;

uniform vec4 tint : source_color = vec4(0.23, 0.76, 0.86, 1.0);
uniform vec4 streak : source_color = vec4(0.92, 1.0, 0.99, 1.0);
uniform float speed = 0.55;

void fragment() {
	float x = UV.x + 0.015 * sin(UV.y * 15.0 - TIME * 3.0);
	float ribbon = 0.5 + 0.5 * sin(x * 51.0 + 1.5 * sin(x * 22.0));
	float v = UV.y - TIME * speed;
	float foam = smoothstep(0.3, 0.9, sin(v * 19.0 + sin(x*39.0) * 2.0));
	float rim = 1.0 - smoothstep(0.23, 0.35, UV.y);
	float edge = smoothstep(0.01, 0.16, min(x, 1.0 - x));
	float fade = 1.0 - smoothstep(0.64, 1.0, UV.y + ribbon * 0.07);
	ALBEDO = mix(tint.rgb, streak.rgb, clamp(0.38 * ribbon + 0.24 * foam + 0.65 * rim, 0.0, 1.0));
	ALPHA = edge * fade * (0.74 + 0.24 * ribbon);
}
