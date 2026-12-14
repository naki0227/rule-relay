shader_type spatial;

uniform sampler2D paint : source_color, filter_linear_mipmap;
uniform vec4 plumage : source_color;

void fragment() {
	vec3 c = texture(paint, UV).rgb;
	float yellow = smoothstep(0.43, 0.70, c.g / max(c.r, 0.01))
		* smoothstep(0.13, 0.37, min(c.r, c.g) - c.b);
	ALBEDO = mix(c, plumage.rgb * max(c.r, c.g), yellow);
	ROUGHNESS = 0.73;
}
