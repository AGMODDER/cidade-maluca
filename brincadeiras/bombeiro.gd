class_name Bombeiro
extends Brincadeira
# Fogueiras de brinquedo. Segurou o botão de tiro, sai água: o fogo vira vapor, flor gigante ou espuma.

const QUANTAS := 6
const AGUA := 7  # gotas para apagar
const ACENDE := 14.0
const TORRE := Vector3(32, 0, 5.2)
const CARONA := 8.0

var apagou := 0
var viraram := {}
var fogos: Array[Alvo] = []
var salvou := 0
var _tempo := 0.0
var _gato: MeshInstance3D
var _carona := 0.0  # segundos que o gato ainda passeia em cima do veículo
var _pulando := false
var _sirene: MeshInstance3D
var _calada := 0.0


func monta() -> void:
	# casinha alta com um gato preso no telhado
	var t := Forma.new().caixa(Color("ffd24a"), TORRE + Vector3(0, 2.2, 0), Vector3(3.4, 4.4, 3.0)).caixa(Color("e5322d"), TORRE + Vector3(0, 4.6, 0), Vector3(4.0, 0.5, 3.6))
	for x in [-0.8, 0.8]:
		t.caixa(Color("2fb5ff"), TORRE + Vector3(x, 2.8, -1.52), Vector3(0.9, 1.1, 0.1))
	t.caixa(Color("8a5a3c"), TORRE + Vector3(0, 0.9, -1.52), Vector3(1.0, 1.8, 0.12))
	desenha(t.malha())
	_gato = desenha(Surpresas.bicho("gato"))
	_gato.top_level = true
	_sirene = desenha(Fabrica.malha("sirene", func():
		return Forma.new().caixa(Color("1d2b45"), Vector3(0, 0, 0), Vector3(1.1, 0.12, 0.5)).bola(Color("ff3b3b"), Vector3(-0.3, 0.16, 0), Vector3(0.45, 0.4, 0.45)).bola(Color("2f7bff"), Vector3(0.3, 0.16, 0), Vector3(0.45, 0.4, 0.45)).malha()))
	_sirene.top_level = true
	_sirene.visible = false
	for i in QUANTAS:
		var a := Alvo.new()
		a.agua = true
		a.position = Vector3((i - 2.5) * 11.0, 0, 3.6 if i % 2 else -3.6)
		a.set_meta("falta", AGUA)
		add_child(a)
		fogos.append(a)
		_peca(a, "lenha")
		for k in 3:
			_peca(a, "chama%d" % k).name = "chama%d" % k
		for r in ["flor", "espuma"]:
			var m := _peca(a, r)
			m.name = r
			m.visible = false
		a.acertado.connect(_molhou.bind(a, i))


func _peca(pai: Node3D, nome: String) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = Fabrica.malha("bombeiro_" + nome, func():
		var f := Forma.new()
		match nome:
			"lenha":
				for i in 5:
					f.tubo(Color("8a5a2a"), Vector3(cos(i * TAU / 5), 0.5, sin(i * TAU / 5)) * Vector3(0.7, 0.6, 0.7), 0.24, 0.2, 2.2, Vector3(0.9 * sin(i * TAU / 5), 0, -0.9 * cos(i * TAU / 5)))
				for i in 9:
					f.bola(Color("9aa3b2"), Vector3(cos(i * TAU / 9) * 1.9, 0.2, sin(i * TAU / 9) * 1.9), Vector3(0.9, 0.6, 0.9))
			"chama0": f.bola(Color("ff5a1f"), Vector3(0, 1.5, 0), Vector3(2.5, 2.2, 2.5)).tubo(Color("ff5a1f"), Vector3(0, 3.0, 0), 1.0, 0.0, 2.4)
			"chama1": f.bola(Color("ff9a1f"), Vector3(0.5, 1.3, 0.7), Vector3(1.7, 1.7, 1.7)).tubo(Color("ff9a1f"), Vector3(0.6, 2.4, 0.8), 0.7, 0.0, 1.9).bola(Color("ff9a1f"), Vector3(-0.7, 1.2, 0.6), Vector3(1.5, 1.5, 1.5)).tubo(Color("ff9a1f"), Vector3(-0.8, 2.1, 0.6), 0.6, 0.0, 1.6)
			"chama2":
				f.bola(Color("ffe14a"), Vector3(0, 1.1, 0), Vector3(2.2, 1.5, 2.4)).tubo(Color("ffe14a"), Vector3(0.1, 2.0, 1.0), 0.45, 0.0, 1.4).tubo(Color("ffe14a"), Vector3(0.1, 2.0, -1.0), 0.45, 0.0, 1.4)
				for s in [-1.0, 1.0]:
					for z in [-1.0, 1.0]:
						f.bola(Color("1d2b45"), Vector3(0.95 * z, 1.5, 0.35 * s), Vector3(0.3, 0.5, 0.3))
			"flor":
				f.tubo(Color("35b44a"), Vector3(0, 2.0, 0), 0.22, 0.18, 4.0).bola(Color("35b44a"), Vector3(0.8, 1.3, 0), Vector3(1.5, 0.25, 0.7)).bola(Color("35b44a"), Vector3(-0.8, 1.8, 0), Vector3(1.5, 0.25, 0.7))
				for i in 8:
					f.bola(Color("ff6fb5") if i % 2 else Color("ffd0ea"), Vector3(0, 4.3 + sin(i * TAU / 8) * 1.3, cos(i * TAU / 8) * 1.3), Vector3(0.5, 1.5, 1.5))
				f.bola(Color("ffc928"), Vector3(0, 4.3, 0), Vector3(1.0, 1.7, 1.7))
				for x in [-0.5, 0.5]:
					for s in [-1.0, 1.0]:
						f.bola(Color("1d2b45"), Vector3(x, 4.5, 0.32 * s), Vector3(0.2, 0.4, 0.26))
			"espuma":
				for i in 20:
					var r := sqrt(i / 20.0) * 2.4
					f.bola(Color("fbfdff") if i % 3 else Color("bfe6ff"), Vector3(cos(i * 2.4) * r, 1.7 - r * 0.55, sin(i * 2.4) * r), Vector3.ONE * (1.2 + (i % 3) * 0.3))
		return f.malha())
	m.visibility_range_end = 260.0
	pai.add_child(m)
	return m


func _physics_process(delta: float) -> void:
	if _construida:
		_leva_gato(delta)
	if not acordada():
		if _sirene:
			_sirene.visible = false
		return
	# perto do fogo, qualquer veículo vira carro de bombeiro
	_calada = maxf(_calada - delta, 0.0)
	_sirene.visible = onde().length() < 62.0 and alvo.get_node("Corpo").visible and not alvo.voando_longe
	if _sirene.visible:
		_sirene.global_position = alvo.global_position + alvo.global_basis.y * 1.15 * alvo.tamanho
		_sirene.rotation.y = alvo.global_rotation.y
		if _calada <= 0.0 and fogos.any(func(f): return f.vivo):
			_calada = 25.0
			Som.toca("sirene", alvo.global_position, -3.0, 1.0)
	_tempo += delta
	var p := onde()
	for i in fogos.size():
		var a := fogos[i]
		if a.vivo:
			var f: float = 0.45 + 0.55 * a.get_meta("falta") / AGUA
			for k in 3:
				# dança devagar, sem piscar
				var c: Node3D = a.get_node("chama%d" % k)
				c.scale = Vector3(f, f * (1.0 + 0.16 * sin(_tempo * (5.0 + k) + i * 2.0 + k)), f)
				c.rotation.y = sin(_tempo * 1.7 + k * 2.0 + i) * 0.5
			if not alvo.explodido and p.distance_to(a.position) < 2.6:
				# passou por cima: também apaga, sem machucar
				a.set_meta("falta", 1)
				_molhou("", a, i)
		else:
			a.set_meta("volta", a.get_meta("volta") - delta)
			if a.get_meta("volta") <= 0.0 and p.distance_to(a.position) > 9.0:
				_acende(a)


func _molhou(_nome: String, a: Alvo, i: int) -> void:
	if not a.vivo:
		return
	a.set_meta("falta", a.get_meta("falta") - 1)
	if a.get_meta("falta") > 0:
		return
	a.vivo = false
	a.set_meta("volta", ACENDE)
	apagou += 1
	for k in 3:
		a.get_node("chama%d" % k).visible = false
	var onde_ := a.global_position + Vector3.UP * 1.5
	var vira: String = ["vapor", "flor", "espuma"][(apagou + i) % 3]
	viraram[vira] = true
	Efeitos.fumaca(onde_, Color.WHITE, 6.0)
	if vira == "vapor":
		Efeitos.fumaca(onde_ + Vector3.UP * 3, Efeitos.FESTA.pick_random().lightened(0.4), 9.0)
		Som.toca("foguete", onde_, -6.0, 1.6)
	else:
		Som.toca("graca" if vira == "flor" else "plop", onde_, 3.0)
		var m: Node3D = a.get_node(vira)
		m.visible = true
		m.scale = Vector3.ONE * 0.05
		create_tween().tween_property(m, "scale", Vector3.ONE, 0.9).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	if apagou % 3 == 0:
		_salva()
	if fogos.all(func(f): return not f.vivo):
		Som.toca("palmas", global_position, 4.0)
		Efeitos.agua(global_position + Vector3.UP * 4, 180, 18.0)
		Efeitos.confete(global_position + Vector3.UP * 6, 120, 15.0)


## Três fogueiras apagadas: o gato pula do telhado para o veículo e passeia um pouco.
func _salva() -> void:
	if _carona > 0.0 or _pulando:
		return
	_pulando = true
	salvou += 1
	var de := _gato.global_position
	Som.toca("miau", de, 5.0)
	var t := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	t.tween_method(func(k: float): _gato.global_position = de.lerp(_em_cima(), k) + Vector3.UP * sin(k * PI) * 7.0, 0.0, 1.0, 1.1)
	t.tween_callback(func():
		_pulando = false
		_carona = CARONA
		Som.toca("miau", _gato.global_position, 4.0)
		Som.toca("palmas", _gato.global_position, 2.0)
		Efeitos.confete(_gato.global_position + Vector3.UP, 90, 13.0))


func _em_cima() -> Vector3:
	return alvo.global_position + alvo.global_basis.y * 1.2 * alvo.tamanho


func _leva_gato(delta: float) -> void:
	if _pulando or alvo == null:
		return
	if _carona > 0.0:
		_carona -= delta
		_gato.scale = Vector3.ONE * 0.55  # menor, para não tapar a rua
		_gato.global_position = _em_cima() + Vector3.UP * 0.15 * absf(sin(_carona * 6.0))
		_gato.rotation.y = alvo.global_rotation.y
		if _carona <= 0.0:
			Efeitos.estrelas(_gato.global_position, 20)
			Som.toca("miau", _gato.global_position, 2.0)
		return
	# no telhado, olhando para ele
	_gato.scale = Vector3.ONE
	_gato.global_position = to_global(TORRE + Vector3(0, 4.85, 0))
	_gato.rotation.y = atan2(_gato.global_position.x - alvo.global_position.x, _gato.global_position.z - alvo.global_position.z)


func _acende(a: Alvo) -> void:
	a.vivo = true
	a.set_meta("falta", AGUA)
	for k in 3:
		a.get_node("chama%d" % k).visible = true
	a.get_node("flor").visible = false
	a.get_node("espuma").visible = false
	Som.toca("plop", a.global_position)
