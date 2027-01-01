class_name Passageiro
extends Node3D
# Bonecos acenando na calçada. Chegou perto, um sobe: ri na velocidade, grita no salto, fica tonto na curva e desce pulando.

const PONTOS := [Vector2(-497, -152), Vector2(-456, -182), Vector2(-588, -165), Vector2(-540, -236), Vector2(-429, -96), Vector2(-571, -25), Vector2(-664, -72), Vector2(-381, -255), Vector2(-338, 20), Vector2(-497, -345)]
const FICA := 35.0

var alvo: Veiculo
var subiram := 0
var reagiu := {}
var bonecos: Array[Node3D] = []
var _vai: Node3D
var _tempo := 0.0
var _fala := 0.0
var _curva := 0.0
var _no_ar := 0.0
var _y := 0.0


func _ready() -> void:
	for i in PONTOS.size():
		var b := Node3D.new()
		var cor: Color = Efeitos.FESTA[i % 7]
		for parte in ["corpo", "braco"]:
			var m := MeshInstance3D.new()
			m.mesh = Fabrica.malha("boneco_%s%s" % [parte, cor.to_html()], _desenho.bind(parte, cor))
			m.visibility_range_end = 150.0
			b.add_child(m)
		b.get_child(1).position = Vector3(0.42, 1.05, 0)
		add_child(b)
		b.visible = false
		bonecos.append(b)


func _desenho(parte: String, cor: Color) -> Mesh:
	var f := Forma.new()
	var pele := Color("ffcf9f")
	if parte == "braco":
		return f.tubo(cor, Vector3(0, 0.35, 0), 0.12, 0.1, 0.7).bola(pele, Vector3(0, 0.78, 0), Vector3.ONE * 0.3).malha()
	f.tubo(cor, Vector3(0, 0.75, 0), 0.48, 0.3, 1.0).bola(pele, Vector3(0, 1.6, 0), Vector3.ONE * 1.05).bola(Color("ff8a1f"), Vector3(0, 2.0, 0.02), Vector3(1.1, 0.55, 1.1)).bola(Color("ff3b3b"), Vector3(0, 1.55, -0.52), Vector3.ONE * 0.2)
	f.tubo(cor, Vector3(-0.42, 0.95, 0), 0.1, 0.12, 0.7, Vector3(0, 0, -0.4))
	for s in [-1.0, 1.0]:
		f.tubo(Color("2457c5"), Vector3(0.2 * s, 0.15, 0), 0.16, 0.16, 0.4)
		f.bola(Color.WHITE, Vector3(0.2 * s, 1.75, -0.42), Vector3(0.3, 0.34, 0.2)).bola(Color("1d2b45"), Vector3(0.2 * s, 1.75, -0.5), Vector3(0.14, 0.18, 0.1))
	for k in 5:
		var a := PI + PI * (k + 0.5) / 5.0
		f.bola(Color("c0392b"), Vector3(cos(a) * 0.24, 1.38 + sin(a) * 0.1, -0.47), Vector3.ONE * 0.11)
	return f.malha()


func _physics_process(delta: float) -> void:
	if alvo == null:
		return
	_tempo += delta
	_fala = maxf(_fala - delta, 0.0)
	# um por passo: põe na calçada quando o chão dali já chegou
	var i := Engine.get_physics_frames() % bonecos.size()
	var b := bonecos[i]
	if not b.visible and Vector2(alvo.global_position.x, alvo.global_position.z).distance_to(PONTOS[i]) < 140.0:
		var r := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(PONTOS[i].x, 16, PONTOS[i].y), Vector3(PONTOS[i].x, 2, PONTOS[i].y), 1))
		if r:
			b.global_position = r.position
			b.visible = true
	for q in bonecos:
		if not q.visible or q == _vai:
			continue
		q.get_child(1).rotation.z = -0.5 + sin(_tempo * 7.0) * 0.5
		q.position.y += 0.0
		var d := alvo.global_position - q.global_position
		q.rotation.y = atan2(-d.x, -d.z)
		if _vai == null and not alvo.explodido and d.length() < 6.0 and not q.has_meta("espera"):
			_sobe(q)
	if _vai and not _vai.has_meta("pulando"):
		_passeia(delta)


func _sobe(q: Node3D) -> void:
	_vai = q
	subiram += 1
	_fala = 0.6
	_curva = 0.0
	q.set_meta("tempo", FICA)
	q.set_meta("pulando", true)
	Som.toca("mola", q.global_position, 2.0)
	var de := q.global_position
	var t := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	t.tween_method(func(k: float): q.global_position = de.lerp(_banco(), k) + Vector3.UP * sin(PI * k) * 2.5, 0.0, 1.0, 0.45)
	t.tween_callback(func():
		q.remove_meta("pulando")
		Som.toca("risada", q.global_position))


func _banco() -> Vector3:
	return alvo.global_transform * (Vector3(0, 0.9 if alvo is not Drone else 0.3, -0.1) * alvo.tamanho)


func _passeia(delta: float) -> void:
	var q := _vai
	q.global_position = _banco()
	q.global_rotation = Vector3(0, alvo.global_rotation.y, 0)
	var v := alvo.velocity
	var plano := Vector2(v.x, v.z).length()
	# balança com a curva e joga os braços para cima na velocidade
	q.rotation.z = -alvo.virada * 0.35
	q.get_child(1).rotation.z = -0.2 + sin(_tempo * 12.0) * 0.3 if plano > 18.0 else 1.9
	_curva = move_toward(_curva, 3.0 if absf(alvo.virada) > 0.6 and plano > 5.0 else 0.0, delta)
	_no_ar = _no_ar + delta if alvo is not Drone and not alvo.is_on_floor() else 0.0
	if _fala <= 0.0:
		if _curva > 1.0:
			reagiu.tonto = true
			_curva = 0.0
			_fala = 2.5
			Som.toca("graca", q.global_position, 1.0, 0.7)
			_estrelinhas(q)
		elif _no_ar > 0.35 or v.y < -20.0:
			reagiu.salto = true
			_fala = 2.5
			Som.toca("graca", q.global_position, 2.0, 1.5)
		elif plano > 20.0:
			reagiu.ri = true
			_fala = 2.0
			Som.toca("risada", q.global_position, -2.0, 1.15)
	q.set_meta("tempo", q.get_meta("tempo") - delta)
	if q.get_meta("tempo") <= 0.0 and plano < 30.0 or alvo.explodido:
		_desce(q)


func _estrelinhas(q: Node3D) -> void:
	var m := MeshInstance3D.new()
	m.mesh = Fabrica.malha("tonto", func():
		var f := Forma.new()
		for i in 5:
			f.bola(Color("ffe14a"), Vector3(cos(i * TAU / 5), 0, sin(i * TAU / 5)) * 0.9, Vector3.ONE * 0.3)
		return f.malha())
	q.add_child(m)
	m.position.y = 2.4
	var t := m.create_tween()
	t.tween_property(m, "rotation:y", 12.0, 1.8)
	t.tween_callback(m.queue_free)


## Pula fora, abre o guarda-chuva e vai esperar de novo no lugar dele.
func _desce(q: Node3D) -> void:
	_vai = null
	q.set_meta("espera", true)
	q.rotation.z = 0.0
	Som.toca("pop", q.global_position)
	var guarda := MeshInstance3D.new()
	guarda.mesh = Fabrica.malha("guarda", func():
		var f := Forma.new().tubo(Color("1d2b45"), Vector3(0, 0.6, 0), 0.05, 0.05, 1.8)
		for i in 8:
			f.bola(Efeitos.FESTA[i % 7], Vector3(cos(i * TAU / 8) * 0.8, 1.45, sin(i * TAU / 8) * 0.8), Vector3(1.3, 0.5, 1.3))
		return f.malha())
	guarda.position = Vector3(0.45, 1.8, 0)
	q.add_child(guarda)
	var t := create_tween()
	t.tween_property(q, "global_position", q.global_position + Vector3(randf_range(-3, 3), 14, randf_range(-3, 3)), 1.6).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)
	t.tween_property(q, "scale", Vector3.ONE * 0.01, 0.4)
	t.tween_interval(8.0)
	t.tween_callback(func():
		guarda.queue_free()
		q.scale = Vector3.ONE
		q.visible = false
		q.remove_meta("espera"))
