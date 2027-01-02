shader_type sky;
render_mode use_half_res_pass;

uniform sampler2D resim : source_color, filter_linear, repeat_enable;
uniform sampler2D isik : filter_linear, repeat_enable;
uniform vec3 ufuk : source_color = vec3(0.7, 0.72, 0.75);
uniform vec3 yer : source_color = vec3(0.23, 0.16, 0.11);
uniform float guc = 1.0;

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
		COLOR = c * guc;
	}
}
