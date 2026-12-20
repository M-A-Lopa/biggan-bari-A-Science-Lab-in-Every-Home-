shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;
// Drawn cut-outs standing in the 3D world. They are lit, cast shadows, sway, flash, fold and dissolve.
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float sway = 0.0;
uniform float phase = 0.0;
uniform float droop = 0.0;
uniform float wobble = 0.0;
uniform float flash : hint_range(0.0, 1.0) = 0.0;
uniform vec4 flash_color : source_color = vec4(1.0);
uniform vec4 tint : source_color = vec4(1.0);
uniform float dissolve : hint_range(0.0, 1.0) = 0.0;
uniform float glow = 0.0;
uniform float focus = 12.4;  // how far the player is from the camera
uniform float see_through = 0.0;  // 1 = thins out when it stands between the camera and the player

void vertex() {
	float top = 1.0 - UV.y;
	VERTEX.x += sin(TIME * 1.5 + phase) * sway * top * top;
	VERTEX.y -= droop * top * 0.42;
	VERTEX.x *= 1.0 + droop * top * 0.2;
}

void fragment() {
	vec2 uv = UV + wobble * vec2(sin(UV.y * 11.0 + TIME * 3.0), cos(UV.x * 9.0 + TIME * 2.4));
	vec4 c = texture(tex, uv) * tint;
	float n = fract(sin(dot(floor(UV * 40.0), vec2(12.9898, 78.233))) * 43758.5453);
	if (n < dissolve) { c.a = 0.0; }
	if (see_through > 0.5 && !IN_SHADOW_PASS) {
		float cam = focus;
		float near = 1.0 - smoothstep(cam - 2.9, cam - 0.9, -VERTEX.z);
		float middle = 1.0 - smoothstep(0.30, 0.52, distance(SCREEN_UV, vec2(0.5, 0.6)));
		float hide = max(near * middle, 1.0 - smoothstep(cam - 7.5, cam - 5.0, -VERTEX.z));
		float dots = fract(52.9829 * fract(dot(floor(FRAGCOORD.xy), vec2(0.0671, 0.00584))));
		if (dots < hide * 1.02) { c.a = 0.0; }
	}
	ALBEDO = mix(c.rgb, flash_color.rgb, flash);
	EMISSION = c.rgb * glow + flash_color.rgb * flash * 0.4;
	// Light the cut-out like a rounded body, not a card, whichever way it is flipped.
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 0.75, 0.65, 0.0)).xyz);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	ALPHA = c.a;
	ALPHA_SCISSOR_THRESHOLD = 0.42;
}
