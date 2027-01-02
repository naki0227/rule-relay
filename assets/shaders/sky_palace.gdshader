shader_type spatial;
// 雲の上の宮殿の石（SummitRock）。頂点の色で分ける: 雲（青みの白）・大理石（あたたかい白）・瑠璃（濃い青）。
// 側面は切石の目地と金の帯、上面の雲はふくらみ、大理石の床は金の線を象眼した敷石にする。
render_mode cull_disabled;

uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform float foot = -6.0;
uniform vec3 gold : source_color = vec3(0.93, 0.79, 0.46);
uniform vec3 lapis : source_color = vec3(0.13, 0.22, 0.62);
uniform vec3 dawn : source_color = vec3(0.98, 0.76, 0.80);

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

float line(float v, float period, float wide) {
	float d = abs(fract(v / period + 0.5) - 0.5) * period;
	return 1.0 - smoothstep(wide * 0.6, wide, d);
}

// もこもこの雲の高さ: 丸いこぶ（大小 2 つ）をなめらかに重ねる
float puffs(vec2 p) {
	vec2 cell = floor(p);
	float high = 0.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 g = cell + vec2(float(x), float(y));
			vec3 k = vec3(g, 3.0);
			vec2 d = g + 0.2 + 0.6 * vec2(rand(k), rand(k.yxz + 5.0)) - p;
			high = max(high, (1.0 - dot(d, d) * 1.15) * (0.75 + 0.25 * rand(k + 9.0)));
		}
	}
	return high;
}

float billow(vec2 p) {
	return 0.7 * puffs(p * 0.38) + 0.3 * puffs(p * 0.95 + 9.0);
}

void fragment() {
	vec3 n = normalize(facing);
	vec3 w = abs(n) / (abs(n.x) + abs(n.y) + abs(n.z));
	float speck = texture(grain, at.zy * 0.6).r * w.x + texture(grain, at.xz * 0.6).r * w.y
		+ texture(grain, at.xy * 0.6).r * w.z;
	vec3 base = pow(COLOR.rgb, vec3(2.2));
	float most = max(COLOR.r, max(COLOR.g, COLOR.b));
	float least = min(COLOR.r, min(COLOR.g, COLOR.b));
	float vivid = (most - least) / max(most, 0.001);
	float blue = smoothstep(0.38, 0.5, vivid) * step(COLOR.r, COLOR.b);
	float leafy = smoothstep(0.38, 0.5, vivid) * (1.0 - step(COLOR.r, COLOR.b));
	float cloudy = smoothstep(-0.01, 0.015, COLOR.b - COLOR.r) * (1.0 - blue) * (1.0 - leafy);
	float top = smoothstep(0.35, 0.75, n.y);
	float side = 1.0 - smoothstep(0.35, 0.6, abs(n.y));

	// 大理石: うすい筋、切石の目地、4 m ごとの金の帯（上下に細い線）
	float along = w.x > w.z ? at.z : at.x;
	float vein = smoothstep(0.05, 0.0, abs(noise(at * vec3(0.5, 0.9, 0.5) + noise(at * 1.7)) - 0.5));
	vec3 marble = base * mix(1.0, 0.86, vein);
	float row = floor(at.y);
	float groove = max(line(at.y, 1.0, 0.035), line(along + 1.0 * mod(row, 2.0), 2.0, 0.035));
	marble *= 1.0 - 0.28 * groove * side;
	marble *= 0.94 + 0.1 * rand(vec3(floor((along + mod(row, 2.0)) * 0.5), row, 1.0)) * side;
	float band = line(at.y - 3.45, 4.0, 0.2);
	float trim = max(line(at.y - 3.05, 4.0, 0.05), line(at.y - 3.85, 4.0, 0.05));
	float studs = 1.0 - smoothstep(0.1, 0.13, length(vec2(fract(along) - 0.5, fract(at.y / 4.0 + 0.5 - 3.45 / 4.0) * 4.0 - 2.0)));
	float gilt = max(band * (1.0 - 0.45 * studs), trim) * side;

	// 瑠璃: 金の格子と小さな星
	vec3 deep = lapis * (0.75 + 0.6 * noise(at * 1.6)) + 0.03;
	vec2 tile = vec2(along, at.y);
	float lattice = max(line(tile.x + tile.y, 2.0, 0.045), line(tile.x - tile.y, 2.0, 0.045)) * side;
	float star = step(0.975, rand(floor(at * 7.0)));

	// 床: 大理石の敷石と金の象眼
	float inlay = max(line(at.x, 4.0, 0.055), line(at.z, 4.0, 0.055));
	float dia = abs(fract(at.x / 4.0) - 0.5) + abs(fract(at.z / 4.0) - 0.5);
	inlay = max(inlay, 1.0 - smoothstep(0.012, 0.02, abs(dia - 0.22)));
	vec3 paving = marble * mix(1.0, 0.9, step(dia, 0.22));

	// 雲: こぶの陰に朝の桃色と薄紫
	vec2 field = at.xz + 0.3 * at.y;
	float puff = billow(field);
	float lit = 0.5 + 5.0 * (puff - billow(field + vec2(0.16, 0.16)));
	vec3 fluff = mix(vec3(0.60, 0.58, 0.92), vec3(1.0, 0.98, 1.0), clamp(0.5 * smoothstep(0.3, 0.8, puff) + 0.6 * lit, 0.0, 1.0));
	fluff = mix(fluff, dawn, 0.22 * smoothstep(0.35, 0.75, noise(at * 0.13)));

	vec3 color = mix(marble, paving, top);
	color = mix(color, deep, blue);
	color = mix(color, fluff, cloudy);
	color = mix(color, base, leafy);
	float gold_part = max(gilt * (1.0 - blue), lattice * blue);
	gold_part = max(gold_part, inlay * top * (1.0 - blue)) * (1.0 - cloudy) * (1.0 - leafy);
	color = mix(color, gold * (0.85 + 0.3 * speck), gold_part);
	// 根もとは雲の中へ溶ける
	float mist = 1.0 - smoothstep(foot, foot + 5.5, at.y + 1.6 * noise(at * 0.35));
	color = mix(color, vec3(0.93, 0.74, 0.86), mist * 0.9);
	ALBEDO = color * mix(0.92, 1.04, speck);
	EMISSION = gold * gold_part * 0.16 + blue * star * (1.0 - gold_part) * gold * 0.8;
	EMISSION += cloudy * top * vec3(0.05, 0.04, 0.06) + mist * vec3(0.10, 0.07, 0.10);
	ROUGHNESS = mix(mix(0.55, 0.95, cloudy), 0.32, gold_part);
	METALLIC = gold_part * 0.35;
}
