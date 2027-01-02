shader_type spatial;
render_mode cull_back;

uniform sampler2D renk : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D nrm : hint_normal, filter_linear_mipmap;

global uniform float kul;
varying float ton;

void vertex() {
	vec3 kok = MODEL_MATRIX[3].xyz;
	float faz = UV2.y + kok.x * 0.13 + kok.z * 0.11;
	float es = 0.55 + 0.45 * sin(TIME * 0.35 + kok.x * 0.03);
	VERTEX.xz += vec2(sin(TIME * 1.15 + faz), cos(TIME * 0.9 + faz * 1.3)) * UV2.x * es * 1.6;
	ton = fract(sin(dot(kok.xz, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec3 a = texture(renk, UV * vec2(1.0, 0.8)).rgb;
	float l = dot(a, vec3(0.33));
	ALBEDO = mix(a, vec3(l) * vec3(1.1, 0.95, 0.8), 0.25) * COLOR.rgb * 2.0 * mix(0.8, 1.15, ton);
	NORMAL_MAP = texture(nrm, UV * vec2(1.0, 0.8)).rgb;
	NORMAL_MAP_DEPTH = 1.4;
	ALBEDO = mix(ALBEDO, vec3(0.15, 0.14, 0.13), kul * 0.5);
	ROUGHNESS = 0.92;
	SPECULAR = 0.2;
}
