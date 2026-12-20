shader_type spatial;
// Jagadish's sculpted head. Colours are painted on the mesh: skin, blush, lips, brows and hair.
uniform float flash : hint_range(0.0, 1.0) = 0.0;
uniform vec4 flash_color : source_color = vec4(1.0);
uniform vec4 tint : source_color = vec4(1.0);
uniform float dissolve : hint_range(0.0, 1.0) = 0.0;
varying vec3 paint;

void vertex() {
	paint = pow(COLOR.rgb, mix(vec3(2.7), vec3(2.2), step(0.45, COLOR.r)));
}

void fragment() {
	float n = fract(sin(dot(floor(FRAGCOORD.xy * 0.34), vec2(12.9898, 78.233))) * 43758.5453);
	if (n < dissolve) { discard; }
	float is_skin = smoothstep(0.06, 0.2, paint.r);
	float edge = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 3.0);
	ALBEDO = mix(paint * tint.rgb, flash_color.rgb, flash);
	// Light shining softly through skin at the edges, and a little lift so a shaded face stays readable.
	EMISSION = paint * mix(0.05, 0.16, is_skin) + vec3(0.9, 0.42, 0.25) * edge * 0.07 * is_skin + flash_color.rgb * flash * 0.4;
	ROUGHNESS = mix(0.6, 0.62, is_skin);
	SPECULAR = mix(0.12, 0.3, is_skin);
}
