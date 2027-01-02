class_name Mapa
extends Control
# Minimapa que gira com ele: ruas, desenhos das brincadeiras, a rota até a escolhida e ele no meio. Tocar nele abre a lista.
# Polígono novo a cada redesenho custava 7 ms por quadro: ruas, moldura, setinha e alvo são desenhados uma vez e só se movem;
# o que muda usa apenas linhas e figuras.

const ALCANCE := 190.0  # metros do meio até a borda

var guia: Guia
var _chao := Node2D.new()
var _fixo := Node2D.new()
var _alvo := Node2D.new()


func prepara(ruas: Array) -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	clip_contents = true
	_chao.show_behind_parent = true
	_alvo.show_behind_parent = true
	_chao.draw.connect(func():
		_chao.draw_rect(Rect2(-5000, -5000, 10000, 10000), Color("8fdc6e"))
		for rua in ruas:
			var q := PackedVector2Array()
			for p in rua[1]:
				q.append(Vector2(p[0], p[1]))
			_chao.draw_polyline(q, Color("f4f6fb"), ALCANCE * 0.11))
	_alvo.draw.connect(func():
		_alvo.draw_circle(Vector2.ZERO, size.x * 0.155, Color("b04bff"), true, -1, true)
		_alvo.draw_circle(Vector2.ZERO, size.x * 0.13, Color.WHITE, true, -1, true))
	_fixo.draw.connect(_desenha_fixo)
	for n in [_chao, _alvo, _fixo]:
		add_child(n)
	resized.connect(func():
		_fixo.queue_redraw()
		_alvo.queue_redraw())


func _process(_delta: float) -> void:
	# 20 vezes por segundo basta
	if visible and Engine.get_process_frames() % 3 == 0:
		queue_redraw()


func _draw() -> void:
	if guia == null or guia.alvo == null:
		return
	var l := size.x
	var k := l / 2.0 / ALCANCE
	var v := guia.alvo
	var eu := Vector2(v.global_position.x, v.global_position.z)
	var gira := Transform2D(v.global_rotation.y, Vector2(l, l) / 2.0) * Transform2D(0, Vector2(k, k), 0, Vector2.ZERO) * Transform2D(0, -eu)
	_chao.transform = gira
	var rota := gira * guia.rota()
	for cor in [[Color("1d2b45"), 0.075], [Color("b04bff"), 0.05]]:
		for i in range(1, rota.size()):
			draw_line(rota[i - 1], rota[i], cor[0], l * cor[1])
	var nomes := Guia.LUGARES.keys()
	for i in nomes.size():
		if nomes[i] == guia.destino:
			continue
		var p: Vector2 = gira * guia.onde_fica(nomes[i])
		if Rect2(Vector2.ZERO, size).has_point(p):
			_desenho(i, p, l * 0.15)
	_alvo.visible = guia.destino != ""
	if guia.destino:
		# a escolhida nunca sai do mapa: fica na borda, na direção certa
		var m := l * 0.16
		_alvo.position = (gira * guia.onde_fica(guia.destino)).clamp(Vector2(m, m), size - Vector2(m, m))
		_desenho(nomes.find(guia.destino), _alvo.position, l * 0.22)


func _desenha_fixo() -> void:
	var l := size.x
	var c := size / 2.0
	_fixo.draw_colored_polygon([c + Vector2(0, -l * 0.085), c + Vector2(l * 0.07, l * 0.07), c + Vector2(0, l * 0.035), c + Vector2(-l * 0.07, l * 0.07)], Color("1d2b45"))
	_fixo.draw_colored_polygon([c + Vector2(0, -l * 0.06), c + Vector2(l * 0.045, l * 0.045), c + Vector2(0, l * 0.02), c + Vector2(-l * 0.045, l * 0.045)], Color("ff3b3b"))
	_fixo.draw_rect(Rect2(Vector2.ZERO, size).grow(-l * 0.02), Color.WHITE, false, l * 0.04)


func _desenho(i: int, p: Vector2, tam: float) -> void:
	draw_texture_rect_region(Guia.ICONES, Rect2(p - Vector2(tam, tam) / 2.0, Vector2(tam, tam)), Rect2(i * 192, 0, 192, 192))
