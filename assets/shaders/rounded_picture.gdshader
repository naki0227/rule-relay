shader_type canvas_item;
// 角を丸くした絵（ワールドの地図の箱庭）。size は絵の大きさ、radius は角の丸み（どちらもピクセル）。
// 箱庭は透明の地に描くので、あらかじめ掛かった透明度（premultiplied）のまま重ねる。
render_mode blend_premul_alpha;

uniform vec2 size = vec2(100.0);
uniform float radius = 24.0;

void fragment() {
	vec2 p = abs(UV * size - size * 0.5) - (size * 0.5 - radius);
	float d = length(max(p, vec2(0.0))) + min(max(p.x, p.y), 0.0) - radius;
	COLOR = texture(TEXTURE, UV) * clamp(0.5 - d, 0.0, 1.0);
}
