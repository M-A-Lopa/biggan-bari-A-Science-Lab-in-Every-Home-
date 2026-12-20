shader_type spatial;
render_mode cull_disabled;
// Pond: moving ripples over the supplied water picture, sky sheen at low angles, sun sparkle.
uniform sampler2D water : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
varying vec3 wp;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.y += sin(wp.x * 1.4 + TIME * 1.3) * 0.025 + sin(wp.z * 1.9 - TIME) * 0.02;
}

void fragment() {
	float a = texture(noise, wp.xz * 0.09 + TIME * vec2(0.013, 0.008)).r;
	float b = texture(noise, wp.xz * 0.13 - TIME * vec2(0.009, 0.014)).r;
	vec3 c = texture(water, wp.xz * 0.12 + (a - 0.5) * 0.16).rgb * 0.95;
	float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	c = mix(c, vec3(0.62, 0.80, 0.84), f * 0.5);
	ALBEDO = c + smoothstep(0.012, 0.0, abs(a - b)) * 0.16 * vec3(1.0, 0.96, 0.8);
	NORMAL = normalize(NORMAL + vec3(a - 0.5, 0.0, b - 0.5) * 0.5);
	ROUGHNESS = 0.18;
	ALPHA = 0.93;
}
