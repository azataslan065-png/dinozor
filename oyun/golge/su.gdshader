shader_type spatial;
render_mode cull_disabled, depth_draw_always, specular_schlick_ggx, ambient_light_disabled;

uniform sampler2D dalga : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D derinlik_dokusu : hint_depth_texture, filter_nearest;
uniform sampler2D ekran : hint_screen_texture, filter_linear;
uniform sampler2D gok : source_color, filter_linear, repeat_enable;

varying vec3 dp;

void vertex() {
	dp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.y += sin(dp.x * 0.9 + TIME * 1.3) * 0.006 + sin(dp.z * 1.3 - TIME * 1.1) * 0.006;
}

void fragment() {
	vec2 p = dp.xz;
	vec3 a = texture(dalga, p * 0.11 + vec2(TIME * 0.021, TIME * 0.013)).rgb * 2.0 - 1.0;
	vec3 b = texture(dalga, p * 0.37 + vec2(-TIME * 0.033, TIME * 0.027)).rgb * 2.0 - 1.0;
	vec2 e = (a.xy + b.xy * 0.6) * 0.2;
	vec3 n = normalize(vec3(e.x, 1.0, e.y));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);

	float zd = textureLod(derinlik_dokusu, SCREEN_UV, 0.0).r;
	vec4 g = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, zd, 1.0);
	float arka = -g.z / g.w;
	float kalin = max(arka + VERTEX.z, 0.0);
	vec2 uv = SCREEN_UV + e * clamp(kalin, 0.0, 1.0) * 0.06;
	float zd2 = textureLod(derinlik_dokusu, uv, 0.0).r;
	vec4 g2 = INV_PROJECTION_MATRIX * vec4(uv * 2.0 - 1.0, zd2, 1.0);
	if (-g2.z / g2.w < -VERTEX.z) {
		uv = SCREEN_UV;
	}
	vec3 dip = textureLod(ekran, uv, 0.0).rgb;
	float yut = 1.0 - exp(-kalin * 1.5);
	vec3 bulanik = vec3(0.16, 0.105, 0.055);
	float kiyi = smoothstep(0.0, 0.12, kalin);
	float kopuk = (1.0 - smoothstep(0.0, 0.09, kalin)) * smoothstep(0.1, 0.5, abs(a.x + b.y));

	ALBEDO = mix(bulanik * yut, vec3(0.75, 0.7, 0.62), kopuk * 0.5);
	// ucuz yansıma: ufka yakın yönlerde karşı kıyının ağaç silueti, üstünde gök
	vec3 bak = normalize((INV_VIEW_MATRIX * vec4(-VIEW, 0.0)).xyz);
	vec3 r = reflect(bak, n);
	float el = asin(clamp(r.y, 0.0, 1.0));
	float az = atan(r.z, r.x);
	vec3 gr = textureLod(gok, vec2(az / (2.0 * PI) + 0.5, clamp((0.5 - el / PI) * 2048.0 / 1056.0, 0.0, 0.999)), 0.0).rgb;
	float sil = 0.10 + 0.07 * sin(az * 23.0) * sin(az * 57.0 + 1.7) + 0.035 * sin(az * 173.0);
	vec3 yan_r = mix(gr, vec3(0.018, 0.03, 0.012), 1.0 - smoothstep(sil - 0.02, sil + 0.015, el));
	float fr = 0.03 + 0.97 * pow(1.0 - max(dot(-bak, n), 0.0), 5.0);
	EMISSION = dip * vec3(0.86, 0.9, 0.82) * (1.0 - yut * 0.92) * (1.0 - fr) + yan_r * fr * 0.9;
	ROUGHNESS = 0.12;
	SPECULAR = 0.08;
	ALPHA = kiyi;
}
