shader_type spatial;
render_mode unshaded, cull_front;
varying vec3 yon;
float h(vec3 p) { p = fract(p * 0.3183099 + 0.1); p *= 17.0; return fract(p.x * p.y * p.z * (p.x + p.y + p.z)); }
void vertex() { yon = VERTEX; }
void fragment() {
	vec3 p = normalize(yon) * 190.0;
	vec3 i = floor(p);
	vec3 f = fract(p) - 0.5;
	float r = h(i);
	float nokta = smoothstep(0.34, 0.0, length(f)) * step(0.965, r);
	ALBEDO = vec3(0.0015, 0.002, 0.004) + mix(vec3(0.75, 0.82, 1.0), vec3(1.0, 0.86, 0.7), h(i + 7.0)) * nokta * pow(h(i + 3.0), 4.0) * 2.2;
}
