class_name Transito
extends Node3D
# Cidade viva: carros, motos e drones andando sozinhos pelas ruas em volta do jogador, e um avião lá no alto.
# Param para ele passar, buzinam, derrubam cones, pulam as rampas, sobem no vento e, se ele bater, voam como os outros objetos.

const QUANTOS := {"carro": 11, "moto": 4, "drone": 6}
const RAPIDEZ := {"carro": 11.0, "moto": 14.0, "drone": 15.0}
const PERTO := 85.0
const LONGE := 185.0
const FAIXA := 4.0  # do meio da rua até o meio da faixa
const ESQUINA := 52.0
const INICIO := Vector2(-505, -169)

var alvo: Veiculo
var rota := PackedVector3Array()  # durante uma corrida, estas ruas ficam livres
var npcs: Array[Npc] = []
var _vias: Array[PackedVector2Array] = []
var ruins := {}  # ruas e esquinas que atravessam algo; feito por ferramentas/limpa_ruas.gd
var _vez := 0
var _aviao: MeshInstance3D
var _tempo := 0.0


func prepara(ruas: Array, evita: Array) -> void:
	for r: String in JSON.parse_string(FileAccess.get_file_as_string("res://cidade/vias_ruins.json")):
		ruins[r] = true
	for rua in ruas:
		var q := PackedVector2Array()
		for p in rua[1]:
			q.append(Vector2(p[0], p[1]))
		for p in evita:
			for k in q:
				if k.distance_to(Vector2(p.x, p.y)) < 24.0:
					q.clear()
					break
			if q.is_empty():
				break
		if q.size() < 2:
			continue
		for ida in 2:
			var via := PackedVector2Array()
			for i in q.size():
				var d := (q[mini(i + 1, q.size() - 1)] - q[maxi(i - 1, 0)]).normalized()
				via.append(q[i] + Vector2(-d.y, d.x) * FAIXA)
			_vias.append(via)
			q.reverse()
	var i := 0
	for tipo: String in QUANTOS:
		for k in QUANTOS[tipo]:
			var n := Npc.new()
			n.tipo = tipo
			n.numero = i
			n.cara = k
			n.dono = self
			add_child(n)
			npcs.append(n)
			i += 1
	_aviao = MeshInstance3D.new()
	_aviao.mesh = _desenho_aviao()
	_aviao.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_aviao)


func _desenho_aviao() -> Mesh:
	var v := Color("e5322d")
	var b := Color("f7f7f2")
	var f := Forma.new().bola(b, Vector3.ZERO, Vector3(4, 4, 17)).bola(Color("2457c5"), Vector3(0, 1.0, -4.6), Vector3(2.8, 2.0, 4.0)).caixa(v, Vector3(0, -0.3, -0.5), Vector3(21, 0.5, 4)).caixa(v, Vector3(0, 0.4, 7), Vector3(8, 0.4, 2.2)).caixa(Color("ffc928"), Vector3(0, 2.4, 7.2), Vector3(0.5, 4.2, 2.6))
	for s in [-1.0, 1.0]:
		f.tubo(Color("ffc928"), Vector3(5.5 * s, -1.1, -1.5), 0.9, 1.1, 3.2, Vector3(PI / 2, 0, 0)).bola(b, Vector3(1.0 * s, 0.6, -7.2), Vector3(1.4, 1.5, 1.0)).bola(Color("1d2b45"), Vector3(1.0 * s, 0.6, -7.65), Vector3(0.7, 0.8, 0.4))
	# faixa de arco-íris puxada atrás
	var cores := [Color("ff3b3b"), Color("ff8a1f"), Color("ffe14a"), Color("35b44a"), Color("2f7de1"), Color("8a4fe0")]
	for i in 6:
		f.caixa(cores[i], Vector3(0, 2.2 - i * 0.9, 30), Vector3(0.2, 0.9, 34))
	return f.tubo(Color("1d2b45"), Vector3(0, 0, 11), 0.08, 0.08, 6, Vector3(PI / 2, 0, 0)).malha()


func _physics_process(delta: float) -> void:
	_tempo += delta
	if alvo == null:
		return
	var a := _tempo * 0.085
	_aviao.position = Vector3(-500 + cos(a) * 380, 265, -170 + sin(a) * 330)
	_aviao.rotation = Vector3(0, -a + PI, 0.25)
	for n in npcs:
		n.anda(delta)
	# um por passo: quem ficou longe ou caiu volta a passear perto do jogador
	_vez = (_vez + 1) % npcs.size()
	var n := npcs[_vez]
	var d := n.global_position.distance_to(alvo.global_position)
	var batido := n.mexido > 0.0 and Time.get_ticks_msec() / 1000.0 - n.mexido > 7.0
	if not n.visible or d > LONGE + 20.0 or batido and (d > 40.0 or Time.get_ticks_msec() / 1000.0 - n.mexido > 14.0) or n.tipo != "drone" and not livre(Vector2(n.position.x, n.position.z)):
		coloca(n)


## Falso em cima de uma corrida em andamento e, na abertura, na rua dos primeiros objetos: ele é que derruba.
func livre(p: Vector2) -> bool:
	if _tempo < 40.0 and p.distance_to(INICIO) < 75.0:
		return false
	for i in range(0, rota.size(), 4):
		if p.distance_to(Vector2(rota[i].x, rota[i].z)) < 24.0:
			return false
	return true


func coloca(n: Npc) -> void:
	n.visible = false
	n.collision_layer = 0
	var eu := Vector2(alvo.global_position.x, alvo.global_position.z)
	var cam := get_viewport().get_camera_3d()
	for tenta in 30:
		var via := _vias[randi() % _vias.size()]
		if ruins.has(chave(via)):
			continue
		var i := randi() % (via.size() - 1)
		var p := via[i]
		var d := p.distance_to(eu)
		if d > LONGE or d < (PERTO if _tempo > 4.0 else 30.0) or n.tipo != "drone" and not Array(via.slice(i)).all(livre):
			continue
		var alto := 10.25 if n.tipo != "drone" else 24.0 + n.cara * 7.0
		# não nasce na cara dele
		if _tempo > 4.0 and d < 130.0 and cam.is_position_in_frustum(Vector3(p.x, alto, p.y)):
			continue
		if npcs.any(func(o): return o != n and o.visible and o.tipo != "drone" and Vector2(o.position.x, o.position.z).distance_to(p) < 14.0):
			continue
		n.comeca(via.slice(i), alto)
		return


## Nome de uma rua, ou da esquina entre duas.
static func chave(via: PackedVector2Array, outra := PackedVector2Array()) -> String:
	return "%.1f %.1f %.1f %.1f" % ([via[0].x, via[0].y, via[-1].x, via[-1].y] if outra.is_empty() else [via[-1].x, via[-1].y, outra[0].x, outra[0].y])


## As ruas em que dá para entrar saindo da ponta de `via`.
func saidas(via: PackedVector2Array) -> Array[PackedVector2Array]:
	var ponta := via[-1]
	var dir := (via[-1] - via[-2]).normalized()
	var boas: Array[PackedVector2Array] = []
	for outra in _vias:
		if outra[0].distance_to(ponta) > ESQUINA or ruins.has(chave(outra)) or ruins.has(chave(via, outra)):
			continue
		# nem meia-volta nem rua que ficou para trás
		if (outra[1] - outra[0]).normalized().dot(dir) > -0.6 and (outra[0] - ponta).normalized().dot(dir) > -0.1:
			boas.append(outra)
	return boas


## A curva da esquina, do fim de uma rua ao começo da outra.
static func curva(via: PackedVector2Array, outra: PackedVector2Array) -> PackedVector2Array:
	var ponta := via[-1]
	var dir := (via[-1] - via[-2]).normalized()
	var k := ponta.distance_to(outra[0]) * 0.5
	var fim := (outra[1] - outra[0]).normalized()
	var r := PackedVector2Array()
	for i in 10:
		r.append(ponta.bezier_interpolate(ponta + dir * k, outra[0] - fim * k, outra[0], i / 9.0))
	return r


## Da ponta de uma rua para outra, fazendo a curva da esquina. Vazio se não há por onde seguir.
func segue(via: PackedVector2Array) -> PackedVector2Array:
	var boas := saidas(via).filter(func(o): return Array(o).all(livre))
	if boas.is_empty():
		return PackedVector2Array()
	var outra: PackedVector2Array = boas.pick_random()
	var r := curva(via, outra)
	r.append_array(outra)
	return r


class Npc extends Objeto:
	var tipo := "carro"
	var numero := 0
	var cara := 0
	var dono: Transito
	var _via := PackedVector2Array()
	var _i := 0
	var _v := 0.0
	var _alto := 10.25
	var _meio := 0.0  # do chão até o centro
	var _preso := 0.0
	var _freia := false
	var _y := 0.0  # altura das rodas
	var _vy := 0.0
	var _ladeira := 0.0  # m/s que a rampa o faz subir
	var _dir := Vector2.UP

	func _ready() -> void:
		freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
		som = "carro"
		pulo = 11.0
		leva = 0.45
		mass = 6.0
		visible = false
		collision_layer = 0
		var m: Mesh
		if tipo == "carro" and cara < 8:
			m = load("res://objetos/carros/%d.res" % cara)
		else:
			m = Forma.modelo(tipo, Corrida.RIVAIS[cara % Corrida.RIVAIS.size()])
		var t := m.get_aabb()
		_meio = t.size.y / 2
		desenha(m, -t.get_center()).visibility_range_end = 230.0
		if tipo == "carro" and cara < 8:
			get_child(0).rotation.y = PI if false else 0.0
		var b := BoxShape3D.new()
		b.size = t.size * 0.95
		forma(b)

	func comeca(via: PackedVector2Array, alto: float) -> void:
		_via = via
		_i = 0
		_alto = alto
		_v = Transito.RAPIDEZ[tipo]
		freeze = true
		linear_velocity = Vector3.ZERO
		angular_velocity = Vector3.ZERO
		gravity_scale = 1.0
		mexido = 0.0
		_y = alto
		_vy = 0.0
		_ladeira = 0.0
		_dir = (via[1] - via[0]).normalized()
		global_position = Vector3(via[0].x, _alto + _meio, via[0].y)
		global_rotation = Vector3(0, atan2(-_dir.x, -_dir.y), 0)
		visible = true
		collision_layer = Objeto.CAMADA

	func anda(delta: float) -> void:
		if not freeze or not visible:
			return
		if (Engine.get_physics_frames() + numero) % 8 == 0:
			_olha()
		var quer: float = 0.0 if _freia else Transito.RAPIDEZ[tipo] * (1.0 if _dir.dot(_rumo()) > 0.93 else 0.6)
		_v = move_toward(_v, quer, (26.0 if _freia else 9.0) * delta)
		var p := Vector2(global_position.x, global_position.z)
		var falta := _v * delta
		while falta > 0.0 and _i < _via.size():
			var d := p.distance_to(_via[_i])
			if d > falta:
				p = p.move_toward(_via[_i], falta)
				break
			p = _via[_i]
			falta -= d
			_i += 1
			if _i >= _via.size():
				_via = dono.segue(_via)
				_i = 0
				if _via.is_empty():
					visible = false
					collision_layer = 0
					return
		_dir = _dir.slerp(_rumo(), 1.0 - exp(-7.0 * delta)).normalized()
		var antes := _y
		if tipo == "drone":
			_y = _alto + sin(Time.get_ticks_msec() * 0.0015 + numero) * 1.5
		else:
			_chao(p, delta)
		global_position = Vector3(p.x, _y + _meio, p.y)
		var bico := atan2((_y - antes) / delta, maxf(_v, 5.0)) if tipo != "drone" else 0.0
		global_rotation = Vector3(lerp_angle(global_rotation.x, clampf(bico, -0.7, 0.7), 1.0 - exp(-9.0 * delta)), atan2(-_dir.x, -_dir.y), 0)

	## Segue o chão, sobe a rampa e sai voando no fim dela.
	func _chao(p: Vector2, delta: float) -> void:
		var chao := _alto
		if global_position.distance_to(dono.alvo.global_position) < 170.0:
			var r := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(p.x, _y + 2.5, p.y), Vector3(p.x, 8.5, p.y), 1))
			if r:
				chao = r.position.y
		if _vy == 0.0 and chao >= _y - 0.06:
			# guarda o impulso no trechinho plano do alto da rampa
			_ladeira = maxf(_ladeira * 0.93, lerpf(_ladeira, clampf((chao - _y) / delta, 0.0, 9.0), 0.3))
			_y = chao
			return
		if _vy == 0.0:
			_vy = _ladeira * 1.9 if _ladeira > 1.5 else -0.01
			_ladeira = 0.0
		_vy -= 22.0 * delta
		_y += _vy * delta
		if _y <= chao:
			_y = chao
			_vy = 4.0 if _vy < -9.0 else 0.0

	func _rumo() -> Vector2:
		if _i >= _via.size():
			return _dir
		var d := _via[_i] - Vector2(global_position.x, global_position.z)
		return d.normalized() if d.length() > 0.2 else _dir

	## Espera o jogador e os outros saírem da frente; cone e caixa ele derruba.
	func _olha() -> void:
		var eu := global_position
		var tem := func(o: Vector3, alcance: float) -> bool:
			var d := Vector2(o.x - eu.x, o.z - eu.z)
			var frente := d.dot(_dir)
			return absf(o.y - eu.y) < 4.0 and frente > 0.0 and frente < alcance and absf(d.cross(_dir)) < 2.6
		var jogador: bool = tem.call(dono.alvo.global_position, 13.0)
		_freia = jogador or dono.npcs.any(func(n): return n != self and n.visible and n.freeze and tem.call(n.global_position, 10.0))
		if _freia:
			_preso += 8.0 / 60.0
			if jogador and _preso > 2.5:
				_preso = -3.0
				Som.toca("buzina", eu, -8.0, 0.75 + (numero % 5) * 0.12)
			elif _preso > 6.0:
				# dois carros esperando um pelo outro: um segue
				_freia = false
		else:
			_preso = maxf(_preso - 0.13, 0.0)
		if tipo != "drone" and eu.distance_to(dono.alvo.global_position) < 170.0:
			for o: Objeto in dono.alvo._procura(eu + Vector3(_dir.x, 0, _dir.y) * 2.5, 1.5, Objeto.CAMADA, 8):
				if o is Fabrica.Vento:
					if _vy == 0.0:
						_vy = 17.0
						Som.toca("mola", eu, -4.0)
			Objeto.atropela(dono.alvo, eu + Vector3(_dir.x, 0, _dir.y) * 2.5, Vector3(_dir.x, 0, _dir.y) * _v)

	func bate(v: Vector3, quem: Node3D) -> void:
		super(v, quem)
		if tipo == "drone":
			Efeitos.confete(global_position, 50, 10.0)
			Som.toca("graca", global_position)
