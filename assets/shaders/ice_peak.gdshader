shader_type spatial;
// 日暮れの氷の山の岩（SummitRock）。頂点の色で 3 つに分ける: 雪（明るい）・岩（暗い灰青）・氷（濃い青）。
// 岩は縦に割れ、出っ張りと割れ目に雪が積もる。氷は中から青く光るので、日の届かない洞くつでは氷が灯りに見える。
render_mode cull_disabled;

uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform float foot = -6.0;
uniform vec3 deep_ice : source_color = vec3(0.02, 0.13, 0.42);
uniform vec3 mid_ice : source_color = vec3(0.10, 0.46, 0.86);
uniform vec3 pale_ice : source_color = vec3(0.62, 0.90, 1.0);

varying vec3 at;
varying vec3 facing;

float rand(vec3 p) {
	return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453);
}

float noise(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	vec4 a = vec4(rand(i), rand(i + vec3(1, 0, 0)), rand(i + vec3(0, 1, 0)), rand(i + vec3(1, 1, 0)));
	vec4 b = vec4(
		rand(i + vec3(0, 0, 1)), rand(i + vec3(1, 0, 1)), rand(i + vec3(0, 1, 1)), rand(i + vec3(1))
	);
	vec4 m = mix(a, b, f.z);
	return mix(mix(m.x, m.y, f.x), mix(m.z, m.w, f.x), f.y);
}

// x = 割れ目までの距離、y = そのかけらの乱数
vec2 shards(vec2 p) {
	vec2 cell = floor(p);
	vec2 inside = fract(p);
	float first = 8.0;
	float second = 8.0;
	float id = 0.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 g = vec2(float(x), float(y));
			vec3 k = vec3(cell + g, 3.0);
			float d = length(g + vec2(0.15) + 0.7 * vec2(rand(k), rand(k.yxz + 5.0)) - inside);
			if (d < first) {
				second = first;
				first = d;
				id = rand(k + 9.0);
			} else {
				second = min(second, d);
			}
		}
	}
	return vec2(second - first, id);
}
void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 n = normalize(facing);
	vec3 w = abs(n) / (abs(n.x) + abs(n.y) + abs(n.z));
	float speck = texture(grain, at.zy * 0.6).r * w.x + texture(grain, at.xz * 0.6).r * w.y
		+ texture(grain, at.xy * 0.6).r * w.z;
	vec3 base = pow(COLOR.rgb, vec3(2.2)) * speck;
	float most = max(COLOR.r, max(COLOR.g, COLOR.b));
	float least = min(COLOR.r, min(COLOR.g, COLOR.b));
	float vivid = (most - least) / max(most, 0.001);
	// 木の幹と葉（赤か緑がいちばん強い）はそのまま
	float organic = step(COLOR.b, max(COLOR.r, COLOR.g) - 0.02);
	float icy = smoothstep(0.52, 0.66, vivid) * (1.0 - organic);
	float snowy = smoothstep(0.56, 0.68, least) * (1.0 - organic);
	float top = smoothstep(0.35, 0.75, n.y);
	vec2 across = w.y > 0.6 ? at.xz : (w.x > w.z ? at.zy : at.xy);
	float broad = noise(at * vec3(0.11, 0.17, 0.11) + 5.0);

	// 岩: 縦の割れ目と、層の明暗。出っ張りの上と割れ目に雪が残る
	vec2 split = shards(at.xz * 0.7 + vec2(0.0, 0.12 * at.y));
	float joint = 1.0 - smoothstep(0.0, 0.09, split.x);
	vec3 stone = base * mix(vec3(0.62, 0.7, 0.95), vec3(1.5, 1.4, 1.35), split.y * 0.6 + broad * 0.4);
	stone *= 1.0 - 0.55 * joint;
	float shelf = fract(at.y * 0.55 + 0.5 * noise(vec3(at.x * 0.35, 0.0, at.z * 0.35)) + 0.12 * noise(at * 2.0));
	float ledge = smoothstep(0.8, 0.9, shelf) * smoothstep(1.0, 0.94, shelf);
	float dusting = ledge * smoothstep(0.42, 0.6, noise(vec3(at.x * 1.1, at.y * 0.5, at.z * 1.1)));
	dusting = max(dusting, smoothstep(0.12, 0.4, n.y)) * (1.0 - top);
	stone *= mix(1.35, 1.0, step(shelf, 0.82) * 0.6);
	stone = mix(stone, vec3(0.55, 0.68, 0.9), dusting * 0.85);

	// 氷: 大きな面ごとに明るさが変わり、下ほど濃い。細い白いひびが走る
	vec2 facet = shards(across * vec2(0.42, 0.26) + 0.25 * noise(at * 0.8));
	vec2 fine = shards(across * vec2(0.95, 0.5) + 7.0);
	float light = clamp(0.1 + 0.42 * facet.y + 0.75 * (broad - 0.45) + 0.12 * fine.y, 0.0, 1.0);
	vec3 frozen = mix(deep_ice, mid_ice, light);
	// ひびは続いた網にせず、ところどころで太く開いて消える
	float open = smoothstep(0.42, 0.72, noise(at * 0.5 + 13.0));
	float vein = open * (1.0 - smoothstep(0.0, 0.01 + 0.05 * open, facet.x));
	vein += 0.22 * smoothstep(0.5, 0.8, noise(at * 0.7 + 2.0)) * (1.0 - smoothstep(0.0, 0.025, fine.x));
	// 中の気泡の筋
	vein += 0.16 * smoothstep(0.62, 0.8, noise(vec3(at.x * 2.2, at.y * 0.35, at.z * 2.2)));
	frozen = mix(frozen, pale_ice, clamp(vein, 0.0, 1.0) * 0.75) * mix(0.85, 1.1, speck);
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	frozen = mix(frozen, pale_ice, rim * 0.45);

	// 雪: 風の筋と、青い陰、細かなきらめき
	float drift = noise(vec3(at.x * 0.35 + 0.8 * noise(at * 0.3), 0.0, at.z * 1.1));
	vec3 snow = base * mix(vec3(0.8, 0.95, 1.2), vec3(1.2, 1.24, 1.3), smoothstep(0.25, 0.7, drift));
	float glint = step(0.992, rand(floor(at * 34.0))) * top;

	vec3 color = mix(stone, snow, snowy);
	color = mix(color, frozen, icy);
	color = mix(color, base, organic);
	// 山の根もとは、谷の青い影へ沈む
	float low = 1.0 - smoothstep(foot, foot + 5.0, at.y);
	color = mix(color, vec3(0.03, 0.07, 0.17), low * 0.7 * (1.0 - top));
	ALBEDO = color;
	EMISSION = icy * (mid_ice * (0.12 + 0.26 * light) + pale_ice * clamp(vein, 0.0, 1.0) * 0.22);
	EMISSION += snowy * glint * vec3(0.5, 0.65, 0.9);
	ROUGHNESS = mix(0.9, 0.16, icy);
	SPECULAR = mix(0.4, 0.75, icy);
}
