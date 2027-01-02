class_name Sorvete
extends Carga
# Passou na barraca, ganha uma pilha de sorvetes; passou perto de cada criança, o sorvete voa para ela, que pula de alegria.

const BARRACA := Vector3(-20, 0, -6.5)
const QUANTOS := 5
const FICA := 8.0

var serviu := 0
var servidos := 0
var _gente: Array[Node3D] = []
var _tempo := 0.0
var _conta := 0.0


func monta() -> void:
	menor = 0.8
	var r := Color("ff9fc0")
	var b := Color("fbfbf5")
	var f := Forma.new().caixa(r, BARRACA + Vector3(0, 1.2, 0), Vector3(5, 2.4, 2.6)).caixa(b, BARRACA + Vector3(0, 2.5, 0), Vector3(5.4, 0.25, 3.0))
	for i in 7:
		f.caixa(r if i % 2 else b, BARRACA + Vector3((i - 3) * 0.85, 5.0, 0.3), Vector3(0.85, 0.3, 3.8), Vector3(0.25, 0, 0))
	for s in [-1.0, 1.0]:
		f.tubo(Color("2fb5ff"), BARRACA + Vector3(2.6 * s, 3.7, 1.2), 0.12, 0.12, 2.6)
	# a faixa no chão mostra onde passar
	for i in 6:
		f.caixa(r if i % 2 else b, Vector3(BARRACA.x + (i - 2.5) * 1.3, 0.04, 0), Vector3(1.3, 0.06, 9.0))
	desenha(f.malha())
	desenha(casquinha(0), BARRACA + Vector3(0, 5.6, 0)).scale = Vector3.ONE * 3.0
	_solido(BARRACA + Vector3.UP * 1.3, Vector3(5, 2.6, 2.6))
	for i in QUANTOS:
		var c := desenha(casquinha(i), _lugar(i))
		_cargas.append(c)
		var g := Node3D.new()
		g.position = _vaga(i)
		add_child(g)
		var cor: Color = Efeitos.FESTA[(i + 2) % 7]
		for parte in ["corpo", "braco"]:
			var m := MeshInstance3D.new()
			m.mesh = Fabrica.malha("boneco_%s%s" % [parte, cor.to_html()], Passageiro._desenho.bind(parte, cor))
			m.visibility_range_end = 200.0
			g.add_child(m)
		g.get_child(1).position = Vector3(0.42, 1.05, 0)
		# um balãozinho com o sorvete que ela quer
		var balao := MeshInstance3D.new()
		balao.mesh = Fabrica.malha("sorvete_balao%d" % i, func():
			return Forma.new().bola(b, Vector3(0, 0, 0.3), Vector3(2.0, 2.0, 0.4)).bola(b, Vector3(0.7, -1.2, 0.3), Vector3.ONE * 0.4).soma(casquinha(i), Transform3D(Basis.from_scale(Vector3.ONE * 0.85), Vector3(0, -0.75, -0.1)), Color.WHITE).malha())
		balao.position.y = 3.7
		g.add_child(balao)
		g.scale = Vector3.ONE * 1.25
		_gente.append(g)


func _lugar(i: int) -> Vector3:
	return BARRACA + Vector3((i - 2) * 0.9, 2.6, 0.9)


func _vaga(i: int) -> Vector3:
	return Vector3(-4 + i * 7.0, 0, 4.9 if i % 2 else -4.9)


static func casquinha(i: int) -> Mesh:
	return Fabrica.malha("casquinha%d" % i, func():
		var cor: Color = [Color("ff8fc0"), Color("8a5a3c"), Color("7fe0a8"), Color("ffe48a"), Color("8fc8ff")][i]
		var f := Forma.new().tubo(Color("d9953f"), Vector3(0, 0.45, 0), 0.06, 0.38, 0.9).bola(cor, Vector3(0, 1.05, 0), Vector3.ONE * 0.95).bola(cor.lightened(0.35), Vector3(0, 1.6, 0), Vector3.ONE * 0.7)
		return f.bola(Color("e5322d"), Vector3(0, 2.0, 0), Vector3.ONE * 0.28).malha())


func _physics_process(delta: float) -> void:
	var anda := _carrega(delta)
	if alvo == null or not _construida or onde().length() > PERTO:
		return
	_tempo += delta
	_conta = maxf(_conta - delta, 0.0)
	var p := onde()
	for i in QUANTOS:
		var g := _gente[i]
		var feliz: bool = _cargas[i].has_meta("entregue")
		g.rotation.y = atan2(g.position.x - p.x, g.position.z - p.z)
		g.get_child(1).rotation.z = -0.5 + sin(_tempo * 7.0 + i) * 0.5
		g.position.y = absf(sin(_tempo * 6.0 + i)) * 0.9 if feliz else 0.0
		g.get_child(2).visible = not feliz
		if feliz and not _cargas[i].has_meta("voando"):
			_cargas[i].position = g.position + g.basis * Vector3(-0.75, 1.1, -0.3)
	if not anda:
		return
	if servidos == QUANTOS:
		if _conta <= 0.0 and p.length() > 14.0:
			_recomeca()
		return
	if levando.size() + servidos < QUANTOS and absf(p.x - BARRACA.x) < 4.5 and absf(p.z) < 7.0 and p.y < 6.0:
		for c in _cargas:
			if c not in levando and not c.has_meta("entregue"):
				levando.append(c)
				c.scale = Vector3.ONE * menor
		Som.toca("plop", alvo.global_position, 3.0)
		Som.toca("risada", alvo.global_position)
		Efeitos.estrelas(alvo.global_position + Vector3.UP * 2, 30)
	for c in levando.duplicate():
		var i := _cargas.find(c)
		if Vector2(p.x - _vaga(i).x, p.z - _vaga(i).z).length() < 7.5 and p.y < 7.0:
			_serve(i)


func _serve(i: int) -> void:
	var c := _cargas[i]
	levando.erase(c)
	c.set_meta("voando", true)
	_joga(c, _vaga(i) + Vector3.UP * 1.5, 0.4, func():
		c.remove_meta("voando")
		c.set_meta("entregue", true)
		servidos += 1
		Som.toca("risada", c.global_position, 3.0, 1.2)
		Som.toca("nota", c.global_position, 1.0, 0.8 + servidos * 0.15)
		Efeitos.estrelas(c.global_position, 25)
		if servidos == QUANTOS:
			serviu += 1
			_conta = FICA
			Som.toca("palmas", c.global_position, 4.0)
			for k in 2:
				Efeitos.confete(to_global(_vaga(1 + k * 2) + Vector3.UP * 4), 80, 14.0))


func _recomeca() -> void:
	servidos = 0
	for i in QUANTOS:
		_volta(i)
