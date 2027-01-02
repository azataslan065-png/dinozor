shader_type sky;
render_mode use_half_res_pass;

uniform sampler2D resim : source_color, filter_linear, repeat_enable;
uniform sampler2D isik : filter_linear, repeat_enable;
uniform vec3 ufuk : source_color = vec3(0.7, 0.72, 0.75);
uniform vec3 yer : source_color = vec3(0.23, 0.16, 0.11);
uniform float guc = 1.0;
uniform float kor = 0.0;

float gh(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}
float gn(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(gh(i), gh(i + vec2(1, 0)), f.x), mix(gh(i + vec2(0, 1)), gh(i + vec2(1, 1)), f.x), f.y);
}
// uzaktaki yanardağ: ufukta kor ve yükselen kül sütunu
vec3 yanardag(vec3 c, vec3 d, float el, float t) {
	float az = atan(d.z, d.x);
	float f = atan(sin(az - 2.6), cos(az - 2.6));
	vec2 q = vec2(f * 5.0, el * 7.0 - t * 0.05);
	float n = gn(q * 1.3) * 0.6 + gn(q * 3.1) * 0.3 + gn(q * 7.0) * 0.1;
	float en = 0.07 + max(el, 0.0) * 0.55 + (n - 0.5) * 0.22;
	float sutun = (1.0 - smoothstep(en * 0.5, en * 1.6, abs(f - el * 0.35 + (n - 0.5) * 0.12))) * smoothstep(-0.01, 0.03, el) * (1.0 - smoothstep(0.65, 1.1, el));
	vec3 duman = mix(vec3(0.07, 0.05, 0.045), vec3(0.23, 0.18, 0.16), n * n * 1.5);
	duman += vec3(1.2, 0.35, 0.05) * exp(-max(el, 0.0) * 13.0) * (0.5 + n);
	c = mix(c, duman, sutun * clamp(kor * 2.2, 0.0, 0.95));
	c += vec3(1.0, 0.28, 0.04) * kor * exp(-abs(el) * 16.0) * exp(-f * f * 2.5) * 0.9;
	return c;
}

void sky() {
	vec3 d = EYEDIR;
	float el = asin(clamp(d.y, -1.0, 1.0));
	float u = atan(d.z, d.x) / (2.0 * PI) + 0.5;
	if (AT_CUBEMAP_PASS) {
		// yansıma ve ortam ışığı: yüksek dinamik aralıklı küçük gök
		vec3 c = texture(isik, vec2(u, clamp(0.5 - el / PI, 0.0, 0.5) * 2.0)).rgb;
		c = mix(c, yer * 1.6, smoothstep(0.02, -0.12, d.y));
		COLOR = c * guc;
	} else {
		float v = (0.5 - el / PI) * 2048.0 / 1056.0;
		vec3 c = textureLod(resim, vec2(u, clamp(v, 0.001, 0.999)), 0.0).rgb;
		c = mix(c, ufuk, smoothstep(0.07, -0.005, d.y));
		c = mix(c, yer, smoothstep(-0.02, -0.25, d.y));
		// güneş diski parlasın
		if (LIGHT0_ENABLED) {
			float a = max(dot(d, LIGHT0_DIRECTION), 0.0);
			c += LIGHT0_COLOR * (pow(a, 2500.0) * 8.0 + pow(a, 60.0) * 0.12) * step(0.0, d.y);
		}
		if (kor > 0.01) {
			c = mix(c, c * vec3(0.72, 0.58, 0.5), kor * 0.7);
			c = yanardag(c, d, el, TIME);
		}
		COLOR = c * guc;
	}
}
