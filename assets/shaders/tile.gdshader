shader_type spatial;
render_mode diffuse_lambert_wrap, specular_disabled;
// Hex ground. INSTANCE_CUSTOM: x = burnt, y = wet, z = sand tint
varying vec3 cus;
varying float top;
void vertex() { cus = INSTANCE_CUSTOM.xyz; top = NORMAL.y; }
void fragment() {
	vec3 c = COLOR.rgb;
	c = mix(c, vec3(0.16, 0.12, 0.13), cus.x * 0.75);
	c = mix(c, c * vec3(0.55, 0.7, 0.85), cus.y);
	c = mix(c, vec3(0.93, 0.74, 0.42), cus.z);
	ALBEDO = max(mix(vec3(dot(c, vec3(0.299, 0.587, 0.114))), c, 1.08), 0.0);
	ROUGHNESS = 0.95;
}
