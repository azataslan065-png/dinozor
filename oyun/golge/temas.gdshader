shader_type spatial;
// temas gölgesi: araziye oturan yumuşak leke (Decal, değdiği zeminde güneşi kesiyordu)
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

uniform sampler2D yuk : filter_nearest, repeat_disable;

varying float guc;

float yukseklik(vec2 p) {
	vec2 q = clamp(p + 511.5, vec2(0.0), vec2(1022.999));
	ivec2 i = ivec2(q);
	vec2 f = q - vec2(i);
	float a = texelFetch(yuk, i, 0).r;
	float b = texelFetch(yuk, i + ivec2(1, 0), 0).r;
	float c = texelFetch(yuk, i + ivec2(0, 1), 0).r;
	float d = texelFetch(yuk, i + ivec2(1, 1), 0).r;
	return f.x + f.y <= 1.0 ? a + (b - a) * f.x + (c - a) * f.y : d + (c - d) * (1.0 - f.x) + (b - d) * (1.0 - f.y);
}

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float z = yukseklik(w.xz);
	float ayak = MODEL_MATRIX[3].y;
	// yuva halkasında ayak hizasına çık; uçarken yerde kal ve solsun
	guc = 1.0 - smoothstep(0.5, 5.0, ayak - z);
	w.y = z + clamp(ayak - z, 0.0, 0.3) * step(ayak - z, 0.4) + 0.035;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(w, 1.0);
}

void fragment() {
	float r = length(UV - vec2(0.5)) * 2.0;
	ALBEDO = vec3(0.0);
	ALPHA = (1.0 - smoothstep(0.15, 1.0, r)) * 0.62 * guc;
}
