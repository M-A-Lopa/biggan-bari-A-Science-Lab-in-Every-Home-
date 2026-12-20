shader_type canvas_item;

uniform vec2 pointer = vec2(0.5, 0.5);
uniform float tilt_strength : hint_range(0.0, 0.25) = 0.09;
uniform float zoom : hint_range(1.0, 1.4) = 1.12;
uniform vec3 tint_color : source_color = vec3(1.0, 0.92, 0.75);
uniform float tint_amount : hint_range(0.0, 1.0) = 0.0;
uniform float highlight_amount : hint_range(0.0, 1.0) = 0.22;
uniform float vignette_amount : hint_range(0.0, 1.0) = 0.35;

void fragment() {
	vec2 uv = UV - 0.5;
	uv /= zoom;
	vec2 pointer_offset = (pointer - 0.5) * tilt_strength;
	float edge_fade = 1.0 - clamp(length(uv) * 0.9, 0.0, 1.0);
	uv += pointer_offset * edge_fade;
	uv += 0.5;

	vec2 clamped_uv = clamp(uv, vec2(0.0), vec2(1.0));
	vec4 tex = texture(TEXTURE, clamped_uv);

	float d = length(UV - pointer);
	float highlight = pow(1.0 - clamp(d / 0.75, 0.0, 1.0), 2.0);
	tex.rgb += highlight * highlight_amount * vec3(1.0, 0.95, 0.85) * 0.35;

	tex.rgb = mix(tex.rgb, tex.rgb * tint_color, tint_amount);

	float vig = 1.0 - smoothstep(0.5, 1.05, length(UV - 0.5));
	tex.rgb *= mix(1.0, vig, vignette_amount);

	COLOR = tex;
}
