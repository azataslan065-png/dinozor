shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_front;
// Gezegenin dışındaki ince hava tabakası.
uniform vec3 gunes = vec3(0.6, 0.3, 0.7);
uniform float sari = 0.0;
varying vec3 w;
void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 d = normalize(w - CAMERA_POSITION_WORLD);
	vec3 yakin = CAMERA_POSITION_WORLD - d * dot(CAMERA_POSITION_WORLD, d);
	float u = length(yakin);
	float k = exp(-max(u - 1.0, 0.0) * 34.0) * (1.0 - smoothstep(1.07, 1.11, u));
	float gun = smoothstep(-0.35, 0.55, dot(normalize(yakin), normalize(gunes)));
	ALBEDO = mix(vec3(0.16, 0.42, 1.0), vec3(0.9, 0.62, 0.18), sari) * k * gun * 0.8;
}
