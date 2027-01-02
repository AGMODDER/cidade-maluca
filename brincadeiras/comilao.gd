class_name Comilao
extends Brincadeira
# Robô gigante de boca aberta. Empurrou a comida, ela voa para a boca; cada uma dá uma cara diferente. Entrou o veículo, ele cospe longe.

const BOCA := Vector3(1.5, 2.4, 0)
const BALAO := Vector3(1.5, 14.0, 6.6)
const COMIDAS := ["pizza", "pimenta", "bolo", "pneu", "melancia", "peixe", "bola", "meia"]

var comeu := {}  # comida -> vezes
var engoliu := 0
var refeicoes := 0
var pede := 0  # a comida do balãozinho; qualquer outra também vale
var acertou := 0
var _pedido: MeshInstance3D
var _comidas: Array[Objeto] = []
var _casa: Array[Transform3D] = []
var _ocupado := false
var _topo: Node3D
var _pupilas: Array[Node3D] = []
var _sobrancelhas: Array[Node3D] = []
var _bracos: Array[Node3D] = []
var _tinta := StandardMaterial3D.new()
var _tempo := 0.0


func monta() -> void:
	var a := Color("2fb5ff")
	var l := Color("ff8a1f")
	var c := Color("d5dbe6")
	var e := Color("1d2b45")
	_tinta.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_tinta.albedo_color = Color(1, 1, 1, 0)
	# embaixo: a caixa da boca, com lábio, língua e pés; a garganta é escura
	var f := Forma.new().caixa(e, Vector3(-3.6, 2.6, 0), Vector3(0.4, 5.2, 7.0)).caixa(e, Vector3(-0.6, 0.06, 0), Vector3(6.0, 0.1, 6.0)).bola(Color("ff6f8a"), Vector3(0.6, 0.1, 0), Vector3(5.0, 0.3, 3.6))
	for s in [-1.0, 1.0]:
		f.caixa(a, Vector3(-0.6, 2.6, 3.9 * s), Vector3(6.4, 5.2, 1.5)).caixa(c, Vector3(2.7, 2.6, 3.7 * s), Vector3(0.5, 5.2, 1.0)).caixa(e, Vector3(-0.6, 2.6, 3.1 * s), Vector3(6.0, 5.2, 0.15))
		f.tubo(l, Vector3(-0.6, 3.4, 4.9 * s), 0.9, 0.9, 0.7, Vector3(PI / 2, 0, 0))
	desenha(f.malha())
	# em cima: o rosto, que sobe e desce para mastigar
	_topo = Node3D.new()
	_topo.position.y = 5.2
	add_child(_topo)
	var t := Forma.new().caixa(a, Vector3(-0.6, 2.6, 0), Vector3(6.4, 5.2, 9.3)).caixa(c, Vector3(2.7, 0.3, 0), Vector3(0.5, 0.7, 8.4)).caixa(l, Vector3(-0.6, 5.5, 0), Vector3(5.0, 0.7, 7.0))
	for i in 6:
		t.caixa(Color.WHITE, Vector3(2.75, -0.45, (i - 2.5) * 1.05), Vector3(0.4, 0.9, 0.8))
	t.tubo(e, Vector3(-0.6, 6.9, 0), 0.15, 0.15, 2.4).bola(Color("ff3b3b"), Vector3(-0.6, 8.3, 0), Vector3.ONE * 1.3)
	for s in [-1.0, 1.0]:
		t.bola(Color.WHITE, Vector3(2.6, 3.0, 1.9 * s), Vector3(1.1, 2.9, 2.7)).bola(Color("ff9fb8"), Vector3(2.6, 1.3, 3.6 * s), Vector3(0.4, 0.9, 1.3))
	_peca(t.malha(), Vector3.ZERO, _topo)
	for s in [-1.0, 1.0]:
		_pupilas.append(_peca(Forma.new().bola(e, Vector3.ZERO, Vector3(0.5, 1.4, 1.3)).bola(Color.WHITE, Vector3(0.2, 0.3, 0.2), Vector3(0.2, 0.4, 0.4)).malha(), Vector3(3.05, 2.9, 1.9 * s), _topo))
		_sobrancelhas.append(_peca(Forma.new().caixa(e, Vector3.ZERO, Vector3(0.4, 0.4, 2.3)).malha(), Vector3(3.0, 4.75, 1.9 * s), _topo))
		var b := _peca(Forma.new().tubo(c, Vector3(0, -2.0, 0), 0.45, 0.45, 4.0).bola(l, Vector3(0, -4.3, 0), Vector3.ONE * 1.9).malha(), Vector3(-0.6, 4.6, 5.5 * s), self)
		b.rotation.x = -0.25 * s
		_bracos.append(b)
	for m: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		m.material_overlay = _tinta
	var balao := Forma.new().bola(Color("fbfbf5"), Vector3.ZERO, Vector3(1.4, 4.6, 5.0))
	for v in [[Vector3(0, -2.5, -2.4), 0.9], [Vector3(0, -3.3, -3.3), 0.55]]:
		balao.bola(Color("fbfbf5"), v[0], Vector3.ONE * v[1])
	desenha(balao.malha(), BALAO)
	_pedido = desenha(_desenho(COMIDAS[pede]), BALAO + Vector3(1.9, 0, 0))
	_pedido.scale = Vector3.ONE * 1.9
	var corpo := StaticBody3D.new()
	for q in [[Vector3(-3.6, 5, 0), Vector3(0.5, 10, 9)], [Vector3(-0.6, 5, 4.1), Vector3(6.4, 10, 1.6)], [Vector3(-0.6, 5, -4.1), Vector3(6.4, 10, 1.6)], [Vector3(-0.6, 8.2, 0), Vector3(6.4, 5.6, 9)]]:
		var b := BoxShape3D.new()
		b.size = q[1]
		var n := CollisionShape3D.new()
		n.shape = b
		n.position = q[0]
		corpo.add_child(n)
	add_child(corpo)
	for i in COMIDAS.size():
		var o := Objeto.new()
		o.som = "plop"
		o.pulo = 8.0
		o.set_meta("comida", COMIDAS[i])
		o.desenha(_desenho(COMIDAS[i]))
		var b := SphereShape3D.new()
		b.radius = 0.95
		o.forma(b)
		o.position = Vector3(13.0 + (i / 4) * 7.0, 1.0, (i % 4 - 1.5) * 3.7 + (i / 4) * 1.2)
		add_child(o)
		_comidas.append(o)
		_casa.append(o.transform)


func _peca(m: Mesh, p: Vector3, pai: Node3D) -> MeshInstance3D:
	var i := MeshInstance3D.new()
	i.mesh = m
	i.position = p
	i.visibility_range_end = 400.0
	pai.add_child(i)
	return i


static func _desenho(nome: String) -> Mesh:
	return Fabrica.malha("comida_" + nome, func():
		var f := Forma.new()
		match nome:
			"pizza":
				f.tubo(Color("d9953f"), Vector3.ZERO, 1.2, 1.2, 0.3).tubo(Color("ffd65a"), Vector3(0, 0.1, 0), 1.0, 1.0, 0.2)
				for i in 7:
					f.tubo(Color("d8322a"), Vector3(cos(i * 2.4), 0, sin(i * 2.4)) * (0.2 + i * 0.09) + Vector3.UP * 0.22, 0.2, 0.2, 0.06)
			"pimenta":
				for i in 6:
					f.bola(Color("e5221d"), Vector3(0.05 * i * i * 0.5, 0.7 - i * 0.3, 0), Vector3.ONE * (0.95 - i * 0.13))
				f.tubo(Color("35b44a"), Vector3(0, 1.2, 0), 0.25, 0.1, 0.5)
			"bolo":
				f.tubo(Color("8a4a2a"), Vector3(0, -0.5, 0), 1.0, 1.0, 0.6).tubo(Color("ffb3d1"), Vector3(0, -0.15, 0), 1.03, 1.03, 0.2).tubo(Color("8a4a2a"), Vector3(0, 0.15, 0), 0.75, 0.75, 0.5).tubo(Color("fff3e0"), Vector3(0, 0.45, 0), 0.78, 0.78, 0.18)
				f.tubo(Color("2f7de1"), Vector3(0, 0.8, 0), 0.07, 0.07, 0.5).bola(Color("ffc928"), Vector3(0, 1.15, 0), Vector3(0.16, 0.28, 0.16))
			"pneu":
				f.anel(Color("22252e"), Vector3.ZERO, 0.5, 1.1, 1.3).tubo(Color("aab4c4"), Vector3.ZERO, 0.52, 0.52, 0.3)
			"melancia":
				f.bola(Color("2f9a3c"), Vector3.ZERO, Vector3(2.3, 1.8, 1.8))
				for i in 6:
					f.caixa(Color("1c6b2a"), Vector3(0, cos(i * TAU / 6), sin(i * TAU / 6)) * 0.83, Vector3(1.5, 0.12, 0.22), Vector3(i * TAU / 6, 0, 0))
			"peixe":
				f.bola(Color("ff8a1f"), Vector3.ZERO, Vector3(2.0, 1.2, 0.7)).caixa(Color("ffc928"), Vector3(-1.15, 0, 0), Vector3(0.7, 0.7, 0.15), Vector3(0, 0, PI / 4)).caixa(Color("ffc928"), Vector3(0, 0.6, 0), Vector3(0.6, 0.5, 0.12), Vector3(0, 0, 0.5))
				for s in [-1.0, 1.0]:
					f.bola(Color.WHITE, Vector3(0.6, 0.2, 0.28 * s), Vector3.ONE * 0.36).bola(Color("1d2b45"), Vector3(0.64, 0.2, 0.42 * s), Vector3.ONE * 0.18)
			"bola":
				f.bola(Color("ff3b3b"), Vector3.ZERO, Vector3.ONE * 1.9).tubo(Color.WHITE, Vector3.ZERO, 0.965, 0.965, 0.35).bola(Color("ffc928"), Vector3(0, 0.8, 0), Vector3(0.9, 0.4, 0.9))
			"meia":
				f.tubo(Color("7ac143"), Vector3(0, 0.3, 0), 0.45, 0.5, 1.4).bola(Color("7ac143"), Vector3(0.4, -0.5, 0), Vector3(1.7, 0.85, 0.95)).tubo(Color.WHITE, Vector3(0, 0.95, 0), 0.54, 0.54, 0.25).bola(Color("5a7a30"), Vector3(1.05, -0.5, 0), Vector3(0.6, 0.7, 0.8))
		return f.malha())


func _physics_process(delta: float) -> void:
	if not acordada():
		return
	_tempo += delta
	# a pizza é chata: em pé, de frente para a rua
	_pedido.rotation = Vector3(0, sin(_tempo * 1.5) * 0.4, -1.3 if COMIDAS[pede] == "pizza" else -0.35)
	_pedido.position.y = BALAO.y + sin(_tempo * 3.0) * 0.15
	if not _ocupado:
		# de boca aberta, olhando para ele
		_topo.position.y = 5.2 + sin(_tempo * 2.0) * 0.25
		var z := clampf(onde().z * 0.05, -0.5, 0.5)
		for k in 2:
			_pupilas[k].position.z = 1.9 * (k * 2 - 1) + z
	var agora := Time.get_ticks_msec() / 1000.0
	for i in _comidas.size():
		var o := _comidas[i]
		if o.mexido > 0.0 and o.visible and not o.has_meta("voando"):
			if agora - o.mexido > 0.7 and not _ocupado:
				_puxa(o, i)
			elif o.position.length() > 70.0:
				_devolve(o, i)
	if _ocupado or alvo.explodido:
		return
	var p := onde()
	if p.x < 2.6 and p.x > -3.5 and absf(p.z) < 3.2 and p.y < 5.0:
		_come_veiculo()


## Mexeu, vai para a boca: nesta idade acertar a mira não é a graça.
func _puxa(o: Objeto, i: int) -> void:
	_ocupado = true
	o.set_meta("voando", true)
	o.freeze = true
	o.collision_layer = 0
	o.gravity_scale = 1.0
	var de := o.position
	var alto := 4.0 + de.distance_to(BOCA) * 0.18
	var t := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	t.tween_method(func(k: float): o.position = de.lerp(BOCA, k) + Vector3.UP * sin(PI * k) * alto * (1.0 - 0.3 * k), 0.0, 1.0, 0.55 + de.distance_to(BOCA) * 0.012)
	t.tween_callback(func():
		o.visible = false
		var nome: String = o.get_meta("comida")
		comeu[nome] = comeu.get(nome, 0) + 1
		refeicoes += 1
		_mastiga(3)
		await get_tree().create_timer(1.0, true, true).timeout
		_cara(nome, o.has_meta("assada"))
		if nome == COMIDAS[pede]:
			acertou += 1
			Som.toca("palmas", to_global(BALAO), 4.0)
			Som.toca("grito", to_global(BALAO), 2.0)
			for k in 2:
				Efeitos.confete(to_global(BALAO + Vector3.DOWN * k * 4), 90, 15.0)
			pede = (pede + 1 + randi() % (COMIDAS.size() - 1)) % COMIDAS.size()
			_pedido.mesh = _desenho(COMIDAS[pede])
		await get_tree().create_timer(2.2, true, true).timeout
		_normal()
		_devolve(o, i))


func _devolve(o: Objeto, i: int) -> void:
	for m in ["voando", "assada"]:
		if o.has_meta(m):
			o.remove_meta(m)
	o.freeze = true
	o.linear_velocity = Vector3.ZERO
	o.mexido = 0.0
	o.transform = _casa[i]
	o.collision_layer = Objeto.CAMADA
	o.visible = true
	o.get_child(0).scale = Vector3.ONE * 0.1
	create_tween().tween_property(o.get_child(0), "scale", Vector3.ONE, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _mastiga(vezes: int) -> void:
	var t := create_tween()
	for i in vezes:
		t.tween_property(_topo, "position:y", 2.6, 0.13)
		t.tween_callback(Som.toca.bind("caixa", to_global(BOCA), -3.0, 0.7))
		t.tween_property(_topo, "position:y", 4.2, 0.16)


func _pinta(cor: Color, bravo: float, pupila: float) -> void:
	var t := create_tween().set_parallel()
	t.tween_property(_tinta, "albedo_color", cor, 0.25)
	for k in 2:
		t.tween_property(_sobrancelhas[k], "rotation:x", bravo * (k * 2 - 1), 0.2)
		t.tween_property(_pupilas[k], "scale", Vector3.ONE * pupila, 0.2)


func _normal() -> void:
	_pinta(Color(1, 1, 1, 0), 0.0, 1.0)
	_ocupado = false


func _cara(nome: String, assada: bool) -> void:
	var boca := to_global(BOCA + Vector3(2.5, 0.5, 0))
	if assada and nome != "pimenta":
		# assada pelo raio ou pelo disparo: ele adora
		nome = "churrasco"
	match nome:
		"pizza", "churrasco":
			_pinta(Color(1, 0.85, 0.2, 0.15), -0.35, 1.25)
			_dança()
			Som.toca("risada", boca, 3.0)
			Efeitos.confete(boca, 90, 13.0)
		"bolo":
			_pinta(Color(1, 0.5, 0.8, 0.3), -0.35, 1.4)
			_dança()
			Som.toca("palmas", boca, 2.0)
			Efeitos.estrelas(boca, 60)
		"pimenta":
			_pinta(Color(1, 0.1, 0.05, 0.55), 0.5, 0.5)
			Som.toca("foguete", boca, 0.0)
			for i in 4:
				Efeitos.fumaca(boca + global_basis.x * (2.0 + i * 3.0), Color("ff8a1f") if i % 2 else Color("ffd23a"), 5.0)
		"pneu":
			_pinta(Color(0.3, 0.3, 0.35, 0.35), 0.35, 0.8)
			Som.toca("mola", boca, 3.0, 0.6)
			Efeitos.fumaca(boca, Color("8f95a3"), 8.0)
		"melancia":
			_pinta(Color(0.3, 1, 0.4, 0.2), -0.3, 1.2)
			Som.toca("graca", boca, 3.0)
			Efeitos.pecas(boca, [Color("1d2b45"), Color("e5322d")])
			Efeitos.pecas(boca, [Color("e5322d"), Color("2f9a3c")])
		"peixe":
			_pinta(Color(0.3, 0.7, 1, 0.35), 0.0, 1.3)
			Som.toca("agua", boca, 4.0)
			Efeitos.agua(boca, 130, 13.0)
		"bola":
			_pinta(Color(1, 1, 1, 0.1), -0.3, 0.7)
			Som.toca("mola", boca, 4.0)
			_dança()
		"meia":
			_pinta(Color(0.45, 0.8, 0.1, 0.6), 0.55, 0.45)
			Som.toca("pum", boca, 5.0, 0.9)
			Efeitos.fumaca(boca, Color("a5c93a"), 9.0)


func _dança() -> void:
	var t := create_tween()
	for i in 6:
		t.tween_property(_topo, "rotation:x", 0.09 if i % 2 else -0.09, 0.16)
		for k in 2:
			t.parallel().tween_property(_bracos[k], "rotation:x", (-2.4 if i % 2 == k else -1.4) * (k * 2 - 1), 0.16)
	t.tween_property(_topo, "rotation:x", 0.0, 0.1)
	for k in 2:
		t.parallel().tween_property(_bracos[k], "rotation:x", -0.25 * (k * 2 - 1), 0.3)


func _come_veiculo() -> void:
	_ocupado = true
	engoliu += 1
	var v := alvo
	v.explodido = true
	v.velocity = Vector3.ZERO
	v.afasta = 2.6
	_mastiga(4)
	var t := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	t.tween_property(v, "global_position", to_global(Vector3(-0.5, 1.4, 0)), 0.3)
	t.tween_interval(1.1)
	t.tween_callback(func():
		_pinta(Color(0.45, 0.8, 0.1, 0.4), 0.5, 0.5)
		Som.toca("pum", v.global_position, 5.0, 0.7)
		Efeitos.fumaca(to_global(BOCA + Vector3.RIGHT * 3), Color("bfe8a8"), 6.0)
		v.afasta = 1.0
		v.arremessa(to_global(Vector3(48, 1.5, randf_range(-3, 3))), v.rotation.y, _normal, 5.0))
