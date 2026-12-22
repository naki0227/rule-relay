shader_type spatial;
// 3D の案内の文字（KeyLabel3D）の後ろに敷く、丸い札。いつもカメラを向き、親の文字の拡大縮小に合わせる。
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled;

uniform vec3 fill : source_color = vec3(1.0, 0.973, 0.925);
uniform vec3 edge : source_color = vec3(0.804, 0.702, 0.545);
instance uniform vec2 size = vec2(1.0, 0.3);
instance uniform float alpha = 1.0;

void vertex() {
	float grow = length(MODEL_MATRIX[0].xyz);
	vec3 center = (VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz, 1.0)).xyz;
	POSITION = PROJECTION_MATRIX * vec4(center + vec3(VERTEX.xy * size * grow, 0.0), 1.0);
}

void fragment() {
	float radius = min(size.y * 0.5, 0.14);
	vec2 p = abs((UV - 0.5) * size) - (size * 0.5 - radius);
	float d = length(max(p, vec2(0.0))) + min(max(p.x, p.y), 0.0) - radius;
	float soft = max(fwidth(d), 1e-5);
	ALBEDO = mix(fill, edge, smoothstep(-0.018 - soft, -0.018, d));
	ALPHA = clamp(0.5 - d / soft, 0.0, 1.0) * 0.94 * alpha;
}
