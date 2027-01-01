class_name Controles
extends Control
# Analógico fixo à esquerda, botões do veículo à direita e troca de veículo em cima à esquerda, tudo desenhado por código e medido em centímetros.

const AZUL := Color("2f7de1")
const VERDE := Color("35b44a")
const LARANJA := Color("ff8a1f")
const CONTORNO := Color("1d2b45")
const ZONA_MORTA := 0.15
const VEICULOS := ["drone", "carro", "moto"]
const CHEIO := 0.5  # metade do arrasto já é velocidade máxima

## x: direita positivo; y: frente positivo. De -1 a 1.
var direcao := Vector2.ZERO
var subindo := false
var descendo := false
## Fica verdadeiro até o veículo ler com pediu_turbo().
var _turbo_pedido := false
## 1 = pronto; o veículo atualiza para o botão mostrar a recarga.
var turbo_carga := 1.0:
	set(v):
		if v != turbo_carga:
			turbo_carga = v
			queue_redraw()

## Quem está sendo dirigido: muda os botões da direita.
var veiculo := "drone":
	set(v):
		veiculo = v
		if is_node_ready():
			_arruma()
## Veículo que ele tocou e ainda não entrou; quem troca é principal.gd.
var pedido := ""
## Falso numa brincadeira de um veículo só: os desenhos da troca somem.
var pode_trocar := true:
	set(v):
		if v == pode_trocar:
			return
		pode_trocar = v
		if is_node_ready():
			_arruma()
## Herói que ele tocou, para principal.gd; null = nenhum toque.
var heroi_pedido: Variant = null
var heroi := "":
	set(v):
		heroi = v
		queue_redraw()
var menu := false:  # os desenhos dos heróis abertos
	set(v):
		if v != menu:
			menu = v
			_arruma()
## Botão que pula para chamar o dedo, na corrida que pede outro veículo.
var chama := "":
	set(v):
		if v != chama:
			chama = v
			queue_redraw()
var _buzina := false
var _empina := false
var _tiro := false

var dpi := DisplayServer.screen_get_dpi()  # o teste finge outro aparelho
var centro := Vector2.ZERO
var raio := 0.0
var botoes := {}  # nome -> Rect2
var _dedos := {}  # número do dedo -> "analogico" ou nome do botão


func _ready() -> void:
	set_anchors_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	get_viewport().size_changed.connect(_arruma)
	_arruma()


func _arruma() -> void:
	var tela := get_viewport_rect().size
	var cm := dpi / 2.54 * tela.y / get_window().size.y
	# o limite é uma parte da altura: no celular, botão de 2 cm cobria o jogo
	raio = clampf(1.5 * cm, tela.y * 0.13, tela.y * 0.17)
	var lado := clampf(2.1 * cm, tela.y * 0.17, tela.y * 0.19)
	var borda := lado * 0.3
	# longe da borda de baixo: o polegar precisa de espaço para puxar para trás
	centro = Vector2(borda * 2.0 + raio, tela.y - borda * 2.8 - raio)
	var canto := tela - Vector2(borda, borda)
	var grande := lado * 1.2
	botoes = {"turbo": Rect2(canto - Vector2(grande, grande), Vector2(grande, grande))}
	var ao_lado := canto - Vector2(grande + borda + lado, lado)
	botoes.tiro = Rect2(canto - Vector2((grande + lado) / 2, grande + borda * 0.7 + lado), Vector2(lado, lado))
	if veiculo == "drone":
		botoes.descer = Rect2(ao_lado, Vector2(lado, lado))
		botoes.subir = Rect2(ao_lado - Vector2(0, lado + borda * 0.7), Vector2(lado, lado))
	else:
		botoes["empinar" if veiculo == "moto" else "buzina"] = Rect2(ao_lado, Vector2(lado, lado))
	if pode_trocar:
		for i in VEICULOS.size():
			botoes[VEICULOS[i]] = Rect2(Vector2(borda * 1.3 + i * (lado + borda * 0.6), borda), Vector2(lado, lado))
	botoes.herois = Rect2(Vector2(borda * 1.3 + (VEICULOS.size() if pode_trocar else 0) * (lado + borda * 0.6) + borda * 0.8, borda), Vector2(lado, lado))
	if menu:
		# 5 por linha, no meio da tela; o último é o veículo sem herói
		var nomes := Herois.LISTA.keys() + [""]
		var passo := lado * 1.16
		for i in nomes.size():
			botoes["h_" + nomes[i]] = Rect2(Vector2(tela.x / 2 + (i % 5 - 2.5) * passo + lado * 0.08, borda * 2.4 + lado + (i / 5) * passo), Vector2(lado, lado))
	queue_redraw()


func _input(e: InputEvent) -> void:
	if e is InputEventScreenTouch:
		if e.pressed:
			_dedos[e.index] = _onde(e.position)
			if menu and _dedos[e.index] in ["", "analogico"]:
				menu = false
			if _dedos[e.index] == "turbo":
				_turbo_pedido = true
			elif _dedos[e.index] == "buzina":
				_buzina = true
			elif _dedos[e.index] == "empinar":
				_empina = true
			elif _dedos[e.index] == "tiro":
				_tiro = true
			elif _dedos[e.index] == "herois":
				menu = not menu
			elif _dedos[e.index].begins_with("h_"):
				heroi_pedido = _dedos[e.index].substr(2)
				menu = false
			elif VEICULOS.has(_dedos[e.index]) and _dedos[e.index] != veiculo:
				pedido = _dedos[e.index]
		else:
			_dedos.erase(e.index)
	elif not e is InputEventScreenDrag:
		return
	# um dedo que começou no analógico continua nele mesmo fora do círculo
	if _dedos.get(e.index) == "analogico":
		direcao = valor(e.position - centro, raio)
	elif not _dedos.values().has("analogico"):
		direcao = Vector2.ZERO
	subindo = _dedos.values().has("subir")
	descendo = _dedos.values().has("descer")
	queue_redraw()


func _notification(o_que: int) -> void:
	# ao sair do jogo, o sistema pode não avisar que o dedo levantou
	if o_que == NOTIFICATION_APPLICATION_FOCUS_OUT or o_que == NOTIFICATION_APPLICATION_PAUSED:
		_dedos.clear()
		direcao = Vector2.ZERO
		subindo = false
		descendo = false
		queue_redraw()


func _onde(p: Vector2) -> String:
	for b: String in botoes:
		if botoes[b].grow(botoes[b].size.x * 0.12).has_point(p):
			return b
	var tela := get_viewport_rect().size
	# área bem maior que o desenho: dedo de criança não acerta o meio
	if p.x < tela.x * 0.42 and p.y > tela.y * 0.25:
		return "analogico"
	return ""


static func valor(desvio: Vector2, r: float) -> Vector2:
	var d := desvio.length() / r
	if d < ZONA_MORTA:
		return Vector2.ZERO
	var forca := clampf((d - ZONA_MORTA) / (CHEIO - ZONA_MORTA), 0.0, 1.0)
	return Vector2(desvio.x, -desvio.y).normalized() * forca


func pediu_turbo() -> bool:
	var p := _turbo_pedido
	_turbo_pedido = false
	return p



func pediu_buzina() -> bool:
	var p := _buzina
	_buzina = false
	return p


## Verdadeiro enquanto o dedo está no botão; um toque rápido vale um tiro.
func quer_atirar() -> bool:
	var p := _tiro
	_tiro = false
	return p or _dedos.values().has("tiro")


func pediu_empinar() -> bool:
	var p := _empina
	_empina = false
	return p


func _draw() -> void:
	var g := raio * 0.07
	draw_circle(centro + Vector2(0, g), raio + g, Color(CONTORNO, 0.55), true, -1, true)
	draw_circle(centro, raio, Color(1, 1, 1, 0.42), true, -1, true)
	draw_circle(centro, raio, CONTORNO, false, g, true)
	for i in 4:
		var d := Vector2.UP.rotated(i * PI / 2)
		_seta(centro + d * raio * 0.76, d, raio * 0.15, Color(CONTORNO, 0.75))
	var bola := centro + Vector2(direcao.x, -direcao.y) * raio * 0.55
	draw_circle(bola + Vector2(0, g), raio * 0.44, CONTORNO, true, -1, true)
	draw_circle(bola, raio * 0.4, AZUL, true, -1, true)
	draw_circle(bola - Vector2(raio, raio) * 0.12, raio * 0.11, Color(1, 1, 1, 0.55), true, -1, true)
	for b: String in botoes:
		if b != chama:
			_botao(b, botoes[b])
	if botoes.has(chama):
		var r: Rect2 = botoes[chama]
		var pulo := absf(sin(Time.get_ticks_msec() * 0.005))
		r = r.grow(r.size.x * 0.14 * pulo)
		_bloco(r.grow(r.size.x * 0.1), Color("ffe14a"), r.size.x * 0.36)
		_botao(chama, r)


func _process(_delta: float) -> void:
	if chama:
		queue_redraw()


func _botao(nome: String, r: Rect2) -> void:
	var l := r.size.x
	var apertado := _dedos.values().has(nome)
	if nome.begins_with("h_") or nome == "herois":
		_botao_heroi(nome, r, apertado)
		return
	var cor: Color = {"subir": VERDE, "descer": AZUL, "turbo": LARANJA, "buzina": Color("ffc928"), "drone": Color("5bb8f5"), "carro": Color("5bb8f5"), "moto": Color("5bb8f5"), "empinar": VERDE, "tiro": Color("e5322d")}[nome]
	if nome == "turbo" and turbo_carga < 1.0:
		cor = cor.lerp(Color(0.55, 0.58, 0.64), 0.75)
	if nome == veiculo:
		# o que está em uso fica aceso e afundado
		cor = Color.WHITE
		apertado = true
	# bloco de brinquedo: base escura embaixo, que some quando aperta
	var fundo := l * 0.09
	_bloco(Rect2(r.position, r.size + Vector2(0, fundo)), CONTORNO, l * 0.3)
	var cara := Rect2(r.position + Vector2(0, fundo if apertado else 0.0), r.size).grow(-l * 0.05)
	_bloco(cara, cor, l * 0.25)
	if nome == "turbo" and turbo_carga < 1.0:
		var h := cara.size.y * turbo_carga
		if h > l * 0.5:
			_bloco(Rect2(cara.position + Vector2(0, cara.size.y - h), Vector2(cara.size.x, h)), LARANJA, l * 0.25)
	var c := cara.get_center()
	if nome == "turbo":
		_foguete(c, l * 0.36)
	elif nome == "tiro":
		_mira(c, l * 0.3)
	elif nome == "buzina":
		_corneta(c, l * 0.36)
	elif nome == "carro":
		_carrinho(c, l * 0.36)
	elif nome == "moto":
		_motinho(c, l * 0.36, 0.0)
	elif nome == "empinar":
		_motinho(c, l * 0.34, -0.6)
	elif nome == "drone":
		_dronezinho(c, l * 0.36)
	else:
		var d := Vector2.UP if nome == "subir" else Vector2.DOWN
		_seta(c + d * l * 0.1, d, l * 0.27, Color.WHITE)
		var lar := l * 0.2
		draw_rect(Rect2(c + d * l * 0.02 - Vector2(lar / 2, 0 if d.y < 0 else l * 0.25), Vector2(lar, l * 0.25)), Color.WHITE)


func _botao_heroi(nome: String, r: Rect2, apertado: bool) -> void:
	var l := r.size.x
	var quem := heroi if nome == "herois" else nome.substr(2)
	var fundo := l * 0.09
	_bloco(Rect2(r.position, r.size + Vector2(0, fundo)), CONTORNO, l * 0.3)
	var cara := Rect2(r.position + Vector2(0, fundo if apertado or quem == heroi and nome != "herois" else 0.0), r.size).grow(-l * 0.05)
	_bloco(cara, Color.WHITE if quem == heroi and nome != "herois" else Color("ffc928") if nome == "herois" else Color("5bb8f5"), l * 0.25)
	if quem == "":
		_dronezinho(cara.get_center(), l * 0.36)
	else:
		draw_texture_rect_region(Herois.ICONES, cara.grow(-l * 0.07), Rect2(Herois.LISTA.keys().find(quem) * 192, 0, 192, 192))


func _bloco(r: Rect2, cor: Color, canto: float) -> void:
	var s := StyleBoxFlat.new()
	s.bg_color = cor
	s.set_corner_radius_all(int(canto))
	s.corner_detail = 12
	draw_style_box(s, r)


func _seta(c: Vector2, d: Vector2, t: float, cor: Color) -> void:
	var l := d.orthogonal()
	draw_colored_polygon([c + d * t, c + l * t, c - l * t], cor)


func _foguete(c: Vector2, t: float) -> void:
	var giro := Transform2D(PI / 4, c)
	var corpo := PackedVector2Array()
	for i in 21:
		var a := PI * i / 20.0
		corpo.append(Vector2(cos(a) * 0.36, -0.1 - sin(a) * 0.9) * t)
	corpo.append(Vector2(-0.36, 0.5) * t)
	corpo.append(Vector2(0.36, 0.5) * t)
	for asa in [-1.0, 1.0]:
		draw_colored_polygon(giro * PackedVector2Array([Vector2(0.3 * asa, 0.0) * t, Vector2(0.78 * asa, 0.62) * t, Vector2(0.3 * asa, 0.5) * t]), CONTORNO)
	draw_colored_polygon(giro * PackedVector2Array([Vector2(-0.24, 0.55) * t, Vector2(0.24, 0.55) * t, Vector2(0, 1.15) * t]), Color("ffe14a"))
	draw_colored_polygon(giro * corpo, Color.WHITE)
	draw_circle(giro * Vector2(0, -0.28 * t), t * 0.17, AZUL, true, -1, true)


func _mira(c: Vector2, t: float) -> void:
	draw_arc(c, t * 0.75, 0, TAU, 32, Color.WHITE, t * 0.22, true)
	for i in 4:
		var d := Vector2.from_angle(i * PI / 2)
		draw_line(c + d * t * 0.5, c + d * t * 1.15, Color.WHITE, t * 0.22)
	draw_circle(c, t * 0.17, Color.WHITE, true, -1, true)


func _corneta(c: Vector2, t: float) -> void:
	draw_circle(c + Vector2(-0.75, 0.15) * t, t * 0.34, CONTORNO, true, -1, true)
	draw_colored_polygon([c + Vector2(-0.5, 0.0) * t, c + Vector2(0.35, -0.6) * t, c + Vector2(0.35, 0.9) * t, c + Vector2(-0.5, 0.3) * t], Color.WHITE)
	for i in 2:
		draw_arc(c + Vector2(0.3, 0.15) * t, t * (0.45 + i * 0.3), -0.7, 0.7, 12, CONTORNO, t * 0.12, true)


func _carrinho(c: Vector2, t: float) -> void:
	draw_colored_polygon([c + Vector2(-0.5, -0.05) * t, c + Vector2(-0.3, -0.6) * t, c + Vector2(0.35, -0.6) * t, c + Vector2(0.65, -0.05) * t], CONTORNO)
	_bloco(Rect2(c + Vector2(-1.0, -0.15) * t, Vector2(2.0, 0.6) * t), Color("e5322d"), t * 0.2)
	for x in [-0.55, 0.55]:
		draw_circle(c + Vector2(x, 0.45) * t, t * 0.3, CONTORNO, true, -1, true)
		draw_circle(c + Vector2(x, 0.45) * t, t * 0.12, Color("ffc928"), true, -1, true)


func _dronezinho(c: Vector2, t: float) -> void:
	for x in [-0.75, 0.75]:
		draw_line(c, c + Vector2(x, -0.25) * t, Color("2457c5"), t * 0.16, true)
		draw_line(c + Vector2(x - 0.4, -0.42) * t, c + Vector2(x + 0.4, -0.42) * t, Color("ffb300"), t * 0.14, true)
		draw_line(c + Vector2(x * 0.35, 0.2) * t, c + Vector2(x * 0.5, 0.65) * t, CONTORNO, t * 0.12, true)
	draw_circle(c, t * 0.42, Color("e5322d"), true, -1, true)
	for x in [-0.16, 0.16]:
		draw_circle(c + Vector2(x, -0.05) * t, t * 0.13, Color.WHITE, true, -1, true)
		draw_circle(c + Vector2(x, -0.03) * t, t * 0.06, CONTORNO, true, -1, true)


func _motinho(c: Vector2, t: float, giro: float) -> void:
	var g := Transform2D(giro, c)
	for x in [-0.68, 0.68]:
		draw_circle(g * (Vector2(x, 0.42) * t), t * 0.36, CONTORNO, true, -1, true)
		draw_circle(g * (Vector2(x, 0.42) * t), t * 0.14, Color("ffc928"), true, -1, true)
	draw_line(g * (Vector2(0.68, 0.42) * t), g * (Vector2(0.4, -0.55) * t), CONTORNO, t * 0.14, true)
	draw_line(g * (Vector2(0.4, -0.55) * t), g * (Vector2(0.12, -0.68) * t), CONTORNO, t * 0.14, true)
	draw_colored_polygon(g * PackedVector2Array([Vector2(-0.95, -0.25) * t, Vector2(-0.2, -0.12) * t, Vector2(0.45, -0.35) * t, Vector2(0.5, 0.1) * t, Vector2(0.1, 0.45) * t, Vector2(-0.35, 0.4) * t]), Color("e5322d"))
	draw_line(g * (Vector2(-0.75, -0.3) * t), g * (Vector2(-0.1, -0.2) * t), Color("2457c5"), t * 0.2, true)
