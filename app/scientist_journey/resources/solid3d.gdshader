shader_type spatial;
// Parts of solid models (bot, monsters, crystals, table). Shared effects live on the material;
// each part has its own colour, gloss and light.
uniform sampler2D tex : source_color, filter_linear_mipmap, repeat_enable;
uniform float use_tex = 0.0;
uniform vec4 tint : source_color = vec4(1.0);
uniform float glow = 0.0;
uniform float flash : hint_range(0.0, 1.0) = 0.0;
uniform vec4 flash_color : source_color = vec4(1.0);
uniform float dissolve : hint_range(0.0, 1.0) = 0.0;
uniform vec4 rim_color : source_color = vec4(1.0, 0.97, 0.9, 1.0);
uniform float rim = 0.1;
uniform float puff = 0.0;
instance uniform vec4 part_color = vec4(1.0);  // already linear
instance uniform float shine = 0.15;
instance uniform float light = 0.0;

void vertex() {
	VERTEX += NORMAL * puff * sin(TIME * 2.4 + NODE_POSITION_WORLD.x * 9.0 + VERTEX.y * 14.0);
}

void fragment() {
	vec3 c = part_color.rgb * mix(vec3(1.0), texture(tex, UV).rgb * 1.5, use_tex) * tint.rgb;
	float n = fract(sin(dot(floor(FRAGCOORD.xy * 0.34), vec2(12.9898, 78.233))) * 43758.5453);
	if (n < dissolve) { discard; }
	float edge = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 2.5);
	ALBEDO = mix(c, flash_color.rgb, flash);
	EMISSION = c * (light + glow) + rim_color.rgb * edge * rim + flash_color.rgb * flash * 0.4;
	ROUGHNESS = 1.0 - shine;
	SPECULAR = shine;
}
