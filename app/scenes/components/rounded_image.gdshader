shader_type canvas_item;

uniform float radius_px : hint_range(0.0, 80.0) = 20.0;
uniform vec2 size_px = vec2(360.0, 180.0);

void fragment() {
	vec2 pos = UV * size_px;
	vec2 corner_center = clamp(pos, vec2(radius_px), size_px - vec2(radius_px));
	float d = length(pos - corner_center);
	float alpha_mask = 1.0 - smoothstep(radius_px - 1.5, radius_px + 0.5, d);
	vec4 tex = texture(TEXTURE, UV);
	tex.a *= alpha_mask;
	COLOR = tex;
}
