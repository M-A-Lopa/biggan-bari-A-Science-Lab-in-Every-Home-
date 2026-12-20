shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;
// Solid trees: leaves, fronds and trunks. Wind moves the tops; what hides the player thins out.
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float wind = 0.035;
uniform float focus = 12.4;
varying vec3 wn;

void vertex() {
	float h = length(MODEL_MATRIX[1].xyz);
	float p = NODE_POSITION_WORLD.x * 1.7 + NODE_POSITION_WORLD.z;
	VERTEX.x += (sin(TIME * 1.3 + p) + 0.4 * sin(TIME * 3.1 + p + VERTEX.z * 9.0)) * wind * VERTEX.y * VERTEX.y / max(h * 0.25, 1.0);
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec4 c = texture(tex, UV);
	if (!IN_SHADOW_PASS) {
		float near = 1.0 - smoothstep(focus - 2.9, focus - 0.9, -VERTEX.z);
		float middle = 1.0 - smoothstep(0.30, 0.52, distance(SCREEN_UV, vec2(0.5, 0.6)));
		float hide = max(near * middle, 1.0 - smoothstep(focus - 7.5, focus - 5.0, -VERTEX.z));
		float dots = fract(52.9829 * fract(dot(floor(FRAGCOORD.xy), vec2(0.0671, 0.00584))));
		if (dots < hide * 1.02) { c.a = 0.0; }
	}
	ALBEDO = c.rgb * COLOR.rgb;
	NORMAL = normalize((VIEW_MATRIX * vec4(wn, 0.0)).xyz);  // same light on both sides of a leaf
	BACKLIGHT = c.rgb * COLOR.rgb * 0.35;
	ROUGHNESS = 1.0;
	SPECULAR = 0.05;
	ALPHA = c.a;
	ALPHA_SCISSOR_THRESHOLD = 0.4;
}
