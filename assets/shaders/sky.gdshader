shader_type spatial;
render_mode unshaded, depth_draw_never, shadows_disabled, fog_disabled;
uniform vec3 top : source_color = vec3(0.35, 0.65, 1.0);
uniform vec3 bottom : source_color = vec3(1.0, 0.85, 0.7);
uniform float clouds = 0.5;
uniform float stars = 0.0;
uniform float dim = 0.0;
float h(vec2 p) { return fract(sin(dot(p, vec2(12.98, 78.23))) * 43758.5); }
float n(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1.0, 0.0)), f.x), mix(h(i + vec2(0.0, 1.0)), h(i + vec2(1.0)), f.x), f.y); }
void fragment() {
	vec2 u = vec2(SCREEN_UV.x, SCREEN_UV.y);
	vec3 c = mix(top, bottom, smoothstep(0.05, 0.9, u.y));
	vec2 q = vec2(u.x * 2.0 + TIME * 0.02, u.y * 5.0);
	float v = n(q) * 0.65 + n(q * 2.3 + 4.0) * 0.35;
	c = mix(c, vec3(1.0), smoothstep(0.56, 0.62, v) * clouds * 0.42);
	vec2 g = u * vec2(34.0, 60.0);
	float s = h(floor(g));
	c += step(0.965, s) * smoothstep(0.22, 0.0, length(fract(g) - 0.5)) * stars * (0.6 + 0.4 * sin(TIME * 2.0 + s * 90.0));
	ALBEDO = mix(c, c * vec3(0.38, 0.36, 0.55), dim);
}
