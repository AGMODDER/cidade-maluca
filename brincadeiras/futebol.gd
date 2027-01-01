class_name Futebol
extends Brincadeira
# Bola enorme no gramado e um gol de cada lado. Quem empurra ganha uma ajudinha na pontaria.

const GOL := 16.5  # do meio até a linha
const BOCA := 5.0  # meia largura
const BOLAS := ["futebol", "melancia", "praia", "queijo"]

var bola: Bola
var gols := 0
var _tipo := 0
var _redes: Array[MeshInstance3D] = []
var _esperando := false


func monta() -> void:
	var trave := Forma.new()
	for s in [-1.0, 1.0]:
		trave.tubo(Color("fbfbf5"), Vector3(0, 2.8, BOCA * s), 0.22, 0.22, 5.6)
	trave.tubo(Color("fbfbf5"), Vector3(0, 5.6, 0), 0.22, 0.22, BOCA * 2 + 0.4, Vector3(PI / 2, 0, 0))
	var rede := Forma.new()
	for i in 11:
		rede.caixa(Color("ffe14a"), Vector3(2.4, 2.7, (i - 5) * 1.0), Vector3(0.07, 5.4, 0.07))
		if i < 6:
			rede.caixa(Color("ffe14a"), Vector3(2.4, i * 1.08, 0), Vector3(0.07, 0.07, 10.0))
			for s in [-1.0, 1.0]:
				rede.caixa(Color("ffe14a"), Vector3(1.2, i * 1.08, BOCA * s), Vector3(2.4, 0.07, 0.07))
	var mt := trave.malha()
	var mr := rede.malha()
	for s in [1.0, -1.0]:
		var t := desenha(mt, Vector3(GOL * s, 0, 0))
		var r := desenha(mr, Vector3(GOL * s, 0, 0))
		if s < 0:
			t.rotation.y = PI
			r.rotation.y = PI
		_redes.append(r)
	_nova_bola()


func _nova_bola() -> void:
	bola = Bola.new()
	bola.campo = self
	bola.monta(BOLAS[_tipo])
	bola.position = Vector3(0, bola.raio + 0.1, 0)
	add_child(bola)
	bola.scale = Vector3.ONE
	_esperando = false
	Som.toca("pop", bola.global_position, -3.0)


func _physics_process(_delta: float) -> void:
	if not acordada() or _esperando:
		return
	var p := bola.position
	if absf(p.x) > GOL + 0.4 and absf(p.x) < GOL + 4.0 and absf(p.z) < BOCA and p.y < 5.6:
		_gol(0 if p.x > 0 else 1)
	elif absf(p.x) > 27.0 or absf(p.z) > 27.0 or p.y < -3.0:
		_troca_bola(0.3)


func _gol(lado: int) -> void:
	gols += 1
	var r := _redes[lado]
	Som.toca("palmas", r.global_position, 4.0)
	Som.toca("botao", r.global_position)
	for s in [-1.0, 1.0]:
		Efeitos.confete(r.to_global(Vector3(0, 6, BOCA * s)), 70, 14.0)
	var t := create_tween()
	t.tween_property(r, "scale:x", 2.0, 0.12)
	t.tween_property(r, "scale:x", 1.0, 1.0).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	bola.linear_velocity *= 0.25
	_tipo = (_tipo + 1) % BOLAS.size()
	_troca_bola(2.0)


func _troca_bola(espera: float) -> void:
	_esperando = true
	await get_tree().create_timer(espera).timeout
	Efeitos.estrelas(bola.global_position, 16)
	bola.queue_free()
	_nova_bola()


class Bola extends Objeto:
	var campo: Futebol
	var raio := 1.8

	func monta(tipo: String) -> void:
		som = "mola"
		mass = 2.0
		raio = {"futebol": 1.8, "melancia": 1.6, "praia": 2.3, "queijo": 1.5}[tipo]
		physics_material_override = PhysicsMaterial.new()
		physics_material_override.bounce = 0.65
		linear_damp = 0.25
		angular_damp = 0.4
		desenha(Fabrica.malha("bola_" + tipo, _desenho.bind(tipo, raio)))
		var s := SphereShape3D.new()
		s.radius = raio
		forma(s)

	func bate(v: Vector3, _quem: Node3D) -> void:
		acorda()
		var rumo := Vector3(v.x, 0, v.z)
		if rumo.length() < 2.0:
			rumo = (global_position - _quem.global_position) if _quem else Vector3.FORWARD
			rumo.y = 0
		var forca := clampf(v.length() * 1.15, 9.0, 27.0)
		rumo = rumo.normalized()
		# o gol para onde ele já ia puxa a bola
		for s in [-1.0, 1.0]:
			var ate: Vector3 = campo.to_global(Vector3((GOL + 1.5) * s, 0, 0)) - global_position
			ate.y = 0
			if rumo.dot(ate.normalized()) > 0.35:
				rumo = rumo.lerp(ate.normalized(), 0.7).normalized()
		linear_velocity = rumo * forca + Vector3.UP * 3.5
		angular_velocity = Vector3.UP.cross(rumo) * forca / raio
		Som.toca(som, global_position)

	static func _desenho(tipo: String, r: float) -> Mesh:
		var f := Forma.new()
		var d := r * 2.0
		match tipo:
			"futebol":
				f.bola(Color("fbfbf5"), Vector3.ZERO, Vector3.ONE * d)
				var g := (1.0 + sqrt(5.0)) / 2.0
				for a in [-1.0, 1.0]:
					for b in [-g, g]:
						for e in [Vector3(0, a, b), Vector3(a, b, 0), Vector3(b, 0, a)]:
							f.bola(Color("1d2b45"), e.normalized() * r * 0.83, Vector3.ONE * r * 0.42)
			"melancia":
				f.bola(Color("2f9e44"), Vector3.ZERO, Vector3.ONE * d)
				for i in 5:
					f.poe(_anel(r), Color("14532d"), Vector3.ZERO, Vector3.ONE, Vector3(PI / 2, i * PI / 5, 0))
			"praia":
				f.bola(Color("fbfbf5"), Vector3.ZERO, Vector3.ONE * d)
				for i in 3:
					f.poe(_anel(r * 1.0), Efeitos.FESTA[i * 2], Vector3.ZERO, Vector3(1, 3, 1), Vector3(PI / 2, i * PI / 3, 0))
			"queijo":
				f.bola(Color("ffd23f"), Vector3.ZERO, Vector3.ONE * d)
				for i in 14:
					var y := 1.0 - 2.0 * (i + 0.5) / 14.0
					f.bola(Color("e0a100"), Vector3(cos(i * 2.4) * sqrt(1 - y * y), y, sin(i * 2.4) * sqrt(1 - y * y)) * r * 0.9, Vector3.ONE * r * (0.25 + (i % 3) * 0.08))
		return f.malha()

	static func _anel(r: float) -> Mesh:
		var t := TorusMesh.new()
		t.inner_radius = r * 0.9
		t.outer_radius = r * 1.03
		t.rings = 28
		t.ring_segments = 8
		return t
