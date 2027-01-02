class_name Lixo
extends Carga
# Rua cheia de lixo. Ele junta, chega perto e o caminhão-bicho engole tudo, arrota e dança; a rua fica com flores.

const CAMINHAO := Vector3(18, 0, -3.0)
const QUANTOS := 8
const FICA := 9.0

var limpou := 0
var engoliu := 0
var _caminhao: Node3D
var _tampa: MeshInstance3D
var _flores: Array[MeshInstance3D] = []
var _conta := 0.0


func monta() -> void:
	menor = 0.45
	_caminhao = Node3D.new()
	_caminhao.position = CAMINHAO
	add_child(_caminhao)
	var v := Color("3ccf5a")
	var e := Color("1d2b45")
	var am := Color("ffc928")
	# a boca fica atrás, virada para ele
	var f := Forma.new().caixa(v, Vector3(0.6, 2.9, 0), Vector3(6.4, 3.8, 4.0)).caixa(e, Vector3(-2.62, 2.3, 0), Vector3(0.1, 2.2, 3.2)).bola(Color("ff6f8a"), Vector3(-2.7, 1.5, 0), Vector3(1.2, 0.35, 1.8))
	f.caixa(am, Vector3(5.0, 2.3, 0), Vector3(2.4, 2.8, 3.8)).caixa(Color("8fd3ff"), Vector3(6.22, 2.8, 0), Vector3(0.1, 1.2, 3.0)).caixa(e, Vector3(1.8, 0.9, 0), Vector3(8.8, 0.4, 3.0))
	for s in [-1.0, 1.0]:
		f.bola(Color.WHITE, Vector3(-2.6, 4.3, 0.9 * s), Vector3(0.7, 1.4, 1.3)).bola(e, Vector3(-2.95, 4.2, 0.85 * s), Vector3(0.3, 0.7, 0.6))
		for x in [-1.2, 1.2, 4.8]:
			f.tubo(e, Vector3(x, 0.75, 1.9 * s), 0.75, 0.75, 0.5, Vector3(PI / 2, 0, 0)).tubo(am, Vector3(x, 0.75, 1.9 * s), 0.35, 0.35, 0.56, Vector3(PI / 2, 0, 0))
	_peca(f.malha())
	var d := Forma.new().caixa(am, Vector3.ZERO, Vector3(0.5, 0.5, 3.8))
	for i in 5:
		d.caixa(Color.WHITE, Vector3(0, -0.4, (i - 2) * 0.68), Vector3(0.3, 0.5, 0.5))
	_tampa = _peca(d.malha())
	_tampa.position = Vector3(-2.75, 3.5, 0)
	_solido(CAMINHAO + Vector3(1.6, 2.2, 0), Vector3(8.4, 4.4, 4.0))
	for i in QUANTOS:
		_cargas.append(desenha(_desenho(i % 4), _lugar(i)))
		var flor := desenha(Fabrica.malha("lixo_flor%d" % (i % 3), func():
			var g := Forma.new().tubo(Color("35b44a"), Vector3(0, 0.7, 0), 0.09, 0.07, 1.4)
			for k in 6:
				g.bola([Color("ff4fa8"), Color("2fb5ff"), Color("ff8a1f")][i % 3], Vector3(0, 1.5 + sin(k * TAU / 6) * 0.42, cos(k * TAU / 6) * 0.42), Vector3(0.25, 0.5, 0.5))
			return g.bola(Color("ffe14a"), Vector3(0, 1.5, 0), Vector3(0.45, 0.5, 0.5)).malha()), _lugar(i))
		flor.visible = false
		_flores.append(flor)


func _peca(m: Mesh) -> MeshInstance3D:
	var i := MeshInstance3D.new()
	i.mesh = m
	i.visibility_range_end = 260.0
	_caminhao.add_child(i)
	return i


func _lugar(i: int) -> Vector3:
	return Vector3(-24 + i * 3.7, 0, [2.6, -2.4, 0.4, -3.2][i % 4])


static func _desenho(i: int) -> Mesh:
	return Fabrica.malha("lixo%d" % i, func():
		var f := Forma.new()
		var b := Color("fbfbf5")
		match i:
			0, 2:
				# saco com cara de sono
				var c := Color("4a5a78") if i == 0 else Color("8a4fe0")
				f.bola(c, Vector3(0, 0.75, 0), Vector3(1.7, 1.6, 1.7)).tubo(c, Vector3(0, 1.65, 0), 0.2, 0.45, 0.5).anel(Color("ffe14a"), Vector3(0, 1.5, 0), 0.14, 0.3)
				for s in [-1.0, 1.0]:
					f.bola(b, Vector3(-0.72, 0.95, 0.3 * s), Vector3(0.3, 0.4, 0.35)).bola(Color("1d2b45"), Vector3(-0.85, 0.9, 0.3 * s), Vector3(0.14, 0.2, 0.18))
			1:
				# casca de banana
				for k in 4:
					f.caixa(Color("ffe14a"), Vector3(cos(k * PI / 2) * 0.6, 0.35, sin(k * PI / 2) * 0.6), Vector3(1.3, 0.35, 0.5), Vector3(0, -k * PI / 2, -0.45))
				f.tubo(Color("ffe14a"), Vector3(0, 0.9, 0), 0.4, 0.15, 1.0).bola(Color("8a5a3c"), Vector3(0, 1.4, 0), Vector3.ONE * 0.3)
			3:
				# espinha de peixe
				f.caixa(b, Vector3(0, 0.7, 0), Vector3(0.18, 0.18, 1.9)).bola(b, Vector3(0, 0.8, -1.1), Vector3(0.5, 0.9, 0.9)).bola(Color("1d2b45"), Vector3(-0.25, 0.95, -1.15), Vector3.ONE * 0.22)
				for k in 4:
					f.caixa(b, Vector3(0, 0.7, -0.35 + k * 0.4), Vector3(0.14, 1.1 - k * 0.18, 0.14))
				f.tubo(b, Vector3(0, 0.7, 1.1), 0.6, 0.0, 0.6, Vector3(-PI / 2, 0, 0))
		return f.malha())


func _physics_process(delta: float) -> void:
	if not _carrega(delta):
		return
	var p := onde()
	_conta = maxf(_conta - delta, 0.0)
	if engoliu == QUANTOS:
		if _conta <= 0.0 and p.length() > 14.0:
			_suja()
		return
	_apanha()
	if not levando.is_empty() and _conta <= 0.0 and Vector2(p.x - CAMINHAO.x + 4.0, p.z - CAMINHAO.z).length() < 10.5:
		_engole()


func _engole() -> void:
	_conta = 0.32
	var c: MeshInstance3D = levando.pop_back()
	c.set_meta("entregue", true)
	create_tween().tween_property(_tampa, "position:y", 4.0, 0.1)
	_joga(c, CAMINHAO + Vector3(-2.0, 2.2, 0), 0.4, func():
		c.visible = false
		engoliu += 1
		_tampa.position.y = 3.5
		var t := create_tween()
		t.tween_property(_caminhao, "scale", Vector3(0.94, 1.1, 1.1), 0.08)
		t.tween_property(_caminhao, "scale", Vector3.ONE, 0.14)
		Som.toca("nota", to_global(CAMINHAO), 1.0, 0.8 + engoliu * 0.1)
		if engoliu == QUANTOS:
			Som.toca("pum", to_global(CAMINHAO), 4.0, 0.7)
			Efeitos.fumaca(to_global(CAMINHAO + Vector3(-4, 3, 0)), Color("bfe8a8"), 5.0)
		if engoliu == QUANTOS:
			_limpa())


func _limpa() -> void:
	limpou += 1
	_conta = FICA
	Som.toca("palmas", to_global(CAMINHAO), 4.0)
	Som.toca("buzina", to_global(CAMINHAO), 2.0, 0.7)
	Efeitos.confete(to_global(CAMINHAO + Vector3.UP * 6), 130, 15.0)
	_quica(_caminhao)
	for f in _flores:
		f.visible = true
		f.scale = Vector3.ONE * 0.1
		f.create_tween().tween_property(f, "scale", Vector3.ONE, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _suja() -> void:
	engoliu = 0
	for i in QUANTOS:
		_flores[i].visible = false
		_volta(i)
	Som.toca("pop", global_position, 2.0)
