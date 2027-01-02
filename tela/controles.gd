class_name Controles
extends Control
# Analógico fixo à esquerda, botões do veículo à direita e, em cima, a troca de veículo, o herói e o mapa; tudo desenhado por código e medido em centímetros.

const AZUL := Color("2f7de1")
const VERDE := Color("35b44a")
const LARANJA := Color("ff8a1f")
const CONTORNO := Color("1d2b45")
const ICONES := preload("res://tela/icones.png")  # feito por ferramentas/icones_lugares.gd
const DESENHOS := ["drone", "carro", "moto", "empinar", "turbo", "buzina", "herois"]  # na ordem de icones.png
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
		v = snappedf(v, 0.1)  # cada passo redesenha os botões
		if v != turbo_carga:
			turbo_carga = v
			queue_redraw()

## Foguete aceso: o botão fica com a cor viva. Quem para é puxar para trás.
var turbo_ligado := false:
	set(v):
		if v != turbo_ligado:
			turbo_ligado = v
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
var lista := false:  # os desenhos das brincadeiras abertos
	set(v):
		if v != lista:
			lista = v
			_arruma()
## Brincadeira que ele tocou na lista, para guia.gd.
var lugar_pedido := ""
var destino := "":
	set(v):
		destino = v
		queue_redraw()
var mapa := Mapa.new()
var premio := Premio.new()
## Corrida ao lado dele: aparece o botão de aceitar. Vazio = nenhuma.
var convite := "":
	set(v):
		if v != convite:
			convite = v
			_arruma()
## Há carrinhos engatados atrás: aparece o botão de soltar, para trem.gd.
var puxando := false:
	set(v):
		if v != puxando:
			puxando = v
			_arruma()
var soltou_trem := false
var corrida := false  # uma corrida está acontecendo
## Corrida que ele aceitou, para corrida.gd.
var aceitou := ""
var menu := false:  # os desenhos dos heróis abertos
	set(v):
		if v != menu:
			menu = v
			_arruma()
## Peças que só se movem: redesenhar os botões a cada quadro custava 10 ms.
var _bola := Node2D.new()
var _halo := Node2D.new()
var pisca := ""  # botão que chama o dedo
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
	_bola.draw.connect(func():
		_bola.draw_circle(Vector2(0, raio * 0.05), raio * 0.48, Color(1, 1, 1, 0.92), true, -1, true)
		_bola.draw_circle(Vector2(0, raio * 0.07), raio * 0.42, AZUL.darkened(0.45), true, -1, true)
		_bola.draw_circle(Vector2.ZERO, raio * 0.41, AZUL, true, -1, true)
		_bola.draw_circle(Vector2(0, -raio * 0.1), raio * 0.28, AZUL.lightened(0.22), true, -1, true)
		_bola.draw_circle(-Vector2(raio, raio) * 0.14, raio * 0.08, Color(1, 1, 1, 0.85), true, -1, true))
	_halo.show_behind_parent = true
	_halo.draw.connect(func():
		var s := StyleBoxFlat.new()
		s.bg_color = Color("ffe14a")
		s.set_corner_radius_all(36)
		s.corner_detail = 12
		_halo.draw_style_box(s, Rect2(-50, -50, 100, 100)))
	for n in [_halo, _bola, mapa, premio]:
		add_child(n)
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
	# em cima, só o que não é de dirigir, e menor: a tela é para ver o jogo
	var menor := Vector2(lado, lado) * 0.8
	var canto_cima := Vector2(borda * 1.3, borda * 0.8)
	if pode_trocar:
		# os outros dois veículos: um toque troca na hora
		for v: String in VEICULOS:
			if v != veiculo:
				botoes[v] = Rect2(canto_cima, menor)
				canto_cima.x += menor.x + borda * 0.6
	botoes.herois = Rect2(canto_cima, menor)
	# à esquerda da engrenagem de adulto
	var quadro := tela.y * 0.25
	mapa.size = Vector2(quadro, quadro)
	mapa.position = Vector2(tela.x - tela.y * 0.16 - quadro, borda * 0.8)
	mapa.visible = not lista
	if pode_trocar:
		botoes.lista = Rect2(mapa.position, mapa.size)  # tocar no mapa abre a lista
	# à esquerda do mapa: embaixo dele cobria o botão de tiro
	var vaga := Vector2(mapa.position.x - lado - borda * 1.5, borda * 1.3)
	if puxando:
		botoes.solta = Rect2(vaga, Vector2(lado, lado))
		vaga.x -= lado + borda * 1.5
	if convite:
		botoes.aceita = Rect2(vaga, Vector2(lado, lado))
	if lista:
		# só os desenhos, grandes, 8 por linha; tocar fora fecha
		botoes = {}
		var lugares := Guia.LUGARES.keys()
		var cada := minf(tela.x / 8.4, tela.y / 3.6)
		for i in lugares.size():
			botoes["l_" + lugares[i]] = Rect2(Vector2(tela.x / 2 + (i % 8 - 4.0) * cada, tela.y / 2 + (i / 8 - 1.5) * cada) + Vector2.ONE * cada * 0.05, Vector2.ONE * cada * 0.9)
	elif menu:
		# 5 por linha, no meio da tela; o último é o veículo sem herói
		for b in ["subir", "descer", "buzina", "empinar", "aceita", "solta"]:
			botoes.erase(b)  # ficariam por baixo dos desenhos
		var nomes := Herois.LISTA.keys() + [""]
		var passo := lado * 1.16
		for i in nomes.size():
			botoes["h_" + nomes[i]] = Rect2(Vector2(tela.x / 2 + (i % 5 - 2.5) * passo + lado * 0.08, borda * 2.4 + lado + (i / 5) * passo), Vector2(lado, lado))
	_bola.queue_redraw()
	queue_redraw()


func _input(e: InputEvent) -> void:
	if e is InputEventScreenTouch:
		if e.pressed:
			_dedos[e.index] = _onde(e.position)
			if lista:
				if _dedos[e.index].begins_with("l_"):
					lugar_pedido = _dedos[e.index].substr(2)
				lista = false
				_dedos[e.index] = ""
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
			elif _dedos[e.index] == "aceita":
				aceitou = convite
			elif _dedos[e.index] == "solta":
				soltou_trem = true
			elif _dedos[e.index] == "lista":
				menu = false
				lista = true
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
	if e is InputEventScreenTouch:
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


func segura_turbo() -> bool:
	return _dedos.values().has("turbo")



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
	if lista:
		draw_rect(get_viewport_rect(), Color(0.06, 0.1, 0.2, 0.6))
		for b: String in botoes:
			_botao(b, botoes[b])
		return
	draw_circle(centro + Vector2(0, g), raio + g, Color(CONTORNO, 0.55), true, -1, true)
	draw_circle(centro, raio, Color(1, 1, 1, 0.42), true, -1, true)
	draw_circle(centro, raio, Color(1, 1, 1, 0.92), false, g, true)
	for i in 4:
		var d := Vector2.UP.rotated(i * PI / 2)
		_seta(centro + d * raio * 0.76, d, raio * 0.15, Color(CONTORNO, 0.75))
	for b: String in botoes:
		_botao(b, botoes[b])


func _process(_delta: float) -> void:
	_bola.visible = not lista
	_bola.position = centro + Vector2(direcao.x, -direcao.y) * raio * 0.55
	_halo.visible = botoes.has(pisca) and not lista
	if _halo.visible:
		var r: Rect2 = botoes[pisca]
		_halo.position = r.get_center() + Vector2(0, r.size.y * 0.045)
		_halo.scale = r.size / 100.0 * (1.2 + 0.2 * absf(sin(Time.get_ticks_msec() * 0.005)))


func _botao(nome: String, r: Rect2) -> void:
	var l := r.size.x
	var apertado := _dedos.values().has(nome)
	if nome == "lista":
		return  # quem desenha é o mapa
	if nome.begins_with("l_") or nome in ["aceita", "solta"]:
		_botao_lugar(nome, r, apertado)
		return
	if nome.begins_with("h_") or nome == "herois":
		_botao_heroi(nome, r, apertado)
		return
	var cor: Color = {"subir": VERDE, "descer": AZUL, "turbo": LARANJA, "buzina": Color("ffc928"), "drone": Color("5bb8f5"), "carro": Color("5bb8f5"), "moto": Color("5bb8f5"), "empinar": VERDE, "tiro": Color("e5322d")}[nome]
	if nome == "turbo" and turbo_carga < 1.0 and not turbo_ligado:
		cor = cor.lerp(Color(0.55, 0.58, 0.64), 0.75)
	var cara := _base(r, cor, apertado)
	if nome == "turbo" and turbo_carga < 1.0:
		var h := cara.size.y * turbo_carga
		if h > l * 0.5:
			_bloco(Rect2(cara.position + Vector2(0, cara.size.y - h), Vector2(cara.size.x, h)), LARANJA, l * 0.25)
	_brilho(cara, cor)
	var c := cara.get_center()
	if nome in DESENHOS:
		_desenho3d(nome, cara)
	elif nome == "tiro":
		_mira(c, l * 0.3)
	else:
		var d := Vector2.UP if nome == "subir" else Vector2.DOWN
		_seta(c + d * l * 0.1, d, l * 0.27, Color.WHITE)
		var lar := l * 0.2
		draw_rect(Rect2(c + d * l * 0.02 - Vector2(lar / 2, 0 if d.y < 0 else l * 0.25), Vector2(lar, l * 0.25)), Color.WHITE)


func _botao_lugar(nome: String, r: Rect2, apertado: bool) -> void:
	var l := r.size.x
	var qual := convite if nome == "aceita" else "Trem" if nome == "solta" else nome.substr(2)
	var cor := VERDE if nome == "aceita" else Color("ffc928") if nome == "solta" else Color("c99bff") if qual == destino else Color("fff3d9")
	var cara := _base(r, cor, apertado)
	_brilho(cara, cor)
	draw_texture_rect_region(Guia.ICONES, cara.grow(-l * 0.06), Rect2(Guia.LUGARES.keys().find(qual) * 192, 0, 192, 192))
	if nome == "solta":
		_xis(cara.get_center(), l)


## X vermelho por cima de um desenho: tocar aqui acaba com aquilo.
func _xis(c: Vector2, l: float) -> void:
	for s in [-1.0, 1.0]:
		for t in [[CONTORNO, 0.17], [Color("e5322d"), 0.1]]:
			draw_line(c - Vector2(0.3 * s, 0.3) * l, c + Vector2(0.3 * s, 0.3) * l, t[0], l * t[1], true)


func _botao_heroi(nome: String, r: Rect2, apertado: bool) -> void:
	var l := r.size.x
	var quem := heroi if nome == "herois" else nome.substr(2)
	var escolhido := quem == heroi and nome != "herois"
	var cor := Color.WHITE if escolhido else Color("ffc928") if nome == "herois" else Color("5bb8f5")
	var cara := _base(r, cor, apertado or escolhido)
	_brilho(cara, cor)
	if quem == "":
		_desenho3d("herois", cara)
	else:
		draw_texture_rect_region(Herois.ICONES, cara.grow(-l * 0.07), Rect2(Herois.LISTA.keys().find(quem) * 192, 0, 192, 192))


## Bala de brinquedo: borda branca, base escura que some quando aperta, e a cara colorida. Devolve onde fica a cara.
func _base(r: Rect2, cor: Color, apertado: bool) -> Rect2:
	var l := r.size.x
	var fundo := l * 0.09
	_bloco(Rect2(r.position, r.size + Vector2(0, fundo)).grow(l * 0.035), Color(1, 1, 1, 0.92), l * 0.33)
	_bloco(Rect2(r.position, r.size + Vector2(0, fundo)), cor.darkened(0.45), l * 0.3)
	var cara := Rect2(r.position + Vector2(0, fundo if apertado else 0.0), r.size).grow(-l * 0.04)
	_bloco(cara, cor.darkened(0.14), l * 0.26)
	_bloco(Rect2(cara.position, cara.size * Vector2(1.0, 0.93)), cor, l * 0.26)
	return cara


func _brilho(cara: Rect2, cor: Color) -> void:
	var l := cara.size.x
	_bloco(Rect2(cara.position + cara.size * Vector2(0.06, 0.045), cara.size * Vector2(0.88, 0.38)), cor.lightened(0.26), l * 0.22)
	_bloco(Rect2(cara.position + cara.size * Vector2(0.13, 0.085), cara.size * Vector2(0.2, 0.085)), Color(1, 1, 1, 0.85), l * 0.05)


func _desenho3d(nome: String, cara: Rect2) -> void:
	draw_texture_rect_region(ICONES, cara.grow(-cara.size.x * 0.07), Rect2(DESENHOS.find(nome) * 192, 0, 192, 192))


func _bloco(r: Rect2, cor: Color, canto: float) -> void:
	var s := StyleBoxFlat.new()
	s.bg_color = cor
	s.set_corner_radius_all(int(canto))
	s.corner_detail = 12
	draw_style_box(s, r)


func _seta(c: Vector2, d: Vector2, t: float, cor: Color) -> void:
	var l := d.orthogonal()
	draw_colored_polygon([c + d * t, c + l * t, c - l * t], cor)


func _mira(c: Vector2, t: float) -> void:
	draw_arc(c, t * 0.75, 0, TAU, 32, Color.WHITE, t * 0.22, true)
	for i in 4:
		var d := Vector2.from_angle(i * PI / 2)
		draw_line(c + d * t * 0.5, c + d * t * 1.15, Color.WHITE, t * 0.22)
	draw_circle(c, t * 0.17, Color.WHITE, true, -1, true)
