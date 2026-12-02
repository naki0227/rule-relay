shader_type spatial;
// 遠い島から落ちる滝（BiomeScenery。docs/adr/0026）。見た目だけ。UV の v が上から下へ流れる縞と、
// 下へ行くほど薄くなる透け。光の計算をしない（遠くの細い帯なので軽く）。
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled;

uniform vec4 tint : source_color = vec4(0.92, 0.97, 1.0, 1.0);
uniform vec4 streak : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float speed = 0.55;

void fragment() {
	float flow = fract(UV.y * 6.0 - TIME * speed + sin(UV.x * 21.0) * 0.15);
	float band = smoothstep(0.0, 0.18, flow) * smoothstep(0.6, 0.3, flow);
	float edge = smoothstep(0.0, 0.2, UV.x) * smoothstep(1.0, 0.8, UV.x);
	ALBEDO = mix(tint.rgb, streak.rgb, band * 0.6);
	ALPHA = edge * mix(0.85, 0.15, UV.y) * (0.75 + band * 0.25);
}
