shader_type spatial;
render_mode blend_mix, cull_back, specular_schlick_ggx, depth_draw_opaque;
uniform vec4 deep : source_color = vec4(0.07, 0.42, 0.72, 0.82);
uniform vec4 foam : source_color = vec4(0.75, 0.96, 1.0, 0.95);
uniform float rough = 0.0;
varying vec3 wp;
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.y += (sin(wp.x * 1.3 + TIME * 1.7) + cos(wp.z * 1.1 + TIME * 1.3)) * (0.03 + rough * 0.05);
}
void fragment() {
	float a = sin(wp.x * 2.1 + sin(wp.z * 1.7 + TIME) * 1.2 + TIME * 0.8);
	float b = sin(wp.z * 2.6 - sin(wp.x * 1.3 - TIME * 0.7) * 1.4);
	float f = smoothstep(1.45, 1.75, a + b);
	vec4 c = mix(deep, foam, f * 0.8);
	ALBEDO = c.rgb;
	ALPHA = c.a;
	ROUGHNESS = 0.15;
	EMISSION = c.rgb * 0.18;
}
