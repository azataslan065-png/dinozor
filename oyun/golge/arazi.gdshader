shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform sampler2D yuk : filter_nearest, repeat_disable;
uniform sampler2D suy : filter_nearest, repeat_disable;
uniform sampler2D egimler : filter_linear_mipmap, repeat_disable;
uniform sampler2D kontrol : filter_linear, repeat_disable;
uniform sampler2DArray renkler : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray normaller : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D gurultu : filter_linear_mipmap, repeat_enable;
uniform float olcek[5];
uniform vec3 bolge_ton = vec3(1.0);
global uniform float kul;

varying vec3 dp;

float yukseklik(vec2 p) {
	ivec2 i = ivec2(clamp(p + 511.5, vec2(0.0), vec2(1023.0)));
	return texelFetch(yuk, i, 0).r;
}

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float etek = VERTEX.y;
	w.xz = clamp(w.xz, vec2(-511.5), vec2(511.5));
	VERTEX.xz = w.xz - MODEL_MATRIX[3].xz;
	VERTEX.y = yukseklik(w.xz) + etek * 2.5;
	dp = vec3(w.x, VERTEX.y, w.z);
}

void fragment() {
	vec2 p = dp.xz;
	vec2 uv = (p + 512.0) / 1024.0;
	vec3 N = normalize(texture(egimler, uv).xyz * 2.0 - 1.0);
	vec4 k = texture(kontrol, uv);
	float n1 = texture(gurultu, p * 0.011).r;
	float n2 = texture(gurultu, p * 0.083 + 0.37).r;
	float dik = 1.0 - N.y;
	float w[5];
	w[0] = k.r; w[1] = k.g; w[2] = k.b; w[3] = k.a;
	w[4] = clamp(1.0 - k.r - k.g - k.b - k.a, 0.0, 1.0) + smoothstep(0.16, 0.38, dik + (n2 - 0.5) * 0.18) * 2.5;
	float uz = length(VERTEX);
	float uzak = smoothstep(18.0, 90.0, uz);

	vec3 c = vec3(0.0);
	vec3 nt = vec3(0.0);
	float r = 0.0;
	float ao = 0.0;
	float T = 0.0001;
	vec2 dx = dFdx(p);
	vec2 dy = dFdy(p);
	vec2 yan = abs(N.x) > abs(N.z) ? vec2(dp.z, -dp.y) : vec2(dp.x, -dp.y);
	vec2 yx = dFdx(yan);
	vec2 yy = dFdy(yan);
	for (int a = 0; a < 5; a++) {
		if (w[a] < 0.03) continue;
		bool kaya = a == 4 && dik > 0.18;
		float s = 1.0 / olcek[a];
		vec2 u = (kaya ? yan : p) * s;
		vec2 gx = (kaya ? yx : dx) * s;
		vec2 gy = (kaya ? yy : dy) * s;
		vec4 x = textureGrad(renkler, vec3(u, float(a)), gx, gy);
		vec4 m = textureGrad(normaller, vec3(u, float(a)), gx, gy);
		// ikinci, büyük ölçek: uzakta doku tekrarı görünmesin
		vec4 x2 = textureGrad(renkler, vec3(u.yx * 0.23 + 0.41, float(a)), gx.yx * 0.23, gy.yx * 0.23);
		float kar = clamp(smoothstep(0.35, 0.65, n2) * 0.45 + uzak * 0.5, 0.0, 0.85);
		x.rgb = mix(x.rgb, x2.rgb, kar);
		float e = w[a] * (0.3 + x.a);
		e = e * e * e * e;
		c += x.rgb * e;
		nt += vec3(m.xy * 2.0 - 1.0, 0.0) * e;
		r += m.b * e;
		ao += m.a * e;
		T += e;
	}
	c /= T; nt /= T; r /= T; ao /= T;
	// burnunun dibindeki toprak: daha sık ikinci katman
	float yakin = 1.0 - smoothstep(3.0, 14.0, uz);
	if (yakin > 0.0) {
		vec2 u = p * 2.3 + 0.17;
		vec4 x = textureGrad(renkler, vec3(u, 1.0), dx * 2.3, dy * 2.3);
		vec4 m = textureGrad(normaller, vec3(u, 1.0), dx * 2.3, dy * 2.3);
		c *= mix(1.0, clamp(dot(x.rgb, vec3(0.3, 0.55, 0.15)) * 7.0, 0.55, 1.6), yakin * 0.55);
		nt += vec3(m.xy * 2.0 - 1.0, 0.0) * yakin * 0.8;
	}
	c = mix(vec3(dot(c, vec3(0.3, 0.55, 0.15))), c, 0.64);
	// kuru dal ve yaprak döküntüsü benekleri: düz kızıl yüzey kırılsın
	float dok = smoothstep(0.50, 0.72, texture(gurultu, p * 0.061 + 0.13).r) * (1.0 - uzak * 0.5);
	c = mix(c, c * vec3(0.55, 0.62, 0.50), dok * 0.7);
	c *= 0.80 + 0.42 * n1;
	c *= mix(vec3(1.0), vec3(1.07, 0.99, 0.90), smoothstep(0.4, 0.75, texture(gurultu, p * 0.0031 + 0.7).r));
	// uzakta, çizilmeyen küçük bitkilerin toplu rengi
	float ortu = smoothstep(45.0, 160.0, uz) * clamp(k.a * 1.6, 0.0, 1.0) * smoothstep(0.35, 0.6, texture(gurultu, p * 0.047).r + k.a * 0.2);
	c = mix(c, vec3(0.055, 0.085, 0.028) * (0.7 + n2 * 0.8), ortu * 0.75);
	// ıslaklık: su kıyısı
	float sy = texelFetch(suy, ivec2(clamp(p + 512.0, vec2(0.0), vec2(1023.0))), 0).r;
	float islak = sy > -40.0 ? 1.0 - smoothstep(0.02, 0.55, dp.y - sy + (n2 - 0.5) * 0.35) : 0.0;
	c *= mix(1.0, 0.45, islak);
	r = mix(r, 0.55, islak);
	r = max(r, mix(0.84, 0.55, islak));   // kuru çamur cam gibi parlamaz
	float alt = sy > -40.0 ? clamp((sy - dp.y) * 0.6, 0.0, 1.0) : 0.0;
	c = mix(c, c * vec3(0.5, 0.62, 0.45), alt);

	float nk = (1.0 - uzak * 0.7) * (1.0 - islak * 0.7);
	vec3 tn = normalize(N + vec3(nt.x, 0.0, -nt.y) * 1.25 * nk);
	NORMAL = normalize((VIEW_MATRIX * vec4(tn, 0.0)).xyz);
	float leke = texture(gurultu, p * 0.027 + 0.71).r;
	float nem = texture(gurultu, p * 0.0061 + 0.19).r;
	c *= mix(0.74, 1.22, smoothstep(0.3, 0.7, leke));
	c = mix(c, c * vec3(1.18, 1.12, 0.92), smoothstep(0.5, 0.72, nem));
	ALBEDO = c * mix(1.0, ao, 0.4) * bolge_ton;
	// kül örtüsü: düz yerlerde birikir, çukurlarda yamalı
	float ku = clamp(kul * 1.35 - (1.0 - smoothstep(0.25, 0.75, leke * 0.6 + n2 * 0.4)) * 0.6 - dik * 1.5, 0.0, 0.92) * (1.0 - islak);
	ALBEDO = mix(ALBEDO, vec3(0.135, 0.115, 0.098) * (0.75 + n2 * 0.5) * mix(1.0, ao, 0.6), ku);
	ROUGHNESS = clamp(mix(r, 0.97, ku), 0.08, 1.0);
	SPECULAR = 0.35;
	AO = mix(1.0, ao, 0.7);
	AO_LIGHT_AFFECT = 0.25;
}
