shader_type spatial;
render_mode blend_mix, cull_disabled, specular_disabled;
// Yer yarığı: kömürleşmiş dudaklar, çatlamış koyu kabuk, derinde kopuk kopuk akan lav.

float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float g(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 p) { return g(p) * 0.55 + g(p * 2.3 + 5.0) * 0.3 + g(p * 5.1 + 9.0) * 0.15; }

void fragment() {
	vec3 w = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 bak = normalize(CAMERA_POSITION_WORLD - w);
	vec2 p = w.xz;
	// derinlik hissi: lav yüzeyin altındaymış gibi bakışa göre kayar
	vec2 der = p - bak.xz / max(bak.y, 0.35) * 0.09;
	float n = fbm(p * 2.6) - 0.5;
	float n2 = fbm(p * 9.0 + 3.0) - 0.5;
	float u = abs(UV.x) + n * 0.75 + n2 * 0.28;
	float uc = abs(UV.x) + (fbm(der * 2.6) - 0.5) * 0.75 + (fbm(der * 9.0 + 3.0) - 0.5) * 0.3;
	float uc_son = uc + (1.0 - UV2.x) * 0.55;
	float ic = 1.0 - smoothstep(0.08, 0.36, uc_son);
	// akışta yüzen kabuk parçaları
	float levha = smoothstep(0.44, 0.62, fbm(der * 6.5 + vec2(TIME * 0.22, -TIME * 0.15)));
	float nabiz = 0.82 + 0.18 * sin(TIME * 2.1 + p.x * 1.7 + p.y * 1.3);
	vec3 kor = mix(vec3(0.5, 0.018, 0.0), vec3(1.0, 0.24, 0.008), ic);
	kor = mix(kor, vec3(1.0, 0.62, 0.12), smoothstep(0.8, 1.0, ic) * (1.0 - levha));
	// kabuktaki ince kızıl damarlar
	float damar = (1.0 - smoothstep(0.0, 0.06, abs(fbm(p * 7.0) - 0.5))) * (1.0 - smoothstep(0.25, 0.7, u));
	ALBEDO = mix(vec3(0.012, 0.01, 0.009), vec3(0.09, 0.065, 0.05), smoothstep(0.35, 0.9, u)) * (1.0 + n2 * 1.2);
	EMISSION = kor * ic * nabiz * (1.0 - levha * 0.9) * 2.6 + vec3(0.6, 0.04, 0.0) * damar * UV2.x * nabiz;
	NORMAL_MAP = vec3(0.5 + n2 * 0.7, 0.5 + n * 0.7, 1.0);
	ROUGHNESS = 0.95;
	ALPHA = (1.0 - smoothstep(0.62, 1.0, u)) * smoothstep(0.0, 0.18, UV2.x);
}
