shader_type spatial;
// Vertex coloured models. COLOR.a below 0.5 marks lamps that glow; between 0.5 and 0.8 marks glass.
render_mode diffuse_lambert_wrap, specular_schlick_ggx;
uniform float glow = 1.0;
uniform float flash = 0.0;
uniform vec3 flash_color : source_color = vec3(1.0);
uniform float grime = 0.0;
uniform vec3 rim_color : source_color = vec3(1.0, 0.95, 0.85);
uniform float matte = 0.0;                              // 1 for buildings: matte walls, real glass
uniform vec3 sky : source_color = vec3(0.74, 0.87, 1.0); // what the glass reflects
uniform float night = 0.0;                              // lit rooms show more at night
uniform float alarm = 0.0;                              // red alarm light behind the windows
varying float lamp;
varying float glass;
varying vec3 local;
varying float upright;
void vertex() {
	upright = 1.0 - step(0.5, abs(NORMAL.y));     // windows, not roof glass or solar panels
	lamp = step(COLOR.a, 0.5);
	glass = step(0.5, COLOR.a) * step(COLOR.a, 0.8);
	local = VERTEX;
}
void fragment() {
	vec3 c = mix(COLOR.rgb, vec3(dot(COLOR.rgb, vec3(0.33))) * 0.55, grime);
	c = mix(c, mix(c * 0.35, c, glow), lamp);
	c = max(mix(vec3(dot(c, vec3(0.299, 0.587, 0.114))), c, mix(1.14, 1.0, matte)), 0.0);
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	vec3 alb = mix(c, flash_color, flash * 0.75);
	vec3 em = c * lamp * glow * 0.9 + fres * rim_color * mix(0.24, 0.08, matte) + flash_color * flash * 0.35;
	float rough = mix(0.36, 0.8, matte);
	float spec = mix(0.55, 0.3, matte);
	if (glass > 0.5) {
		alb = c * 0.25;
		// some rooms are lit, some are not: a stable pattern per building
		vec3 cell = floor(local * vec3(9.0, 11.0, 9.0));
		float lit = step(0.42, fract(sin(dot(cell, vec3(12.9898, 78.233, 37.719))) * 43758.5453));
		vec3 rooms = vec3(1.0, 0.8, 0.5) * min(glow, 1.0) * (0.05 + (0.1 + 0.8 * lit) * night) * upright;
		em = mix(c * 0.32, sky, 0.34 + 0.5 * fres) * mix(0.72, 0.4, night) + rooms + vec3(1.0, 0.12, 0.08) * alarm + flash_color * flash * 0.25;
		rough = 0.07;
		spec = 0.9;
	}
	ALBEDO = alb;
	EMISSION = em;
	ROUGHNESS = rough;
	SPECULAR = spec;
}
