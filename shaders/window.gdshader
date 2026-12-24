shader_type canvas_item;
render_mode unshaded;
// What is seen through the glass: sky by hour, weather, seasonal trees. Everything is snapped to art pixels.
uniform vec3 sky_top : source_color = vec3(0.5, 0.65, 0.9);
uniform vec3 sky_low : source_color = vec3(0.8, 0.87, 0.95);
uniform vec3 tree_col : source_color = vec3(0.85, 0.9, 1.0);
uniform float night = 0.0;
uniform float clouds = 0.0;
uniform float rain = 0.0;
uniform float snow = 0.0;
uniform float fog = 0.0;
uniform float fireworks = 0.0;
uniform float t = 0.0;

float h1(float n) { return fract(sin(n * 91.345) * 47453.545); }
float h2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.545); }
float vn(vec2 p) {
	vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y);
}
void fragment() {
	float mask = texture(TEXTURE, UV).a;
	vec2 p = floor(UV / TEXTURE_PIXEL_SIZE);
	float y = p.y > 100.0 ? p.y - 150.0 : p.y;          // the low balcony window
	float v = clamp((y - 20.0) / 30.0, 0.0, 1.0);
	vec3 c = mix(sky_top, sky_low, floor(v * 8.0) / 8.0);
	float star = step(0.985, h2(p * 0.77)) * night * (1.0 - clouds) * (0.55 + 0.45 * sin(t * 2.0 + p.x));
	c += vec3(0.8, 0.82, 0.7) * star * step(v, 0.7);
	float cl = vn(vec2(p.x * 0.07 + t * 0.12, y * 0.2)) * 0.7 + vn(vec2(p.x * 0.19 + t * 0.2, y * 0.4)) * 0.3;
	vec3 cc = mix(vec3(0.95, 0.96, 1.0), vec3(0.16, 0.17, 0.28), night);
	cc = mix(cc, cc * 0.72, max(rain, snow * 0.15));
	c = mix(c, cc, smoothstep(0.62 - clouds * 0.5, 0.72 - clouds * 0.42, cl) * (0.35 + 0.6 * clouds));
	// a row of trees below
	float top = 41.0 - 6.0 * vn(vec2(p.x * 0.11, 3.0)) - 3.0 * vn(vec2(p.x * 0.45, 9.0));
	if (y > top) {
		vec3 tc = tree_col * (0.78 + 0.3 * step(0.5, h2(floor(p * 0.5))));
		c = mix(tc, tc * vec3(0.2, 0.22, 0.38), night);
		float lit = step(0.985, h2(floor(p / vec2(2.0, 2.0)) + 5.0));
		c += vec3(0.9, 0.65, 0.3) * lit * night;
	}
	c = mix(c, mix(vec3(0.84, 0.87, 0.9), vec3(0.2, 0.21, 0.3), night), fog * 0.75);
	float col = floor(p.x + floor(p.y * 0.25));
	float drop = step(0.90, fract(h1(col) + t * (1.6 + h1(col + 4.0)) - p.y * 0.05)) * step(0.45, h1(col + 9.0));
	c = mix(c, mix(vec3(0.75, 0.84, 0.95), vec3(0.4, 0.46, 0.62), night), drop * rain * 0.6);
	for (int i = 0; i < 3; i++) {
		float fi = float(i);
		vec2 q = vec2(p.x + floor(3.0 * sin(t * 0.7 + fi * 2.0 + floor(p.y / 7.0))), p.y - floor(t * (7.0 + 4.0 * fi)));
		c = mix(c, vec3(1.0) * mix(1.0, 0.72, night), step(0.965, h2(q + fi * 37.0)) * snow);
	}
	for (int i = 0; i < 4; i++) {
		float fi = float(i); float k = floor(t * 0.7 + fi * 0.27); float ph = fract(t * 0.7 + fi * 0.27);
		vec2 o = vec2(300.0 + 330.0 * h1(k * 3.1 + fi) * (i == 0 ? 0.1 : 1.0) - (i == 1 ? 180.0 : 0.0), 24.0 + 12.0 * h1(k + fi * 7.0));
		vec2 d = p - o; float r = length(d); float a = atan(d.y, d.x);
		float ray = step(0.55, fract(a * 1.9099 + h1(k)));
		c += (0.5 + 0.5 * cos(vec3(0.0, 2.1, 4.2) + h1(k + fi) * 6.28)) * fireworks * (1.0 - ph) * ray * step(abs(r - ph * 13.0), 1.2);
	}
	COLOR = vec4(c, mask);
}
