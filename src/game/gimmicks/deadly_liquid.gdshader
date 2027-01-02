shader_type spatial;
// 毒の沼・溶岩の面（WaterVisual）。溶岩は皮の割れ目が光り、毒（bubbles = 1）は泡の輪が浮く。ゆっくり動く。世界の座標で描くので、並べた池の継ぎ目が出ない。
uniform vec4 crust : source_color;
uniform vec4 edge : source_color;
uniform vec4 glow : source_color;
uniform float heat = 1.0;
uniform float density = 0.55;
uniform float bubbles = 0.0;
uniform vec2 flow = vec2(0.0);

varying vec3 at;

vec2 hash2(vec2 p) {
	return fract(sin(vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)))) * 43758.5453);
}

// x = いちばん近い点までの距離、y = 割れ目までの距離
vec2 cells(vec2 p) {
	vec2 cell = floor(p);
	vec2 inside = fract(p);
	float near = 8.0;
	float next = 8.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 g = vec2(float(x), float(y));
			vec2 o = 0.5 + 0.4 * sin(TIME * 0.35 + 6.2831 * hash2(cell + g));
			float d = length(g + o - inside);
			if (d < near) {
				next = near;
				near = d;
			} else if (d < next) {
				next = d;
			}
		}
	}
	return vec2(near, next - near);
}

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float up = step(0.5, abs((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y));
	vec2 p = mix(vec2(at.x + at.z, at.y + TIME * 0.4), at.xz - flow * TIME, up) * density;
	vec2 c = cells(p);
	float hot = 1.0 - smoothstep(0.02, 0.16, c.y);
	float warm = 1.0 - smoothstep(0.08, 0.5, c.y);
	float ring = smoothstep(0.1, 0.13, c.x) - smoothstep(0.16, 0.19, c.x);
	float swirl = 0.5 + 0.5 * sin(p.x * 1.7 + sin(p.y * 1.3 + TIME * 0.2) * 2.0);
	hot = mix(hot, ring, bubbles);
	warm = mix(warm, swirl, bubbles);
	ALBEDO = mix(mix(crust.rgb, edge.rgb, warm * 0.75), glow.rgb, hot);
	EMISSION = (glow.rgb * hot + edge.rgb * warm * 0.35) * heat;
	ROUGHNESS = 0.45;
}
