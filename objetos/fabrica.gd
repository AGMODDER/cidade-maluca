class_name Fabrica
extends RefCounted
# Monta os objetos da Cidade do Bum. Cada tipo devolve uma lista de Objeto, com posição em relação ao chão do lugar.

const TIPOS := ["cones", "caixas", "latas", "baloes", "carro", "hidrante", "antena", "piscina", "fonte", "vento", "rampa"]
# no meio da rua cabe qualquer coisa que se derruba; o resto vai na calçada
const RUA := ["cones", "caixas", "latas", "vento", "caixas", "carro", "rampa", "rampa"]
const CALCADA := ["hidrante", "antena", "baloes", "piscina", "fonte", "baloes", "carro"]
const RAIO := {"piscina": 3.4, "fonte": 2.6, "carro": 2.4, "vento": 2.0, "rampa": 2.5}

static var carros: Array[Mesh] = []  # guardados por principal.gd para não ler do disco no meio do jogo
static var _malhas := {}


static func cria(tipo: String, sorte: RandomNumberGenerator) -> Array:
	match tipo:
		"cones": return _cones(sorte)
		"caixas": return _caixas(sorte)
		"latas": return _latas()
		"baloes": return _baloes(sorte)
		"carro": return [_carro(sorte)]
		"hidrante": return [Hidrante.new()]
		"antena": return [Antena.new()]
		"piscina": return [Piscina.new()]
		"fonte": return [Fonte.new()]
		"vento": return [Vento.new()]
		"rampa": return [Rampa.new()]
	assert(false, tipo)
	return []


## Malha feita uma vez só e dividida por todos.
## No aparelho, os desenhos vêm prontos de ferramentas/guarda_malhas.gd; no computador são sempre feitos na hora.
static func malha(nome: String, faz: Callable) -> Mesh:
	if _malhas.is_empty() and OS.has_feature("template"):
		_malhas = load("res://objetos/malhas.res").get_meta("malhas").duplicate()
	if not _malhas.has(nome):
		_malhas[nome] = faz.call()
	return _malhas[nome]


static func _cones(sorte: RandomNumberGenerator) -> Array:
	var lista := []
	for i in 3:
		var o := Cone.new()
		o.position = Vector3(sorte.randf_range(-0.5, 0.5), 0.55, (i - 1) * 2.2)
		lista.append(o)
	return lista


static func _caixas(sorte: RandomNumberGenerator) -> Array:
	var lista := []
	for andar in 3:
		for i in 3 - andar:
			var o := Objeto.new()
			o.mass = 2.0
			o.pulo = 7.0
			var n := sorte.randi() % 3
			o.desenha(malha("caixa%d" % n, func():
				var cor: Color = [Color("d9a15b"), Color("e2574c"), Color("4c8fe2")][n]
				var f := Forma.new().caixa(cor, Vector3.ZERO, Vector3.ONE * 1.15)
				for k in [Vector3(1.17, 0.22, 1.17), Vector3(0.22, 1.17, 1.17)]:
					f.caixa(cor.lightened(0.45), Vector3.ZERO, k)
				return f.malha()))
			var b := BoxShape3D.new()
			b.size = Vector3.ONE * 1.15
			o.forma(b)
			o.position = Vector3((i - (2 - andar) / 2.0) * 1.25, 0.58 + andar * 1.16, 0)
			lista.append(o)
	return _pilha(lista)


static func _latas() -> Array:
	var lista := []
	for andar in 3:
		for i in 3 - andar:
			var o := Objeto.new()
			o.som = "lata"
			o.pulo = 6.0
			o.desenha(malha("lata%d" % (andar % 2), func():
				var cor: Color = [Color("2f7de1"), Color("35b44a")][andar % 2]
				var f := Forma.new().tubo(cor, Vector3.ZERO, 0.5, 0.5, 1.2)
				for y in [-0.58, 0.58]:
					f.tubo(Color("e8ecf2"), Vector3(0, y, 0), 0.53, 0.53, 0.1)
				return f.tubo(Color.WHITE, Vector3.ZERO, 0.51, 0.51, 0.35).malha()))
			var c := CylinderShape3D.new()
			c.radius = 0.53
			c.height = 1.26
			o.forma(c)
			o.position = Vector3((i - (2 - andar) / 2.0) * 1.12, 0.64 + andar * 1.27, 0)
			lista.append(o)
	return _pilha(lista)


static func _pilha(lista: Array) -> Array:
	for o in lista:
		o.pilha = lista
	return lista


static func _baloes(sorte: RandomNumberGenerator) -> Array:
	var lista := []
	for i in 4:
		var o := Balao.new()
		o.cor = Efeitos.FESTA[(sorte.randi() + i) % Efeitos.FESTA.size()]
		o.position = Vector3(cos(i * 1.57) * 0.9, 2.3 + sorte.randf() * 1.3, sin(i * 1.57) * 0.9)
		lista.append(o)
	return lista


static func _carro(sorte: RandomNumberGenerator) -> Objeto:
	var o := Objeto.new()
	o.som = "carro"
	o.pulo = 11.0
	o.leva = 0.3
	o.mass = 6.0
	var m: Mesh = load("res://objetos/carros/%d.res" % (sorte.randi() % 8))
	var t := m.get_aabb().size
	o.desenha(m, Vector3(0, -t.y / 2, 0))
	var b := BoxShape3D.new()
	b.size = t * Vector3(0.95, 0.95, 0.97)
	o.forma(b)
	o.position.y = t.y / 2
	return o


class Cone extends Objeto:
	func _init() -> void:
		super()
		som = "mola"
		pulo = 7.0
		desenha(Fabrica.malha("cone", func():
			var l := Color("ff7a1a")
			return Forma.new().tubo(l, Vector3(0, 0.02, 0), 0.38, 0.07, 1.0).tubo(Color.WHITE, Vector3(0, 0.05, 0), 0.29, 0.2, 0.22)\
				.caixa(l, Vector3(0, -0.5, 0), Vector3(0.95, 0.1, 0.95)).malha()))
		var c := CylinderShape3D.new()
		c.radius = 0.42
		c.height = 1.1
		forma(c)

	# em vez de capotar, roda como pião
	func bate(v: Vector3, quem: Node3D) -> void:
		super(v, quem)
		angular_velocity = Vector3(randf_range(-2, 2), 26.0 * signf(randf() - 0.5), randf_range(-2, 2))


class Balao extends Objeto:
	var cor := Color.RED

	func _ready() -> void:
		desenha(Fabrica.malha("balao" + cor.to_html(), func():
			return Forma.new().bola(cor, Vector3.ZERO, Vector3(1.1, 1.35, 1.1)).bola(Color(1, 1, 1), Vector3(0.22, 0.3, 0.36), Vector3(0.16, 0.26, 0.12))\
				.tubo(cor, Vector3(0, -0.7, 0), 0.12, 0.03, 0.14).tubo(Color.WHITE, Vector3(0, -1.5, 0), 0.02, 0.02, 1.5).malha()))
		var s := SphereShape3D.new()
		s.radius = 0.65
		forma(s)

	func bate(_v: Vector3, _quem: Node3D) -> void:
		if not visible:
			return
		marca()
		visible = false
		collision_layer = 0
		Som.toca("pop", global_position)
		Efeitos.confete(global_position, 24, 7.0)


class Hidrante extends Objeto:
	var _jato: CPUParticles3D

	func _ready() -> void:
		desenha(Fabrica.malha("hidrante", func():
			var v := Color("e5322d")
			var a := Color("ffc928")
			return Forma.new().tubo(v, Vector3(0, 0.55, 0), 0.3, 0.27, 1.1).bola(v, Vector3(0, 1.1, 0), Vector3(0.6, 0.5, 0.6)).tubo(a, Vector3(0, 0.05, 0), 0.42, 0.42, 0.12)\
				.tubo(a, Vector3(0, 0.75, 0), 0.14, 0.14, 0.95, Vector3(0, 0, PI / 2)).tubo(a, Vector3(0, 1.38, 0), 0.1, 0.1, 0.14).malha()))
		var c := CylinderShape3D.new()
		c.radius = 0.6
		c.height = 1.6
		forma(c, Vector3(0, 0.8, 0))
		_jato = Efeitos.jato(7.0, 60)
		_jato.position.y = 1.3
		add_child(_jato)

	func bate(_v: Vector3, _quem: Node3D) -> void:
		marca()
		_jato.emitting = true
		Som.toca("agua", global_position)
		await get_tree().create_timer(6.0).timeout
		_jato.emitting = Time.get_ticks_msec() / 1000.0 - mexido < 5.9


class Antena extends Objeto:
	var _giro := Vector2.ZERO
	var _vel := Vector2.ZERO
	var _haste: MeshInstance3D

	func _ready() -> void:
		_haste = desenha(Fabrica.malha("antena", func():
			var f := Forma.new().tubo(Color("2457c5"), Vector3(0, 0.15, 0), 0.5, 0.4, 0.3)
			for i in 7:
				f.tubo(Color("ffc928") if i % 2 else Color("f7f7f2"), Vector3(0, 0.8 + i, 0), 0.13 - i * 0.008, 0.12 - i * 0.008, 1.0)
			return f.bola(Color("e5322d"), Vector3(0, 7.6, 0), Vector3.ONE * 0.9).malha()))
		var c := CylinderShape3D.new()
		c.radius = 0.5
		c.height = 8.0
		forma(c, Vector3(0, 4, 0))
		set_process(false)

	func bate(v: Vector3, _quem: Node3D) -> void:
		marca()
		var l := global_basis.inverse() * v.normalized()
		_vel += Vector2(l.z, -l.x) * clampf(v.length() * 0.35, 4.0, 9.0)
		Som.toca("antena", global_position)
		set_process(true)

	func _process(delta: float) -> void:
		delta = minf(delta, 0.03)
		_vel += (-_giro * 90.0 - _vel * 1.6) * delta
		_giro = (_giro + _vel * delta).limit_length(1.1)
		_haste.rotation = Vector3(_giro.x, 0, _giro.y)
		if _giro.length() < 0.004 and _vel.length() < 0.05:
			set_process(false)


class Piscina extends Objeto:
	func _ready() -> void:
		desenha(Fabrica.malha("piscina", func():
			var f := Forma.new().tubo(Color("49b8f5"), Vector3(0, 0.35, 0), 2.7, 2.7, 0.5)
			for i in 3:
				f.anel([Color("ffc928"), Color("ff6fb5"), Color("35b44a")][i], Vector3(0, 0.2 + i * 0.3, 0), 2.6, 3.05)
			# patinho
			var a := Color("ffdc3c")
			return f.bola(a, Vector3(0.9, 0.75, 0.3), Vector3(0.8, 0.5, 0.6)).bola(a, Vector3(1.15, 1.1, 0.3), Vector3.ONE * 0.42)\
				.bola(Color("ff8a1f"), Vector3(1.38, 1.07, 0.3), Vector3(0.24, 0.1, 0.2)).malha()))
		var c := CylinderShape3D.new()
		c.radius = 2.8
		c.height = 1.6
		forma(c, Vector3(0, 0.8, 0))

	func bate(v: Vector3, quem: Node3D) -> void:
		marca()
		var onde := quem.global_position if quem else global_position
		onde.y = global_position.y + 0.8
		Som.toca("agua", onde, 2.0)
		Efeitos.agua(onde, 90, clampf(6.0 + v.length() * 0.25, 8.0, 14.0))


class Fonte extends Objeto:
	func _ready() -> void:
		desenha(Fabrica.malha("fonte", func():
			var p := Color("e9dfcf")
			return Forma.new().tubo(p, Vector3(0, 0.3, 0), 2.3, 2.3, 0.6).tubo(Color("49b8f5"), Vector3(0, 0.6, 0), 2.0, 2.0, 0.06)\
				.tubo(p, Vector3(0, 1.1, 0), 0.3, 0.2, 1.4).tubo(p, Vector3(0, 1.8, 0), 0.4, 1.0, 0.3).tubo(Color("49b8f5"), Vector3(0, 1.95, 0), 0.85, 0.85, 0.04).malha()))
		var c := CylinderShape3D.new()
		c.radius = 2.0
		c.height = 5.0
		forma(c, Vector3(0, 2.5, 0))
		var j := Efeitos.jato(3.5, 50)
		j.position.y = 1.9
		j.spread = 16.0
		add_child(j)
		j.emitting = true

	func bate(_v: Vector3, quem: Node3D) -> void:
		marca()
		Som.toca("agua", global_position)
		Efeitos.agua(quem.global_position if quem else global_position + Vector3.UP * 2, 60, 8.0)


class Vento extends Objeto:
	var _pas: MeshInstance3D

	func _ready() -> void:
		desenha(Fabrica.malha("vento", func():
			var f := Forma.new().tubo(Color("8a4fe0"), Vector3(0, 0.1, 0), 2.0, 1.9, 0.2).anel(Color("ffc928"), Vector3(0, 0.22, 0), 1.6, 2.0)
			# setas para cima em volta: dizem o que vai acontecer
			for i in 4:
				var a := i * PI / 2
				var c := Vector3(cos(a), 0, sin(a)) * 1.85
				f.tubo(Color.WHITE, c + Vector3(0, 0.6, 0), 0.07, 0.07, 0.8).tubo(Color.WHITE, c + Vector3(0, 1.2, 0), 0.25, 0.0, 0.45)
			return f.malha()))
		_pas = desenha(Fabrica.malha("pas", func():
			var f := Forma.new().bola(Color("e5322d"), Vector3.ZERO, Vector3(0.5, 0.25, 0.5))
			for i in 3:
				f.caixa(Color("f7f7f2"), Vector3(cos(i * TAU / 3), 0, -sin(i * TAU / 3)) * 0.8, Vector3(1.4, 0.05, 0.4), Vector3(0, i * TAU / 3, 0))
			return f.malha()), Vector3(0, 0.32, 0))
		var c := CylinderShape3D.new()
		c.radius = 1.9
		c.height = 9.0
		forma(c, Vector3(0, 4.5, 0))

	func _process(delta: float) -> void:
		_pas.rotate_y(9.0 * delta)

	func bate(_v: Vector3, quem: Node3D) -> void:
		marca()
		if quem:
			quem.empurra(Vector3.UP * 42.0)
			Som.toca("mola", global_position, 2.0)
			Efeitos.estrelas(global_position + Vector3.UP * 2)


class Rampa extends Objeto:
	const COMPRIDA := 5.5  # de cada lado: serve nos dois sentidos
	const ALTA := 1.9
	const LARGA := 2.8

	func _ready() -> void:
		collision_layer = 0
		var pontos := PackedVector3Array()
		for x in [-LARGA, LARGA]:
			pontos.append_array([Vector3(x, 0, -COMPRIDA), Vector3(x, 0, COMPRIDA), Vector3(x, ALTA, -0.4), Vector3(x, ALTA, 0.4)])
		var forma_ := ConvexPolygonShape3D.new()
		forma_.points = pontos
		var chao := StaticBody3D.new()
		var c := CollisionShape3D.new()
		c.shape = forma_
		chao.add_child(c)
		add_child(chao)
		desenha(Fabrica.malha("rampa", func():
			var f := Forma.new()
			var ang := atan2(ALTA, COMPRIDA - 0.4)
			var l := Vector2(ALTA, COMPRIDA - 0.4).length()
			for s in [-1.0, 1.0]:
				for i in 5:
					var t := (i + 0.5) / 5.0
					f.caixa(Color("ffc928") if i % 2 else Color("e5322d"), Vector3(0, ALTA * t - 0.06, s * (COMPRIDA - (COMPRIDA - 0.4) * t)), Vector3(LARGA * 2, 0.12, l / 5.0 + 0.02), Vector3(ang * s, 0, 0))
				for k in 4:
					# lateral fechada em degraus
					var h := ALTA * (k + 1) / 5.0
					f.caixa(Color("2457c5"), Vector3((LARGA - 0.1) * s, h / 2, 0), Vector3(0.2, h, 2.0 * (COMPRIDA - (COMPRIDA - 0.4) * (k + 1) / 5.0)))
			return f.caixa(Color("f7f7f2"), Vector3(0, ALTA - 0.06, 0), Vector3(LARGA * 2, 0.12, 0.85)).malha()))

	func bate(_v: Vector3, _quem: Node3D) -> void:
		pass
