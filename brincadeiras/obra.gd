class_name Obra
extends Carga
# Encostou na carga, ela sobe no veículo; chegou ao guindaste, a construção cresce andar por andar. Cada vez sai uma: casa, castelo ou foguete.

const CASA := Vector3(16, 0, 0)
const PECAS := 6
const FICA := 12.0
const FORMATOS := ["casa", "castelo", "foguete"]

var construiu := 0
var formato := 0
var postas := 0
var _andares: Array[MeshInstance3D] = []
var _obra: Node3D
var _parede: CollisionShape3D
var _conta := 0.0


func monta() -> void:
	var e := Color("1d2b45")
	var am := Color("ffc928")
	# guindaste do lado, com o braço por cima da obra
	var g := Forma.new().caixa(e, Vector3(21, 0.3, 4.4), Vector3(2.4, 0.6, 2.4)).caixa(am, Vector3(19.0, 14.0, 2.6), Vector3(9.0, 0.8, 0.8), Vector3(0, -0.7, 0)).caixa(Color("2fb5ff"), Vector3(21, 13.0, 4.4), Vector3(1.8, 1.8, 1.8))
	for i in 7:
		g.caixa(am if i % 2 else Color("ff8a1f"), Vector3(21, 1.4 + i * 1.7, 4.4), Vector3(0.9, 1.7, 0.9))
	g.tubo(e, Vector3(16.3, 12.5, 0.4), 0.07, 0.07, 2.6).anel(e, Vector3(16.3, 11.0, 0.4), 0.3, 0.55)
	# o chão da obra, para ver de longe onde parar
	for i in 16:
		var a := i * TAU / 16
		g.caixa(am if i % 2 else e, CASA + Vector3(cos(a) * 5.2, 0.04, sin(a) * 4.6), Vector3(1.5, 0.06, 0.7), Vector3(0, PI / 2 - a, 0))
	desenha(g.malha())
	for i in PECAS:
		_cargas.append(desenha(_carga(i % 3), _lugar(i)))
	_obra = Node3D.new()
	_obra.position = CASA
	add_child(_obra)
	for i in PECAS:
		var m := MeshInstance3D.new()
		m.visibility_range_end = 260.0
		m.visible = false
		_obra.add_child(m)
		_andares.append(m)
	# pronta, a construção fica sólida; antes disso atrapalharia quem está entregando
	_parede = _solido(CASA + Vector3.UP * 3, Vector3(5.4, 6, 5.4))
	_parede.disabled = true
	for f in FORMATOS.size():
		for i in PECAS:
			_andar(f, i)


func _lugar(i: int) -> Vector3:
	return Vector3(-22 + i * 4.4, 0, 2.7 if i % 2 else -2.7)


static func _carga(i: int) -> Mesh:
	return Fabrica.malha("obra_carga%d" % i, func():
		var f := Forma.new().caixa(Color("b0783f"), Vector3(0, 0.15, 0), Vector3(2.2, 0.3, 2.2))
		match i:
			0:
				for y in 3:
					for x in 2:
						f.caixa(Color("e2574c") if (x + y) % 2 else Color("ff8a5c"), Vector3(x - 0.5, 0.6 + y * 0.55, 0), Vector3(0.95, 0.5, 1.9))
			1:
				for y in 3:
					f.caixa(Color("ffc46b") if y % 2 else Color("e0a04a"), Vector3(0, 0.55 + y * 0.45, 0), Vector3(1.8, 0.4, 2.6), Vector3(0, 0.25 * (y - 1), 0))
			2:
				for v in [Vector3(-0.5, 0.75, -0.4), Vector3(0.5, 0.75, 0.3), Vector3(0, 1.5, 0)]:
					f.bola(Color("9fb0c8"), v, Vector3(1.25, 1.0, 1.2))
		return f.malha())


static func _andar(qual: int, i: int) -> Mesh:
	return Fabrica.malha("obra_%d_%d" % [qual, i], func():
		var f := Forma.new()
		var e := Color("1d2b45")
		var b := Color("fbfbf5")
		if i == 0:
			return f.caixa(Color("9fb0c8"), Vector3(0, 0.3, 0), Vector3(6, 0.6, 6)).malha()
		match FORMATOS[qual]:
			"casa":
				match i:
					1:
						f.caixa(Color("ffd24a"), Vector3(0, 1.7, 0), Vector3(5, 2.2, 5))
						for s in [-1.0, 1.0]:
							f.caixa(Color("e5322d"), Vector3(2.52 * s, 1.5, 0), Vector3(0.12, 1.8, 1.3))
					2:
						f.caixa(Color("ffe07a"), Vector3(0, 3.9, 0), Vector3(5, 2.2, 5))
						for s in [-1.0, 1.0]:
							for z in [-1.3, 1.3]:
								f.caixa(b, Vector3(2.52 * s, 3.9, z), Vector3(0.1, 1.3, 1.3)).caixa(Color("2fb5ff"), Vector3(2.56 * s, 3.9, z), Vector3(0.1, 1.0, 1.0))
					3:
						var p := PrismMesh.new()
						p.size = Vector3(6.4, 2.6, 6.0)
						f.soma(p, Transform3D(Basis(Vector3.UP, PI / 2), Vector3(0, 6.3, 0)), Color("e5322d"))
					4: f.caixa(Color("8a5a3c"), Vector3(-0.8, 7.2, 1.6), Vector3(0.9, 2.4, 0.9)).caixa(e, Vector3(-0.8, 8.5, 1.6), Vector3(1.15, 0.3, 1.15))
					5:
						# um coração em cima do telhado
						for s in [-1.0, 1.0]:
							f.bola(Color("ff4fa8"), Vector3(0, 8.9, 0.5 * s), Vector3(0.9, 1.3, 1.3))
						f.caixa(Color("ff4fa8"), Vector3(0, 8.4, 0), Vector3(0.7, 1.1, 1.1), Vector3(PI / 4, 0, 0))
			"castelo":
				match i:
					1, 2:
						var s := -1.0 if i == 1 else 1.0
						for z in [-2.0, 2.0]:
							f.tubo(Color("b79cf2") if i == 1 else Color("c9b3f7"), Vector3(2.0 * s, 3.4, z), 1.0, 1.0, 5.6)
							f.caixa(e, Vector3(2.0 * s + 0.95 * s, 4.4, z), Vector3(0.2, 1.0, 0.5))
					3:
						f.caixa(Color("dccffb"), Vector3(0, 2.3, 0), Vector3(3.6, 3.4, 3.6))
						for s in [-1.0, 1.0]:
							f.caixa(Color("8a5a3c"), Vector3(1.82 * s, 1.7, 0), Vector3(0.12, 2.2, 1.7))
					4:
						for x in [-2.0, 2.0]:
							for z in [-2.0, 2.0]:
								f.tubo(Color("ff4fa8"), Vector3(x, 7.4, z), 1.35, 0.0, 2.4)
					5:
						f.tubo(Color("dccffb"), Vector3(0, 5.4, 0), 0.9, 0.9, 3.0).tubo(Color("2fb5ff"), Vector3(0, 7.9, 0), 1.2, 0.0, 2.0).tubo(e, Vector3(0, 9.5, 0), 0.07, 0.07, 1.6).caixa(Color("ffc928"), Vector3(0, 9.9, 0.6), Vector3(0.1, 0.7, 1.2))
			"foguete":
				match i:
					1: f.tubo(Color("ff8a1f"), Vector3(0, 1.3, 0), 1.5, 0.9, 1.4).tubo(b, Vector3(0, 2.9, 0), 1.4, 1.8, 2.0)
					2: f.tubo(b, Vector3(0, 5.0, 0), 1.8, 1.8, 2.2).anel(Color("e5322d"), Vector3(0, 4.0, 0), 1.65, 1.95)
					3:
						for k in 4:
							var a := k * PI / 2 + PI / 4
							f.caixa(Color("e5322d"), Vector3(cos(a) * 1.9, 2.0, sin(a) * 1.9), Vector3(1.8, 2.4, 0.3), Vector3(0, -a, 0.35))
					4:
						for s in [-1.0, 1.0]:
							f.bola(Color("ffc928"), Vector3(1.7 * s, 5.1, 0), Vector3(0.5, 1.5, 1.5)).bola(Color("2fb5ff"), Vector3(1.85 * s, 5.1, 0), Vector3(0.4, 1.1, 1.1))
					5: f.tubo(Color("e5322d"), Vector3(0, 7.6, 0), 1.8, 0.0, 3.0).bola(Color("ffc928"), Vector3(0, 9.2, 0), Vector3.ONE * 0.7)
		return f.malha())


func _physics_process(delta: float) -> void:
	if not _carrega(delta):
		return
	var p := onde()
	_conta = maxf(_conta - delta, 0.0)
	if postas == PECAS:
		_parede.disabled = _parede.disabled and Vector2(p.x - CASA.x, p.z).length() < 7.0
		if _conta <= 0.0 and Vector2(p.x - CASA.x, p.z).length() > 8.0:
			_desmonta()
		return
	_apanha()
	if not levando.is_empty() and _conta <= 0.0 and Vector2(p.x - CASA.x, p.z).length() < 11.0:
		_entrega()


func _entrega() -> void:
	_conta = 0.45 if postas < PECAS - 1 else 1.5
	var c: MeshInstance3D = levando.pop_back()
	var i := postas
	postas += 1
	var t := create_tween()
	t.tween_property(c, "position", CASA + Vector3.UP * 9.0, 0.3).set_trans(Tween.TRANS_SINE)
	t.tween_property(c, "position", CASA + Vector3.UP * (1.0 + i), 0.15)
	t.tween_callback(func():
		c.visible = false
		var m := _andares[i]
		m.mesh = _andar(formato, i)
		m.visible = true
		m.scale = Vector3.ONE * 0.2
		m.create_tween().tween_property(m, "scale", Vector3.ONE, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		Som.toca("caixa", to_global(CASA), 2.0)
		Som.toca("nota", to_global(CASA), 0.0, 0.8 + i * 0.12)
		Efeitos.fumaca(to_global(CASA + Vector3.UP * (1.0 + i)), Color("fff3e0"), 4.0)
		if i == PECAS - 1:
			_pronta())


func _pronta() -> void:
	construiu += 1
	_conta = FICA
	Som.toca("palmas", to_global(CASA), 4.0)
	Efeitos.confete(to_global(CASA + Vector3.UP * 9), 130, 15.0)
	_quica(_obra)


## A construção vira estrelas e as cargas voltam, para a próxima ser outra.
func _desmonta() -> void:
	_parede.disabled = true
	postas = 0
	formato = (formato + 1) % FORMATOS.size()
	for m in _andares:
		m.visible = false
	Som.toca("pop", to_global(CASA), 3.0)
	Efeitos.estrelas(to_global(CASA + Vector3.UP * 4), 50)
	for i in _cargas.size():
		_volta(i)
