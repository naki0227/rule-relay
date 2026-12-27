shader_type spatial;
// 空の奥のオーロラ（SummitDress）。下の縁が明るく、上へ薄れる。縦の筋がゆっくり流れる。
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform vec3 low : source_color = vec3(0.25, 0.95, 0.72);
uniform vec3 high : source_color = vec3(0.45, 0.35, 0.95);

void fragment() {
	float x = UV.x * 40.0;
	float ray = 0.55 + 0.25 * sin(x + TIME * 0.22) + 0.2 * sin(x * 2.7 - TIME * 0.35 + sin(x * 0.6) * 2.0);
	float ends = smoothstep(0.0, 0.16, fract(UV.x)) * smoothstep(1.0, 0.84, fract(UV.x));
	float rise = smoothstep(0.0, 0.1, UV.y) * pow(clamp(1.0 - UV.y, 0.0, 1.0), 1.6);
	ALBEDO = mix(low, high, smoothstep(0.1, 0.75, UV.y));
	ALPHA = clamp(ray, 0.0, 1.0) * ends * rise * 0.55;
}
