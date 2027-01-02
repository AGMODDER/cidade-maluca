shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
// Asfalto com grão suave, e a pintura da rua em cores cheias.

uniform sampler2D foto : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
const vec3 ESCURO = vec3(0.080, 0.088, 0.108);
const vec3 CLARO = vec3(0.150, 0.162, 0.190);
const vec3 BRANCO = vec3(0.94, 0.92, 0.85);
const vec3 AMARELO = vec3(1.0, 0.42, 0.02);

void fragment() {
	vec3 f = texture(foto, UV).rgb;
	float cinza = dot(f, vec3(0.333));
	float amarelo = f.r - f.b;
	vec3 asfalto = mix(ESCURO, CLARO, smoothstep(0.0, 0.13, cinza));
	ALBEDO = mix(asfalto, mix(BRANCO, AMARELO, step(0.25, amarelo)), smoothstep(0.2, 0.42, max(cinza, amarelo)));
}
