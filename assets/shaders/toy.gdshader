shader_type spatial;
// Vertex coloured toy plastic. COLOR.a below 0.5 marks windows and lamps that glow.
render_mode diffuse_lambert_wrap, specular_schlick_ggx;
uniform float glow = 1.0;
uniform float flash = 0.0;
uniform vec3 flash_color : source_color = vec3(1.0);
uniform float grime = 0.0;
uniform vec3 rim_color : source_color = vec3(1.0, 0.95, 0.85);
varying float lamp;
void vertex() { lamp = step(COLOR.a, 0.5); }
void fragment() {
	vec3 c = mix(COLOR.rgb, vec3(dot(COLOR.rgb, vec3(0.33))) * 0.55, grime);
	c = mix(c, mix(c * 0.35, c, glow), lamp);
	c = max(mix(vec3(dot(c, vec3(0.299, 0.587, 0.114))), c, 1.14), 0.0);   // candy-bright colours
	ALBEDO = mix(c, flash_color, flash * 0.75);
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION = c * lamp * glow * 0.9 + rim * rim_color * 0.24 + flash_color * flash * 0.35;
	ROUGHNESS = 0.36;
	SPECULAR = 0.55;
}
