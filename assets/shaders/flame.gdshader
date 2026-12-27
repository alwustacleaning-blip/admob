shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
varying float h;
void vertex() {
	h = VERTEX.y;
	float s = float(INSTANCE_ID) * 1.7;
	VERTEX.x += sin(TIME * 9.0 + s + VERTEX.y * 4.0) * 0.12 * h;
	VERTEX.z += cos(TIME * 7.0 + s + VERTEX.y * 3.0) * 0.09 * h;
	VERTEX.y *= 0.88 + 0.16 * sin(TIME * 13.0 + s + VERTEX.x * 9.0);
}
void fragment() {
	ALBEDO = mix(vec3(1.0, 0.86, 0.36), vec3(1.0, 0.30, 0.13), smoothstep(0.1, 1.0, h));
}
