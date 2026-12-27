shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled;
// Every ground marker in one draw call. INSTANCE_CUSTOM: x = kind, y = progress 0..1, z = angle
varying vec3 cus;
varying vec4 col;
varying vec2 p;
void vertex() { cus = INSTANCE_CUSTOM.xyz; col = COLOR; p = VERTEX.xz; }
float hexd(vec2 q) { q = abs(q); return max(q.x, q.x * 0.5 + q.y * 0.866); }
void fragment() {
	float d = hexd(p) / 0.866;
	float a = 0.0;
	float k = cus.x;
	float edge = smoothstep(0.80, 0.86, d) * step(d, 0.98);
	if (k < 0.5) {            // meteor: ring closing on a target
		float r = length(p);
		float ring = 1.15 - cus.y * 0.95;
		a = smoothstep(0.08, 0.03, abs(r - ring)) + smoothstep(0.05, 0.02, abs(r - 0.2)) + edge * 0.8 + 0.28 * (0.6 + 0.4 * sin(TIME * (6.0 + cus.y * 16.0)));
	} else if (k < 1.5) {     // quake: jagged crack
		float c = cos(cus.z), s = sin(cus.z);
		vec2 q = vec2(c * p.x - s * p.y, s * p.x + c * p.y);
		float z = abs(q.y - 0.16 * (abs(fract(q.x * 1.6) - 0.5) * 4.0 - 1.0));
		a = smoothstep(0.05 + cus.y * 0.1, 0.02 + cus.y * 0.07, z) + 0.30 * (0.55 + 0.45 * sin(TIME * (5.0 + cus.y * 18.0))) + edge * 0.5;
	} else if (k < 2.5) {     // lightning
		float r = length(p);
		a = smoothstep(0.09, 0.03, abs(r - (1.0 - cus.y * 0.7))) + step(0.55, fract(atan(p.y, p.x) * 1.273 + TIME * 1.5)) * smoothstep(0.1, 0.05, abs(r - 0.72)) + 0.22 + edge * 0.4;
	} else if (k < 3.5) {     // wind lane chevrons
		float c = cos(cus.z), s = sin(cus.z);
		vec2 q = vec2(c * p.x - s * p.y, s * p.x + c * p.y);
		float v = fract(q.x * 1.1 + abs(q.y) * 0.9 - TIME * (1.6 + cus.y * 3.0));
		a = smoothstep(0.32, 0.26, v) * 0.85 + 0.15;
	} else {                  // hover highlight
		a = edge + 0.25;
	}
	ALBEDO = col.rgb;
	ALPHA = clamp(a, 0.0, 1.0) * col.a * step(d, 0.99);
}
