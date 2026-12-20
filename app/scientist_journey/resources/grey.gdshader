shader_type canvas_item;
// Locked chapters and missing shards: drained of colour.
void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float g = dot(c.rgb, vec3(0.3, 0.59, 0.11));
	COLOR = vec4(mix(vec3(g), vec3(0.88, 0.85, 0.8), 0.35), c.a * COLOR.a);
}
