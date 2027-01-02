shader_type canvas_item;
// son işleme: kamera dönüşüne bağlı hareket bulanıklığı, renk ayarı, köşe kararması, ince gren

uniform sampler2D ekran : hint_screen_texture, filter_linear;
uniform mat3 fark = mat3(1.0);
uniform vec2 tan_yari = vec2(1.0, 0.6);
uniform float guc = 0.0;

void fragment() {
	vec2 uv = SCREEN_UV;
	vec3 c = textureLod(ekran, uv, 0.0).rgb;
	if (guc > 0.001) {
		vec3 d = vec3((uv.x * 2.0 - 1.0) * tan_yari.x, (1.0 - uv.y * 2.0) * tan_yari.y, -1.0);
		vec3 e = fark * d;
		vec2 onceki = vec2(e.x / -e.z / tan_yari.x * 0.5 + 0.5, 0.5 - e.y / -e.z / tan_yari.y * 0.5);
		vec2 v = (uv - onceki) * guc;
		float u = length(v);
		if (u > 0.045) {
			v *= 0.045 / u;
		}
		if (u > 0.0015) {
			float r = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
			vec3 t = vec3(0.0);
			for (int i = 0; i < 7; i++) {
				t += textureLod(ekran, uv + v * ((float(i) + r) / 7.0 - 0.5), 0.0).rgb;
			}
			c = t / 7.0;
		}
	}
	// hafif keskinlik
	vec2 p = SCREEN_PIXEL_SIZE;
	if (guc <= 0.001 || length(fark[2].xy) < 0.002) {
		vec3 k = textureLod(ekran, uv + vec2(p.x, 0), 0.0).rgb + textureLod(ekran, uv - vec2(p.x, 0), 0.0).rgb + textureLod(ekran, uv + vec2(0, p.y), 0.0).rgb + textureLod(ekran, uv - vec2(0, p.y), 0.0).rgb;
		c = clamp(c + (c - k * 0.25) * 0.28, 0.0, 1.0);
	}
	float l = dot(c, vec3(0.2126, 0.7152, 0.0722));
	c = mix(vec3(l), c, 1.06);
	c = mix(c, c * c * (3.0 - 2.0 * c), 0.18);
	c *= mix(vec3(0.96, 0.98, 1.05), vec3(1.04, 1.0, 0.95), smoothstep(0.1, 0.8, l));
	vec2 q = uv - 0.5;
	c *= 1.0 - smoothstep(0.35, 0.95, dot(q, q) * 1.9) * 0.4;
	c += (fract(sin(dot(uv * 913.1 + fract(TIME) * 7.0, vec2(12.9898, 78.233))) * 43758.5453) - 0.5) / 160.0;
	COLOR = vec4(c, 1.0);
}
