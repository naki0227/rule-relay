shader_type spatial;
// 火の山の岩（VolcanoRock）。頂点の色（TerrainMesher。陰と層の明るさ）に、場所で変わる 3 色（黒い玄武岩・赤さび・灰）を掛ける。
// 溶岩に近い岩は照り返しで赤く明るみ、側面の割れ目が光る。歩ける上面は割れ目を光らせない（溶岩と見間違えないように）。
render_mode cull_disabled;

const int MOST = 40;

uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
// 溶岩の箱（世界の座標）と、箱ごとの照り返しの届く距離
uniform vec3 lava_low[MOST];
uniform vec3 lava_high[MOST];
uniform float lava_reach[MOST];
uniform int lava_count = 0;
// 地形のいちばん下。山すそは下の溶岩の海に照らされる
uniform float foot = -1000.0;

uniform vec3 basalt = vec3(0.62, 0.6, 0.72);
uniform vec3 rust = vec3(3.0, 1.05, 0.62);
uniform vec3 ash = vec3(1.32, 1.36, 1.36);
uniform vec3 ember : source_color = vec3(1.0, 0.36, 0.08);
uniform vec3 spark : source_color = vec3(1.0, 0.62, 0.16);

varying vec3 at;
varying vec3 facing;
varying float near;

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
	near = 0.0;
	for (int i = 0; i < lava_count; i++) {
		vec3 gap = max(max(lava_low[i] - at, at - lava_high[i]), vec3(0.0));
		near = max(near, 1.0 - length(gap) / lava_reach[i]);
	}
	float side = 1.0 - smoothstep(0.3, 0.7, facing.y);
	near = max(near, 0.85 * side * (1.0 - smoothstep(foot, foot + 5.0, at.y)));
}

void fragment() {
	vec3 n = normalize(facing);
	vec3 w = abs(n) / (abs(n.x) + abs(n.y) + abs(n.z));
	float speck = texture(grain, at.zy * 0.6).r * w.x + texture(grain, at.xz * 0.6).r * w.y
		+ texture(grain, at.xy * 0.6).r * w.z;
	vec3 color = pow(COLOR.rgb, vec3(2.2)) * speck;
	float top = smoothstep(0.35, 0.75, n.y);
	// 場所で色を使い分ける。広いむらの境目は、細かいむらで崩す
	float broad = noise(at * vec3(0.075, 0.13, 0.075) + 3.0) + 0.16 * (noise(at * 0.9) - 0.5);
	float rusty = smoothstep(0.55, 0.64, broad);
	float dusty = smoothstep(0.47, 0.36, broad);
	// 側面は柱状の割れ目（玄武岩）。上面は薄く同じ形が見える
	vec2 column = shards(at.xz * 0.85);
	float joint = 1.0 - smoothstep(0.0, 0.1, column.x);
	vec3 wall = mix(basalt * (0.75 + 0.7 * column.y), rust * (0.8 + 0.4 * column.y), rusty);
	wall = mix(wall, vec3(1.9, 1.75, 1.75), dusty * 0.65);
	wall *= 1.0 - 0.6 * joint;
	vec3 floor_tint = mix(ash, vec3(1.25, 0.72, 0.5), rusty * 0.5) * (1.0 - 0.13 * joint);
	color *= mix(wall, floor_tint, top);
	// 溶岩の照り返しと、光る割れ目
	float heat = clamp(near, 0.0, 1.0);
	vec2 across = w.y > 0.6 ? at.xz : (w.x > w.z ? at.zy : at.xy);
	vec2 vein = shards(across * vec2(0.55, 0.4) + 0.35 * noise(at * 1.3));
	// 割れ目は続いた網にせず、熱い所のところどころだけで開く
	float open = smoothstep(0.45, 0.95, heat + 1.1 * (noise(at * 0.45 + 11.0) - 0.55));
	float crack = (1.0 - smoothstep(0.0, 0.02 + 0.055 * open, vein.x)) * open * (1.0 - top);
	float breath = 0.85 + 0.15 * sin(TIME * 1.1 + at.x * 0.4 + at.z * 0.3);
	ALBEDO = mix(color, vec3(0.05, 0.02, 0.01), crack);
	EMISSION = (sqrt(color) * 0.55 + 0.04) * ember * heat * heat * mix(0.95, 0.5, top) * breath;
	EMISSION += mix(ember, spark, open) * crack * 1.9 * breath;
	ROUGHNESS = 0.9;
}
