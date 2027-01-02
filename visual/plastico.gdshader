shader_type spatial;
// Plástico de brinquedo: cor do vértice, brilho de luz e borda clara. UV2.x diz o quanto o canto é escondido da luz (0 = nada).

uniform float aspereza = 0.3;
uniform float reflexo = 0.5;

vec3 linear(vec3 c) {
	return mix(pow((c + 0.055) / 1.055, vec3(2.4)), c / 12.92, lessThan(c, vec3(0.04045)));
}

void vertex() {
	COLOR.rgb = linear(COLOR.rgb) * mix(1.0, 0.35, UV2.x);
}

void fragment() {
	float borda = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	ALBEDO = COLOR.rgb;
	ROUGHNESS = aspereza;
	SPECULAR = reflexo;
	// um pouco de luz própria: o brinquedo continua vivo na sombra dos prédios
	EMISSION = COLOR.rgb * 0.12 + mix(COLOR.rgb, vec3(1.0), 0.5) * borda * borda * borda * 0.26;
}
