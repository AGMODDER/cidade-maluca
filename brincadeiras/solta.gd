class_name Solta
extends Brincadeira
# A coisa gruda no veículo; o disco verde leva até a plataforma, e na beirada ela cai sozinha. O drone solta quando sobe.

const ALTO := 20.0
const DISCO := Vector3(-3, 0, 0)
const BEIRA := 21.0
const ALVO := Vector3(26, 0, 0)
const COISAS := ["melancia", "presente", "bola", "pneu"]
const GRAVIDADE := 24.0

var caiu := {}
var _coisas: Array[Node3D] = []
var _leva: Node3D
var _solta_em := 0.0
var _caindo := {}  # coisa -> {v, quiques}
var _seta: MeshInstance3D
var _tempo := 0.0


func monta() -> void:
	var f := Forma.new()
	var faces := PackedVector3Array()
	for i in 8:
		f.caixa(Color("ffc928") if i % 2 else Color("ff8a1f"), Vector3(4.0 + i * 2.2, ALTO - 0.2, 0), Vector3(2.2, 0.4, 11))
	for s in [-1.0, 1.0]:
		f.caixa(Color("2457c5"), Vector3(11.7, ALTO + 0.5, 5.5 * s), Vector3(17.6, 1.2, 0.4))
		for x in [4.0, 19.0]:
			for y in 5:
				f.caixa(Color("2457c5") if y % 2 else Color("f7f7f2"), Vector3(x, y * 4.0 + 1.9, 4.8 * s), Vector3(1.1, 4.0, 1.1))
	f.caixa(Color("2457c5"), Vector3(2.9, ALTO + 0.5, 0), Vector3(0.4, 1.2, 11))
	desenha(f.malha())
	var corpo := StaticBody3D.new()
	for q in [[Vector3(11.7, ALTO - 0.3, 0), Vector3(17.6, 0.6, 11)], [Vector3(11.7, ALTO + 1.5, 5.6), Vector3(17.6, 3, 0.4)], [Vector3(11.7, ALTO + 1.5, -5.6), Vector3(17.6, 3, 0.4)], [Vector3(2.9, ALTO + 1.5, 0), Vector3(0.4, 3, 11)]]:
		var b := BoxShape3D.new()
		b.size = q[1]
		var n := CollisionShape3D.new()
		n.shape = b
		n.position = q[0]
		corpo.add_child(n)
	add_child(corpo)
	desenha(Forma.new().tubo(Color("35b44a"), Vector3(0, 0.08, 0), 3.8, 3.6, 0.16).anel(Color("f7f7f2"), Vector3(0, 0.18, 0), 3.0, 3.5, 0.5).malha(), DISCO)
	_seta = desenha(Forma.new().tubo(Color("35b44a"), Vector3.ZERO, 0.5, 0.5, 2.0).tubo(Color("35b44a"), Vector3(0, 1.8, 0), 1.3, 0.0, 1.7).malha(), DISCO + Vector3.UP * 4.5)
	var a := Forma.new()
	for i in 4:
		a.tubo([Color("e5322d"), Color("f7f7f2")][i % 2], Vector3(0, 0.03 + i * 0.03, 0), 6.0 - i * 1.6, 6.0 - i * 1.6, 0.06)
	desenha(a.malha(), ALVO)
	for i in COISAS.size():
		_coisas.append(desenha(_desenho(COISAS[i]), _casa(i)))


func _casa(i: int) -> Vector3:
	return Vector3(-26 + (i / 2) * 9, 1.4, 3.2 if i % 2 else -3.2)


func _desenho(nome: String) -> Mesh:
	return Fabrica.malha("solta_" + nome, func():
		var f := Forma.new()
		match nome:
			"melancia":
				f.bola(Color("2f9a3c"), Vector3.ZERO, Vector3(3.4, 2.8, 2.8))
				for i in 8:
					f.caixa(Color("1c6b2a"), Vector3(0, cos(i * TAU / 8), sin(i * TAU / 8)) * 1.3, Vector3(2.2, 0.16, 0.3), Vector3(i * TAU / 8, 0, 0))
			"presente":
				f.caixa(Color("8a4fe0"), Vector3.ZERO, Vector3.ONE * 2.4).caixa(Color("ffc928"), Vector3.ZERO, Vector3(0.5, 2.44, 2.44)).caixa(Color("ffc928"), Vector3.ZERO, Vector3(2.44, 2.44, 0.5))
				for s in [-1.0, 1.0]:
					f.bola(Color("ffc928"), Vector3(0.5 * s, 1.5, 0), Vector3(1.0, 0.7, 0.5))
			"bola":
				f.bola(Color("ff3b3b"), Vector3.ZERO, Vector3.ONE * 2.8).tubo(Color.WHITE, Vector3.ZERO, 1.42, 1.42, 0.5).bola(Color("2f7de1"), Vector3(0, 1.1, 0), Vector3(1.5, 0.7, 1.5)).bola(Color("2f7de1"), Vector3(0, -1.1, 0), Vector3(1.5, 0.7, 1.5))
			"pneu": f.anel(Color("2b2f3a"), Vector3.ZERO, 0.8, 1.7, 1.2).tubo(Color("ffc928"), Vector3.ZERO, 0.85, 0.85, 0.5)
		return f.malha())


func _physics_process(delta: float) -> void:
	if not acordada():
		return
	_tempo += delta
	_seta.position.y = 4.5 + sin(_tempo * 3.0) * 0.6
	_seta.rotation.y = _tempo
	_cai(delta)
	var p := onde()
	if _leva:
		_leva.global_position = _leva.global_position.lerp(alvo.global_transform * Vector3(0, 3.0 if alvo is not Drone else -2.0, 0), 1.0 - exp(-18.0 * delta))
		_leva.rotation.z = sin(_tempo * 6.0) * 0.08
		var alto := p.y > ALTO - 2.0
		if alvo is Drone:
			_solta_em = _solta_em + delta if alto else 0.0
			if _solta_em > 0.9:
				_larga()
		elif alto and p.x > BEIRA - 5.0 and not alvo.explodido:
			_larga()
		elif alvo.explodido and not alvo.voando_longe and not alvo.get_node("Corpo").visible or p.length() > PERTO - 15.0:
			_larga()
	elif not alvo.explodido:
		for o in _coisas:
			if not _caindo.has(o) and o.visible and p.distance_to(o.position) < 2.0 + alvo.alcance:
				_leva = o
				_solta_em = 0.0
				Som.toca("plop", alvo.global_position, 3.0)
				Efeitos.estrelas(o.global_position, 12)
				break
	if alvo is not Drone and not alvo.explodido and Vector2(p.x - DISCO.x, p.z).length() < 3.4 and p.y < 3.0:
		Som.toca("mola", alvo.global_position, 2.0)
		alvo.arremessa(to_global(Vector3(7.5, ALTO + 1.2, 0)), global_rotation.y - PI / 2, Callable(), 4.0)


func _larga() -> void:
	# sai com parte da velocidade, para cair perto do alvo pintado no chão
	var v := global_basis.inverse() * alvo.velocity * 0.35
	if alvo is not Drone:
		v.x = maxf(v.x, 7.0)
	_caindo[_leva] = {v = v, quiques = 0}
	_leva = null
	Som.toca("graca", alvo.global_position)


func _cai(delta: float) -> void:
	for o: MeshInstance3D in _caindo.keys():
		var c: Dictionary = _caindo[o]
		if c.has("espera"):
			c.espera -= delta
			if c.espera <= 0.0:
				_caindo.erase(o)
				o.position = _casa(_coisas.find(o))
				o.rotation = Vector3.ZERO
				o.visible = true
			continue
		c.v.y -= GRAVIDADE * delta
		o.position += c.v * delta
		o.rotate_x(3.0 * delta)
		# em cima da plataforma ela não atravessa
		var chao := 1.3
		if o.position.x > 3.0 and o.position.x < 20.5 and absf(o.position.z) < 5.5 and o.position.y > ALTO - 1.0:
			chao = ALTO + 1.3
		if o.position.y > chao or c.v.y > 0.0:
			continue
		o.position.y = chao
		_bateu(o, c, chao > ALTO)


func _bateu(o: MeshInstance3D, c: Dictionary, na_plataforma: bool) -> void:
	var nome: String = COISAS[_coisas.find(o)]
	var onde_ := o.global_position
	if na_plataforma:
		c.v = Vector3(8.0, 6.0, 0.0)
		Som.toca("mola", onde_)
		return
	caiu[nome] = true
	if c.quiques == 0:
		for q: Objeto in alvo._procura(onde_, 9.0, Objeto.CAMADA, 16):
			q.bum(onde_, 14.0)
	match nome:
		"melancia":
			Som.toca("agua", onde_, 5.0, 0.7)
			Efeitos.pecas(onde_, [Color("e5322d"), Color("ff6f6f")])
			Efeitos.pecas(onde_, [Color("2f9a3c"), Color("1d2b45")])
			Efeitos.fumaca(onde_, Color("ff8f8f"), 6.0)
			_some(o, c)
		"presente":
			Som.toca("caixa", onde_, 4.0)
			Som.toca("palmas", onde_)
			Efeitos.confete(onde_, 140, 16.0)
			_some(o, c)
		"bola", "pneu":
			c.quiques += 1
			Som.toca("mola", onde_, 4.0 - c.quiques, 0.8 + c.quiques * 0.1)
			Efeitos.fumaca(onde_ + Vector3.DOWN, Color("e8e0d2"), 3.0)
			c.v.y = (19.0 if nome == "bola" else 11.0) * pow(0.78, c.quiques - 1)
			if nome == "pneu":
				c.v.x = 9.0
			if c.quiques > 6:
				_some(o, c)


func _some(o: MeshInstance3D, c: Dictionary) -> void:
	o.visible = false
	c.espera = 3.0
