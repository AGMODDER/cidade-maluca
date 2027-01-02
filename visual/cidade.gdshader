shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
// Paredes, calçada, grama e vidro: a foto só diz onde é claro e onde é escuro; as duas cores vêm de ferramentas/pinta_cidade.gd.

uniform sampler2D foto : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec3 escuro : source_color;
uniform vec3 claro : source_color;
uniform vec2 faixa = vec2(0.2, 0.6);
uniform float borra = 1.0;
varying float sombra;

void vertex() {
	float y = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
	// o pé da parede é um pouco mais escuro que o resto
	sombra = mix(0.8, 1.0, smoothstep(9.0, 24.0, y + abs(NORMAL.y) * 40.0));
}

void fragment() {
	float luz = dot(texture(foto, UV, borra).rgb, vec3(0.3, 0.59, 0.11));
	ALBEDO = mix(escuro, claro, smoothstep(faixa.x, faixa.y, luz)) * sombra;
}
