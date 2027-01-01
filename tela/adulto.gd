class_name Adulto
extends Control
# Capa enquanto abre, menu de adulto (segurar 3 s em cima à direita) e a cidade que vai dormir.
# É o único lugar do jogo com texto.

const SEGURA := 3.0
const ESCURECE := 60.0
const TEMPOS := [10, 15, 30, 0]  # minutos; 0 = nunca
const AJUSTES := "user://ajustes.cfg"

var volume := 1.0
var minutos := 15
var jogou := 0.0
var sono := 0.0  # 0 = dia, 1 = noite
var dormiu := false
var _dedo := -1
var _apertou := 0.0
var _painel: PanelContainer
var _capa: TextureRect
var _jogando := false
var _luzes := []  # valores do dia
var _grilos: AudioStreamPlayer


func _ready() -> void:
	set_anchors_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	process_mode = PROCESS_MODE_ALWAYS
	var c := ConfigFile.new()
	if c.load(AJUSTES) == OK:
		volume = clampf(c.get_value("jogo", "volume", 1.0), 0.0, 1.0)
		minutos = c.get_value("jogo", "minutos", 15)
	_ajusta_volume()
	_capa = TextureRect.new()
	_capa.texture = load("res://capa/capa.png")
	_capa.set_anchors_preset(PRESET_FULL_RECT)
	_capa.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_capa.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_capa.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_capa)


## Tudo pronto: a capa some e o relógio começa.
func comeca() -> void:
	_jogando = true
	var t := create_tween()
	t.tween_property(_capa, "modulate:a", 0.0, 0.5)
	t.tween_callback(_capa.queue_free)


func _ajusta_volume() -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(volume, 0.0001)))


func _guarda() -> void:
	var c := ConfigFile.new()
	c.set_value("jogo", "volume", volume)
	c.set_value("jogo", "minutos", minutos)
	c.save(AJUSTES)


func _canto() -> Rect2:
	var l := get_viewport_rect().size.y * 0.17
	return Rect2(get_viewport_rect().size.x - l, 0, l, l)


func _input(e: InputEvent) -> void:
	if e is InputEventScreenTouch:
		if e.pressed and _jogando and not _painel and not dormiu and _canto().has_point(e.position):
			_dedo = e.index
			_apertou = 0.0
		elif not e.pressed and e.index == _dedo:
			_dedo = -1
			queue_redraw()


func _process(delta: float) -> void:
	if _dedo >= 0:
		_apertou += delta
		queue_redraw()
		if _apertou >= SEGURA:
			_dedo = -1
			_abre()
	if not _jogando or get_tree().paused:
		return
	jogou += delta
	var jogo := owner if owner else get_parent().get_parent()
	if minutos == 0 or jogou < minutos * 60.0:
		return
	# espera a corrida ou a viagem à Lua acabar
	if sono == 0.0 and (jogo.atual.explodido or jogo._brinquedos.any(func(b): return b is Corrida and b.estado != Corrida.PARADA)):
		return
	anoitece(delta / ESCURECE, jogo)


func anoitece(quanto: float, jogo: Node) -> void:
	var ceu: Environment = jogo.get_node("Ambiente").environment
	var sol: DirectionalLight3D = jogo.get_node("Sol")
	if _luzes.is_empty():
		_luzes = [sol.light_energy, ceu.ambient_light_energy, ceu.background_energy_multiplier, ceu.fog_light_energy]
		_grilos = AudioStreamPlayer.new()
		_grilos.stream = Som.sem_fim("grilos")
		_grilos.volume_db = -40.0
		add_child(_grilos)
		_grilos.play()
	sono = minf(sono + quanto, 1.0)
	sol.light_energy = lerpf(_luzes[0], 0.05, sono)
	ceu.ambient_light_energy = lerpf(_luzes[1], 0.28, sono)
	ceu.background_energy_multiplier = lerpf(_luzes[2], 0.1, sono)
	ceu.fog_light_energy = lerpf(_luzes[3], 0.1, sono)
	_grilos.volume_db = lerpf(-40.0, -14.0, sono)
	queue_redraw()
	if sono >= 1.0 and not dormiu:
		_boa_noite(jogo)


## Os veículos descansam, a Lua aparece e o jogo fecha sozinho.
func _boa_noite(jogo: Node) -> void:
	dormiu = true
	jogo.get_node("Tela/Controles").visible = false
	jogo.get_node("Tela/Controles").set_process_input(false)
	jogo.atual.explodido = true
	jogo.atual.velocity = Vector3.ZERO
	jogo.atual.set_physics_process(false)
	var t := create_tween()
	t.tween_method(func(k: float):
		_lua = k
		queue_redraw(), 0.0, 1.0, 3.0)
	t.tween_interval(5.0)
	t.tween_callback(func():
		if not OS.has_environment("TESTE"):
			get_tree().quit())


var _lua := 0.0


func _draw() -> void:
	var tela := get_viewport_rect().size
	if sono > 0.0:
		draw_rect(Rect2(Vector2.ZERO, tela), Color(0.03, 0.05, 0.2, lerpf(0.35 * sono, 1.0, _lua)))
	if _lua > 0.0:
		var c := tela * Vector2(0.5, 0.48 + 0.25 * (1.0 - _lua))
		var r := tela.y * 0.24
		for i in 40:
			draw_circle(Vector2(fmod(sin(i * 12.9898) * 43758.5, 1.0) * 0.5 + 0.5, fmod(sin(i * 78.233) * 12543.1, 1.0) * 0.5 + 0.5) * tela, tela.y * 0.002 * (1 + i % 3), Color(1, 1, 0.85, _lua), true, -1, true)
		draw_circle(c, r, Color(1, 0.95, 0.77, _lua), true, -1, true)
		for s in [-1.0, 1.0]:
			# olhos fechados, sorrindo
			draw_arc(c + Vector2(0.38 * s, -0.12) * r, r * 0.17, 0.2, PI - 0.2, 16, Color(0.11, 0.17, 0.27, _lua), r * 0.06, true)
			draw_circle(c + Vector2(0.62 * s, 0.2) * r, r * 0.11, Color(1, 0.7, 0.6, _lua * 0.7), true, -1, true)
		draw_arc(c + Vector2(0, 0.15) * r, r * 0.3, 0.3, PI - 0.3, 20, Color(0.75, 0.22, 0.17, _lua), r * 0.06, true)
		return
	if not _jogando:
		return
	# engrenagem apagada: só o adulto repara
	var q := _canto()
	var m := q.position + q.size * Vector2(0.62, 0.38)
	var l := q.size.y * 0.13
	var cor := Color(1, 1, 1, 0.35)
	for i in 8:
		draw_line(m, m + Vector2.from_angle(i * TAU / 8) * l * 1.35, cor, l * 0.35)
	draw_arc(m, l * 0.8, 0, TAU, 24, cor, l * 0.5, true)
	if _dedo >= 0:
		draw_arc(m, l * 2.0, -PI / 2, -PI / 2 + TAU * _apertou / SEGURA, 32, Color.WHITE, l * 0.4, true)


func _abre() -> void:
	get_tree().paused = true
	var tela := get_viewport_rect().size
	_painel = PanelContainer.new()
	var fundo := _caixa(Color("fdf6e3"), 28)
	fundo.set_content_margin_all(30)
	fundo.border_color = Color("1d2b45")
	fundo.set_border_width_all(6)
	_painel.add_theme_stylebox_override("panel", fundo)
	add_child(_painel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 20)
	_painel.add_child(v)
	_linha(v, "Volume", [["desligado", 0.0], ["baixo", 0.35], ["normal", 1.0]], func(x): return is_equal_approx(volume, x), func(x):
		volume = x
		_ajusta_volume())
	_linha(v, "A cidade dorme depois de", TEMPOS.map(func(t): return ["%d min" % t if t else "nunca", t]), func(x): return minutos == x, func(x):
		minutos = x
		jogou = 0.0)
	_linha(v, "", [["Reiniciar a cidade", "reinicia"], ["Dormir agora", "dorme"], ["Voltar ao jogo", "volta"]], func(_x): return false, _faz)
	await get_tree().process_frame
	_painel.position = (tela - _painel.size) / 2.0


func _caixa(cor: Color, canto: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = cor
	s.set_corner_radius_all(canto)
	s.set_content_margin_all(16)
	return s


func _linha(pai: Node, nome: String, opcoes: Array, ligado: Callable, faz: Callable) -> void:
	if nome:
		var l := Label.new()
		l.text = nome
		l.add_theme_font_size_override("font_size", 30)
		l.add_theme_color_override("font_color", Color("1d2b45"))
		pai.add_child(l)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 16)
	pai.add_child(h)
	var todos: Array[Button] = []
	var pinta := func():
		for i in todos.size():
			var sim: bool = ligado.call(opcoes[i][1])
			for e in ["normal", "hover", "pressed", "focus"]:
				todos[i].add_theme_stylebox_override(e, _caixa(Color("2f7de1") if sim else Color("d9dfea"), 18))
			for e in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
				todos[i].add_theme_color_override(e, Color.WHITE if sim else Color("1d2b45"))
	for o in opcoes:
		var b := Button.new()
		b.text = o[0]
		b.custom_minimum_size = Vector2(150, 66)
		b.add_theme_font_size_override("font_size", 26)
		b.pressed.connect(func():
			faz.call(o[1])
			_guarda()
			pinta.call())
		h.add_child(b)
		todos.append(b)
	pinta.call()


func _faz(o_que: String) -> void:
	_painel.queue_free()
	_painel = null
	get_tree().paused = false
	match o_que:
		"reinicia": get_tree().reload_current_scene()
		"dorme":
			minutos = maxi(minutos, 1)
			jogou = minutos * 60.0
