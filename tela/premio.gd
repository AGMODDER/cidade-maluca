class_name Premio
extends Node2D
# Ganhou: um troféu com o desenho da brincadeira pula no meio da tela e some sozinho. Sem texto nem contador, e não segura os toques.

const DURA := 2.6
const INTERVALO := 6.0  # ganhar várias vezes seguidas não enche a tela

var mostrou := {}  # brincadeira -> vezes, para os testes
var _qual := 0
var _tempo := INF


func _ready() -> void:
	visible = false


func ganhou(nome: String) -> void:
	if _tempo < INTERVALO:
		return
	mostrou[nome] = mostrou.get(nome, 0) + 1
	_qual = Guia.LUGARES.keys().find(nome)
	if _qual < 0:
		_qual = Guia.LUGARES.size()  # o fujão não é um lugar: o desenho dele é o último
	_tempo = 0.0
	visible = true
	queue_redraw()


func _process(delta: float) -> void:
	_tempo += delta
	if not visible:
		return
	var tela := get_viewport_rect().size
	position = tela * Vector2(0.5, 0.4)
	var entra := minf(_tempo / 0.45, 1.0)
	# passa um pouco do tamanho e volta, como mola
	var k := 1.0 + 2.7 * pow(entra - 1.0, 3.0) + 1.7 * pow(entra - 1.0, 2.0)
	scale = Vector2.ONE * tela.y * 0.0042 * maxf(k * smoothstep(DURA, DURA - 0.3, _tempo), 0.001)
	rotation = sin(_tempo * 5.0) * 0.06
	visible = _tempo < DURA


## Desenhado uma vez, com uns 100 de altura; depois só muda de tamanho.
func _draw() -> void:
	var e := Controles.CONTORNO
	var ouro := Color("ffc928")
	for i in 12:
		var a := i * TAU / 12
		draw_colored_polygon([Vector2.ZERO, Vector2.from_angle(a - 0.13) * 66, Vector2.from_angle(a + 0.13) * 66], Color(1, 0.95, 0.6, 0.75))
	for s in [-1.0, 1.0]:
		draw_arc(Vector2(27 * s, -12), 13, 0, TAU, 24, e, 12, true)
		draw_arc(Vector2(27 * s, -12), 13, 0, TAU, 24, ouro, 6, true)
	for c in [[e, 3.0], [ouro, 0.0]]:
		var g: float = c[1]
		var taca := PackedVector2Array([Vector2(-31 - g, -34 - g), Vector2(31 + g, -34 - g)])
		for i in 13:
			var a := PI * i / 12.0
			taca.append(Vector2(cos(a) * (31 + g), sin(a) * (30 + g)))
		draw_colored_polygon(taca, c[0])
		draw_rect(Rect2(-6 - g, 26, 12 + g * 2, 16), c[0])
		draw_rect(Rect2(-20 - g, 40 - g, 40 + g * 2, 9 + g * 2), c[0])
	draw_circle(Vector2(0, -7), 25, Color("fdf6e3"), true, -1, true)
	draw_texture_rect_region(Guia.ICONES, Rect2(-20, -27, 40, 40), Rect2(_qual * 192, 0, 192, 192))
