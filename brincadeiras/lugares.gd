class_name Lugares
extends Node3D
# Cidade do Bum: espalha os objetos pelas ruas, cria só os que estão perto e arruma tudo quando ninguém está olhando.

const PERTO := 105.0
const LONGE := 150.0
const ESPACO := 45.0  # metros de rua entre um lugar e outro
const ARRUMA := 12.0  # segundos depois da última mexida

var alvo: Node3D
var lugares := []  # {tipo, pos: Vector2, giro, semente, nos: Array}
var _tempo := 0.0


## `evita`: lugares que ficam sem objetos em volta: (x, z, distância).
func prepara(ruas: Array, inicio: Vector2, frente: Vector2, evita: Array) -> void:
	var lado := Vector2(-frente.y, frente.x)
	# logo na frente do começo, um de cada
	for c in [["caixas", 24, -1], ["cones", 16, 4.5], ["latas", 34, 5], ["vento", 46, 0], ["baloes", 20, -6.5], ["carro", 58, 5.5], ["piscina", 66, -4], ["hidrante", 30, -7.5], ["antena", 42, -7], ["fonte", 80, 3], ["rampa", 98, 0]]:
		_poe(c[0], inicio + frente * c[1] + lado * c[2], frente.angle())
	var sorte := RandomNumberGenerator.new()
	sorte.seed = 2027
	for rua in ruas:
		var q: Array = rua[1]
		var falta := ESPACO * 0.5
		for i in range(1, q.size()):
			var a := Vector2(q[i - 1][0], q[i - 1][1])
			var b := Vector2(q[i][0], q[i][1])
			var dir := (b - a).normalized()
			while falta < a.distance_to(b):
				var p := a + dir * falta
				falta += ESPACO
				if p.distance_to(inicio) < 110.0 or evita.any(func(e): return p.distance_to(Vector2(e.x, e.y)) < e.z):
					continue
				if sorte.randf() < 0.55:
					var tipo: String = Fabrica.RUA[sorte.randi() % Fabrica.RUA.size()]
					var fora := sorte.randf_range(-4, 4)
					if tipo == "rampa":
						fora = signf(fora) * Transito.FAIXA  # bem na faixa: os carros do trânsito também pulam
					_poe(tipo, p + dir.orthogonal() * fora, dir.angle())
				else:
					var s := 1.0 if sorte.randf() < 0.5 else -1.0
					_poe(Fabrica.CALCADA[sorte.randi() % Fabrica.CALCADA.size()], p + dir.orthogonal() * s * (rua[0] / 2.0 + 2.5), dir.angle())
			falta -= a.distance_to(b)


func _poe(tipo: String, pos: Vector2, angulo: float) -> void:
	lugares.append({tipo = tipo, pos = pos, giro = PI / 2 - angulo, semente = lugares.size(), nos = []})


func _physics_process(delta: float) -> void:
	_tempo += delta
	if _tempo < 0.15 or alvo == null:
		return
	_tempo = 0.0
	var eu := Vector2(alvo.global_position.x, alvo.global_position.z)
	var fez := false
	for l in lugares:
		var d: float = eu.distance_to(l.pos)
		if l.nos.is_empty():
			# um por vez, para não engasgar
			if d < PERTO and not fez and alvo.global_position.y < 130.0:
				fez = _monta(l)
		elif d > LONGE or (d > 22.0 and _bagunca_velha(l) and not _a_vista(l)):
			for n in l.nos:
				n.queue_free()
			l.nos = []


func _monta(l: Dictionary) -> bool:
	var chao := PhysicsRayQueryParameters3D.create(Vector3(l.pos.x, 16, l.pos.y), Vector3(l.pos.x, 2, l.pos.y), 1)
	var bate := get_world_3d().direct_space_state.intersect_ray(chao)
	if not bate:
		return false  # o chão ainda não chegou
	if bate.position.y > 12.5:
		l.pos = Vector2.INF  # caiu em cima de alguma coisa: este lugar não serve
		return true
	var raio: float = Fabrica.RAIO.get(l.tipo, 1.3)
	var bola := SphereShape3D.new()
	bola.radius = raio
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = bola
	q.transform.origin = bate.position + Vector3.UP * (raio + 0.5)
	q.collision_mask = 1
	if not get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty():
		l.pos = Vector2.INF
		return true
	var sorte := RandomNumberGenerator.new()
	sorte.seed = l.semente
	var base := Transform3D(Basis(Vector3.UP, l.giro), bate.position)
	l.nos = Fabrica.cria(l.tipo, sorte)
	for o: Objeto in l.nos:
		o.transform = base * o.transform
		add_child(o)
	return true


func _bagunca_velha(l: Dictionary) -> bool:
	var ultima := 0.0
	for o in l.nos:
		ultima = maxf(ultima, o.mexido)
	return ultima > 0.0 and Time.get_ticks_msec() / 1000.0 - ultima > ARRUMA


func _a_vista(l: Dictionary) -> bool:
	var cam := get_viewport().get_camera_3d()
	if cam.is_position_in_frustum(Vector3(l.pos.x, 11, l.pos.y)):
		return true
	return l.nos.any(func(o): return cam.is_position_in_frustum(o.global_position))
