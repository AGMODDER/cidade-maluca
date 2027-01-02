class_name Bichinhos
extends Carga
# Três bichos perdidos na rua e três casinhas, cada uma com a cara do dono no telhado. Sobe no veículo e pula para dentro quando passa em casa.

const QUANTOS := 3
const FICA := 8.0

var em_casa := 0
var chegaram := 0
var _casas: Array[Node3D] = []
var _setas: Array[MeshInstance3D] = []
var _rodada := 0
var _tempo := 0.0
var _conta := 0.0


func monta() -> void:
	menor = 0.6
	for i in QUANTOS:
		_cargas.append(desenha(Surpresas.bicho(_quem(i)), _lugar(i)))
		var n := Node3D.new()
		n.position = _casinha(i)
		n.rotation.y = 0.0 if n.position.z > 0.0 else PI  # a porta dá para a rua
		add_child(n)
		_casas.append(n)
		for m in [Fabrica.malha("casinha%d" % i, _desenho.bind(i)), Surpresas.bicho(_quem(i))]:
			var q := MeshInstance3D.new()
			q.mesh = m
			q.visibility_range_end = 260.0
			n.add_child(q)
		n.get_child(1).position.y = 5.0
		_solido(_casinha(i) + Vector3.UP * 1.6, Vector3(3.6, 3.2, 3.0))
		var s := desenha(Fabrica.malha("casinha_seta", desenho_seta), _casinha(i))
		s.visible = false
		_setas.append(s)


func _quem(i: int) -> String:
	return Surpresas.BICHOS.keys()[(i + _rodada * QUANTOS) % Surpresas.BICHOS.size()]


func _lugar(i: int) -> Vector3:
	return Vector3(-22 + i * 7.0, 0, [2.2, -2.2, 1.6][i])


func _casinha(i: int) -> Vector3:
	return Vector3(12 + i * 8.5, 0, -6.4 if i % 2 else 6.4)


static func _desenho(i: int) -> Mesh:
	var cor: Color = [Color("ffd24a"), Color("8fd3ff"), Color("ff9fc0")][i]
	var f := Forma.new().caixa(cor, Vector3(0, 1.5, 0), Vector3(3.6, 3.0, 3.0)).tubo(Color("1d2b45"), Vector3(0, 1.1, -1.5), 0.85, 0.85, 0.1, Vector3(PI / 2, 0, 0)).caixa(Color("1d2b45"), Vector3(0, 0.55, -1.5), Vector3(1.7, 1.1, 0.1))
	var p := PrismMesh.new()
	p.size = Vector3(4.4, 1.8, 3.5)
	return f.poe(p, Color("e5322d"), Vector3(0, 3.9, 0)).caixa(Color("fbfbf5"), Vector3(0, 4.95, 0), Vector3(1.6, 0.2, 1.6)).malha()


static func desenho_seta() -> Mesh:
	return Forma.new().tubo(Color("35d04f"), Vector3.ZERO, 0.0, 1.5, 1.8).tubo(Color("35d04f"), Vector3(0, 1.7, 0), 0.6, 0.6, 1.8).malha()


func _apanhou(c: MeshInstance3D) -> void:
	Som.toca(Surpresas.BICHOS[_quem(_cargas.find(c))], alvo.global_position, 4.0)


func _physics_process(delta: float) -> void:
	var anda := _carrega(delta)
	if alvo == null or not _construida or onde().length() > PERTO:
		return
	_tempo += delta
	_conta = maxf(_conta - delta, 0.0)
	var p := onde()
	for i in QUANTOS:
		var c := _cargas[i]
		# a seta pula em cima da casa de quem está no veículo
		_setas[i].visible = c in levando
		_setas[i].position.y = 9.6 + absf(sin(_tempo * 5.0)) * 1.2
		if c in levando or c.has_meta("voando"):
			continue
		var feliz := c.has_meta("entregue")
		c.position.y = absf(sin(_tempo * (6.0 if feliz else 3.0) + i)) * (0.9 if feliz else 0.35)
		c.rotation.y = atan2(c.position.x - p.x, c.position.z - p.z)
	if not anda:
		return
	if em_casa_agora() == QUANTOS:
		if _conta <= 0.0 and p.length() > 14.0:
			_proxima()
		return
	_apanha()
	for c in levando.duplicate():
		var i := _cargas.find(c)
		if Vector2(p.x - _casinha(i).x, p.z - _casinha(i).z).length() < 8.0 and p.y < 7.0:
			_entrega(i)


func em_casa_agora() -> int:
	return _cargas.filter(func(c): return c.has_meta("entregue")).size()


func _entrega(i: int) -> void:
	var c := _cargas[i]
	levando.erase(c)
	c.set_meta("voando", true)
	c.scale = Vector3.ONE
	# para na porta, do lado da rua
	_joga(c, _casinha(i) - Vector3(0, 0, signf(_casinha(i).z) * 2.3), 0.5, func():
		c.remove_meta("voando")
		c.set_meta("entregue", true)
		chegaram += 1
		Som.toca(Surpresas.BICHOS[_quem(i)], c.global_position, 4.0)
		Som.toca("risada", c.global_position, 1.0)
		Efeitos.confete(c.global_position + Vector3.UP * 3, 50, 11.0)
		_quica(_casas[i])
		if em_casa_agora() == QUANTOS:
			em_casa += 1
			_conta = FICA
			Som.toca("palmas", c.global_position, 4.0)
			Efeitos.estrelas(c.global_position + Vector3.UP * 3, 60))


## Outros três bichos se perdem, e as casas trocam de dono.
func _proxima() -> void:
	_rodada += 1
	for i in QUANTOS:
		_cargas[i].mesh = Surpresas.bicho(_quem(i))
		_casas[i].get_child(1).mesh = _cargas[i].mesh
		_volta(i)
