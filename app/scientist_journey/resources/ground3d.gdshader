shader_type spatial;
// Grass, worn dirt paths and stones, blended by a painted mask. Two scales hide the repeat.
uniform sampler2D grass : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D dirt : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D stone : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D mask : filter_linear, repeat_disable;   // R = path, G = wet bank
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform vec4 tint : source_color = vec4(1.0);
varying vec3 wp;

void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }

void fragment() {
	vec2 p = wp.xz;
	float n = texture(noise, p * 0.035).r;
	float n2 = texture(noise, p * 0.17).r;
	vec3 g = mix(texture(grass, p * 0.42).rgb, texture(grass, p.yx * 0.19 + 0.3).rgb, 0.4) * mix(0.75, 1.25, n);
	vec3 d = mix(texture(dirt, p * 0.33).rgb, texture(dirt, p.yx * 0.15).rgb, 0.35) * mix(0.95, 1.3, n);
	vec3 s = texture(stone, p * 0.5).rgb * 0.8;
	vec2 m = texture(mask, UV).rg;
	float path = smoothstep(0.38, 0.62, m.r + (n2 - 0.5) * 0.45);
	vec3 c = mix(g, d, path);
	c = mix(c, s, smoothstep(0.55, 0.9, m.g + (n2 - 0.5) * 0.6) * 0.8);
	c *= mix(1.0, 0.72, smoothstep(0.2, 0.5, path) * (1.0 - smoothstep(0.5, 0.8, path)));  // worn edge
	ALBEDO = c * tint.rgb;
	ROUGHNESS = 1.0;
	SPECULAR = 0.1;
}
