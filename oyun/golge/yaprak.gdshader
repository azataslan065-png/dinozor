shader_type spatial;
render_mode cull_disabled, depth_draw_opaque, alpha_to_coverage;

uniform sampler2D atlas : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D atlas_n : hint_normal, filter_linear_mipmap, repeat_disable;
global uniform vec3 oyuncu_yeri;
global uniform float kul;

varying float ton;
varying float yer;   // kökten yükseklik (m)

void vertex() {
	vec3 kok = MODEL_MATRIX[3].xyz;
	float faz = UV2.y + kok.x * 0.13 + kok.z * 0.11;
	float es = 0.55 + 0.45 * sin(TIME * 0.35 + kok.x * 0.03);
	vec3 s = vec3(sin(TIME * 1.15 + faz), 0.0, cos(TIME * 0.9 + faz * 1.3)) * UV2.x * es * 1.6;
	float cir = COLOR.a * es;
	s += vec3(sin(TIME * 5.3 + VERTEX.x * 3.1 + faz), sin(TIME * 4.1 + VERTEX.z * 2.7), cos(TIME * 4.7 + VERTEX.y * 3.3)) * cir * 0.035;
	// yanından geçen hayvana eğilen otlar
	vec3 d = kok - oyuncu_yeri;
	float u = length(d.xz);
	if (u < 1.2 && VERTEX.y < 1.4) {
		s.xz += normalize(d.xz + vec2(0.001)) * (1.2 - u) * 0.35 * clamp(VERTEX.y * 2.0, 0.0, 1.0);
	}
	// sapma dünya ekseninde: örneğin dönüşü ve boyu geri alınır
	mat3 mm = mat3(MODEL_MATRIX);
	yer = VERTEX.y * length(mm[1]);
	float o2 = dot(mm[0], mm[0]);
	VERTEX += (transpose(mm) * s) / max(o2, 0.01);
	ton = fract(sin(dot(kok.xz, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec4 a = texture(atlas, UV);
	// küçültmede yapraklar erimesin
	vec2 tx = UV * vec2(2048.0);
	vec2 dx = dFdx(tx);
	vec2 dy = dFdy(tx);
	float mip = max(0.0, 0.5 * log2(max(dot(dx, dx), dot(dy, dy))));
	ALPHA = a.a * (1.0 + mip * 0.22);
	// kameraya çok yaklaşan yaprak ekranı kapatmasın
	float yk = smoothstep(0.35, 1.3, length(VERTEX));
	if (yk < fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))))) {
		discard;
	}
	ALPHA_SCISSOR_THRESHOLD = 0.42;
	ALPHA_ANTIALIASING_EDGE = 0.3;
	ALPHA_TEXTURE_COORDINATE = tx;
	vec3 c = a.rgb * COLOR.rgb * 2.0 * mix(0.78, 1.15, ton) * mix(vec3(0.95, 1.0, 0.92), vec3(1.08, 1.02, 0.85), fract(ton * 7.0));
	NORMAL_MAP = texture(atlas_n, UV).rgb;
	NORMAL_MAP_DEPTH = 0.45;
	float ust = clamp((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y, 0.0, 1.0);
	c = mix(c, vec3(dot(c, vec3(0.3, 0.55, 0.15))) * vec3(1.35, 1.02, 0.72), kul * 0.7);
	c = mix(c, vec3(0.115, 0.095, 0.078), kul * (0.15 + 0.6 * ust));
	// temas gölgesi: yaprakların dibi zemine doğru kararır
	float dip = mix(0.66, 1.0, smoothstep(-0.02, 0.3, yer));
	// alçak otlar: normaller yukarı yatırılır, güneş arkadan gelince simsiyah kalmasınlar
	NORMAL = normalize(mix(NORMAL, (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz, mix(0.65, 0.3, smoothstep(0.3, 2.5, yer))));
	ALBEDO = c * dip;
	AO = dip;
	AO_LIGHT_AFFECT = 0.35;
	ROUGHNESS = 0.62;
	SPECULAR = 0.25;
	BACKLIGHT = c * dip * vec3(0.75, 0.95, 0.35) * (1.0 - kul * 0.8);
	// gökten gelen dolgu: yüksekteki taçlar düz siyah levha gibi kalmasın
	EMISSION = c * 0.06 * smoothstep(0.8, 2.5, yer) * (1.0 - kul * 0.5);
}
