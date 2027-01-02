shader_type spatial;
render_mode unshaded;
// Uzaydan gezegen: kara/okyanus, bulut, açılan yarıklar, yayılan kül, sararan gök.
uniform sampler2D doku : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D yarik : filter_linear_mipmap, repeat_enable;
uniform vec3 gunes = vec3(0.6, 0.3, 0.7);
uniform vec2 odak = vec2(-32.0, 18.0);
uniform float acilma = 0.0;
uniform float kul = 0.0;
uniform float sari = 0.0;
uniform float sure = 0.0;
varying vec3 yerel;
varying vec3 dn;

float h(vec3 p) { p = fract(p * 0.3183099 + 0.1); p *= 17.0; return fract(p.x * p.y * p.z * (p.x + p.y + p.z)); }
float g(vec3 x) {
	vec3 i = floor(x); vec3 f = fract(x); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h(i), h(i + vec3(1,0,0)), f.x), mix(h(i + vec3(0,1,0)), h(i + vec3(1,1,0)), f.x), f.y),
		mix(mix(h(i + vec3(0,0,1)), h(i + vec3(1,0,1)), f.x), mix(h(i + vec3(0,1,1)), h(i + vec3(1,1,1)), f.x), f.y), f.z);
}
float fbm(vec3 p) { float a = 0.5; float s = 0.0; for (int i = 0; i < 5; i++) { s += a * g(p); p = p * 2.07 + 1.3; a *= 0.5; } return s; }
vec3 don(vec3 p, float a) { float c = cos(a); float s = sin(a); return vec3(c * p.x + s * p.z, p.y, c * p.z - s * p.x); }

void vertex() {
	yerel = VERTEX;
	dn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 p = normalize(yerel);
	vec3 n = normalize(dn);
	vec2 ll = vec2(atan(-p.z, p.x), asin(clamp(p.y, -1.0, 1.0)));
	vec2 uv = vec2(ll.x / TAU + 0.5, 0.5 - ll.y / PI);
	vec3 yer = texture(doku, uv).rgb;
	vec3 s = normalize(gunes);
	float nl = dot(n, s);
	float gun = smoothstep(-0.12, 0.55, nl);
	vec3 bak = normalize(CAMERA_POSITION_WORLD - (MODEL_MATRIX * vec4(yerel, 1.0)).xyz);

	// yarıklar ve çevresindeki taze bazalt
	vec2 egri = vec2(fbm(p * 24.0) - 0.5, fbm(p * 24.0 + 4.0) - 0.5) * 0.022 + vec2(fbm(p * 80.0 + 2.0) - 0.5, fbm(p * 80.0 + 8.0) - 0.5) * 0.007;
	vec3 y = texture(yarik, uv + egri).rgb;
	y.b = texture(yarik, uv + egri * 2.2).b;
	float kir = fbm(p * 90.0);
	float ac = smoothstep(y.g - 0.02, y.g + 0.16, acilma) * step(0.001, acilma);
	float kopuk = smoothstep(0.3, 0.62, fbm(p * 38.0 + 3.0));
	float cizgi = smoothstep(0.22, 0.9, y.r + (kir - 0.5) * 0.9) * ac * (0.25 + 0.75 * kopuk);
	float hale = y.b * ac;
	yer = mix(yer, vec3(0.012, 0.008, 0.007), clamp(hale * (0.4 + fbm(p * 34.0) * 1.1), 0.0, 0.92));

	// güneş parıltısı yalnız denizde
	float deniz = smoothstep(0.005, 0.03, yer.b - yer.r);
	float parla = pow(max(dot(reflect(-s, n), bak), 0.0), 40.0) * deniz * 0.35;

	// bulutlar: kıvrımlı, yavaş dönen
	vec3 q = don(p, sure * 0.006);
	vec3 b_k = vec3(fbm(q * 3.0), fbm(q * 3.0 + 5.2), fbm(q * 3.0 + 9.7)) - 0.5;
	float bulut = smoothstep(0.53, 0.76, fbm(q * vec3(4.0, 7.5, 4.0) + b_k * 3.4)) * (0.75 + 0.25 * fbm(q * 31.0));
	float golge = smoothstep(0.53, 0.76, fbm(don(q + s * 0.012, 0.0) * vec3(4.0, 7.5, 4.0) + b_k * 3.4));

	yer = mix(vec3(dot(yer, vec3(0.3, 0.6, 0.1))), yer, 1.12);
	vec3 renk = yer * (0.008 + gun * 0.78) * (1.0 - golge * 0.35) + vec3(1.0, 0.85, 0.6) * parla * gun;
	renk = mix(renk, vec3(0.75, 0.77, 0.8) * (0.006 + gun * 0.78), bulut * 0.82);

	float puls = 0.8 + 0.35 * sin(sure * 2.3 + kir * 22.0) * sin(sure * 1.1 + p.y * 60.0);
	vec3 isik = vec3(1.0, 0.17, 0.012) * cizgi * 2.6 * puls + vec3(1.0, 0.55, 0.1) * pow(cizgi, 3.0) * 1.6 * kopuk;
	// yarıklardan taşan lav gölleri
	float gol = smoothstep(0.6, 0.74, fbm(p * 46.0 + 7.0)) * smoothstep(0.35, 0.9, hale);
	isik += vec3(1.0, 0.2, 0.015) * gol * 1.5 * puls;
	isik += vec3(0.5, 0.07, 0.008) * hale * hale * (0.5 + 0.8 * fbm(p * 55.0 + vec3(0.0, sure * 0.12, 0.0)));
	renk += isik * (1.0 - bulut * 0.65);

	// kül ve gaz: rüzgârla doğu-batı boyunca daha hızlı yayılır
	float dl = mod(degrees(ll.x) - odak.x + 540.0, 360.0) - 180.0;
	vec3 w = don(p, -sure * 0.018);
	vec3 k_k = vec3(fbm(w * 4.0 + 2.0), fbm(w * 4.0 + 7.0), fbm(w * 4.0 + 11.0)) - 0.5;
	float tuy = fbm(w * vec3(2.4, 7.0, 2.4) + k_k * 3.2);
	float ince = fbm(w * 19.0 + k_k * 6.0);
	float uzak = length(vec2(dl * 0.42, degrees(ll.y) - odak.y)) / 46.0 + (fbm(p * 3.5 + k_k * 2.0) - 0.5) * 1.9;
	float yay = kul * 3.1;
	float ka = smoothstep(yay, yay - 1.1, uzak) * smoothstep(0.0, 0.12, kul);
	ka *= smoothstep(0.34, 0.62, tuy + (ince - 0.5) * 0.35 + kul * 0.05);
	// kaynağa yakın koyu ve yoğun, uzaklaştıkça ince ve kahverengi
	vec3 kren = mix(vec3(0.028, 0.021, 0.018), vec3(0.17, 0.125, 0.085), smoothstep(0.1, 1.6, uzak + (ince - 0.5) * 1.4));
	kren *= 0.65 + 0.9 * ince;
	vec3 alttan = vec3(0.5, 0.08, 0.005) * hale * hale * (1.0 - ka * 0.6);
	renk = mix(renk, kren * (0.05 + gun * 1.25) + alttan * ka, clamp(ka * 1.15, 0.0, 0.94));

	renk = mix(renk, renk * vec3(1.0, 0.76, 0.42) + vec3(0.05, 0.033, 0.006) * gun, sari);
	float kenar = pow(1.0 - clamp(dot(n, bak), 0.0, 1.0), 2.6);
	vec3 hava = mix(vec3(0.17, 0.42, 0.95), vec3(0.85, 0.58, 0.18), sari);
	renk += hava * kenar * smoothstep(-0.2, 0.5, nl) * 0.65;
	ALBEDO = renk;
}
