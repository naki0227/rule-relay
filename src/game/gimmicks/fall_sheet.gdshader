shader_type spatial;
render_mode cull_disabled, blend_mix, depth_draw_always;
// 滝の幕（FallVisual）。UV は m の単位（x = 幅、y = 流れた長さ）。縦に伸びた筋が下へ流れる。溶岩は黒い皮のかけらが混ざって光る。
uniform vec4 body : source_color;
uniform vec4 streak : source_color;
uniform vec4 crust : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform float crusted = 0.0;
uniform float heat = 0.0;
uniform float alpha = 1.0;
uniform float pace = 5.0;
uniform float width = 4.0;

float rand(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(rand(i), rand(i + vec2(1.0, 0.0)), f.x),
		mix(rand(i + vec2(0.0, 1.0)), rand(i + vec2(1.0, 1.0)), f.x),
		f.y
	);
}

void fragment() {
	vec2 at = vec2(UV.x, UV.y - TIME * pace);
	float lines = noise(at * vec2(2.6, 0.35)) * 0.6 + noise(at * vec2(6.0, 0.8) + 7.0) * 0.4;
	float bright = smoothstep(0.5, 0.75, lines);
	float skin = smoothstep(0.52, 0.66, noise(at * vec2(1.1, 0.55) + 31.0)) * crusted;
	vec3 color = mix(body.rgb, streak.rgb, bright * mix(0.85, 0.9, crusted));
	ALBEDO = mix(color, crust.rgb, skin);
	EMISSION = color * heat * (1.0 - skin);
	ROUGHNESS = 0.35;
	// 両わきはほつれて、四角い板に見せない
	float side = min(UV.x, width - UV.x);
	float ragged = smoothstep(0.0, 0.35, side - 0.3 * noise(vec2(UV.x * 0.1 + 3.0, at.y * 0.6)));
	ALPHA = ragged * mix(alpha, 1.0, max(bright * 0.6, crusted));
}
