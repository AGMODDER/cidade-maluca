class_name CameraSegue
extends Camera3D
# Fica atrás e acima do veículo, sozinha: a criança nunca precisa virar a câmera. Afasta e olha mais para baixo no alto.
# No foguete e na queda a lente abre e passam riscos de vento: é a sensação de velocidade, sem tremor nem borrão.

const RUA := 10.2
const RAIO := 0.45  # espaço livre em volta da câmera, para não atravessar parede
const LENTE := 65.0
const LENTE_RAPIDA := 84.0
const RISCOS := 34

var alvo: Veiculo
var pressa := 0.0  # 0 = calmo, 1 = foguete ou queda a toda
var _giro := 0.0
var _puxada := 1.0  # 1 = distância toda; menos que isso, uma parede está no meio
var _y := 0.0
var _tam := 1.0
var _mergulho := 0.0
var _forma := SphereShape3D.new()
var _riscos := MultiMeshInstance3D.new()
var _pontos: Array[Vector3] = []
var _sopro := AudioStreamPlayer.new()
var _motor := AudioStreamPlayer.new()
var _motores := {}


func _ready() -> void:
	_forma.radius = RAIO
	var m := MultiMesh.new()
	m.transform_format = MultiMesh.TRANSFORM_3D
	var q := BoxMesh.new()
	q.size = Vector3(0.022, 0.022, 1.0)
	var tinta := StandardMaterial3D.new()
	tinta.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	tinta.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	tinta.albedo_color = Color(1, 1, 1, 0.5)
	q.material = tinta
	m.mesh = q
	m.instance_count = RISCOS
	_riscos.name = "Riscos"
	_riscos.multimesh = m
	_riscos.top_level = true
	_riscos.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_riscos.custom_aabb = AABB(Vector3.ONE * -3000, Vector3.ONE * 6000)
	add_child(_riscos)
	for i in RISCOS:
		_pontos.append(Vector3.ZERO)
	_sopro.stream = Som.sem_fim("foguete1")
	for tipo in ["drone", "carro", "moto"]:
		_motores[tipo] = Som.sem_fim("motor_" + tipo)
	_motor.volume_db = -80.0
	add_child(_motor)
	_sopro.volume_db = -80.0
	add_child(_sopro)


## Vai direto para o lugar, sem deslizar.
func encaixa() -> void:
	_giro = alvo.global_rotation.y
	_puxada = 1.0
	_y = alvo.global_position.y
	_segue(1.0)


func _physics_process(delta: float) -> void:
	if alvo:
		_segue(delta)
		_corre(delta)


func _segue(delta: float) -> void:
	_giro = lerp_angle(_giro, alvo.global_rotation.y, 1.0 - exp(-6.0 * delta))
	# a altura amacia, para meio-fio e quique não chacoalharem a tela
	_y = lerpf(_y, alvo.global_position.y, 1.0 - exp(-14.0 * delta))
	_y = clampf(_y, alvo.global_position.y - 1.0, alvo.global_position.y + 5.0)
	_tam = lerpf(_tam, alvo.tamanho * alvo.afasta, 1.0 - exp(-4.0 * delta))
	_mergulho = lerpf(_mergulho, clampf(-alvo.velocity.y / 50.0, 0.0, 1.0) if alvo is not Drone else 0.0, 1.0 - exp(-4.0 * delta))
	var alto := clampf((alvo.global_position.y - RUA) / 300.0, 0.0, 1.0)
	var centro := Vector3(alvo.global_position.x, _y + 0.6, alvo.global_position.z)
	var vezes := lerpf(1.0, _tam, 0.6)
	var desvio := Basis(Vector3.UP, _giro) * Vector3(0, lerpf(1.9, 7.0, alto) + _mergulho * 3.5, lerpf(6.2, 14.0, alto)) * vezes
	# encosta na hora quando há parede, volta devagar quando ela sai
	var livre := _livre(centro, desvio)
	_puxada = minf(livre, move_toward(_puxada, 1.0, delta * 0.9))
	global_position = centro + desvio * _puxada
	var frente := Basis(Vector3.UP, _giro) * Vector3.FORWARD
	look_at(centro + frente * 12.0 + Vector3.DOWN * (lerpf(0.4, 5.0, alto) + _mergulho * 9.0))


func _corre(delta: float) -> void:
	var quer := 1.0 if alvo.turbo > 0.0 or alvo.voando_longe else clampf((-alvo.velocity.y - 18.0) / 30.0, 0.0, 1.0)
	if alvo.explodido and not alvo.voando_longe:
		quer = 0.0
	pressa = lerpf(pressa, quer, 1.0 - exp(-5.0 * delta))
	fov = lerpf(LENTE, LENTE_RAPIDA, pressa)
	_sopro.volume_db = linear_to_db(maxf(pressa * 0.35, 0.0001))
	if pressa > 0.02 and not _sopro.playing:
		_sopro.play()
	elif pressa <= 0.02 and _sopro.playing:
		_sopro.stop()
	# motor baixinho, que sobe de tom com a velocidade
	var tipo := "drone" if alvo is Drone else "moto" if alvo is Moto else "carro"
	if _motor.stream != _motores[tipo] or not _motor.playing:
		_motor.stream = _motores[tipo]
		_motor.play()
	var giro := clampf(Vector2(alvo.velocity.x, alvo.velocity.z).length() / 40.0, 0.0, 1.1)
	# hélice lenta demais não parece drone
	var tom := 0.9 + giro * 0.45 if tipo == "drone" else 0.6 + giro * 0.9
	_motor.pitch_scale = lerpf(_motor.pitch_scale, tom, 1.0 - exp(-6.0 * delta))
	_motor.volume_db = lerpf(_motor.volume_db, -60.0 if alvo.explodido else -21.0 + giro * 7.0, 1.0 - exp(-8.0 * delta))
	_riscos.visible = pressa > 0.08 and alvo.velocity.length() > 8.0
	if not _riscos.visible:
		return
	var v := alvo.velocity
	var rumo := v.normalized()
	var base := Basis.looking_at(rumo, Vector3.UP if absf(rumo.y) < 0.95 else Vector3.RIGHT)
	var meio := alvo.global_position
	for i in RISCOS:
		var p := _pontos[i] - v * delta * 0.6
		var d := p - meio
		if d.dot(rumo) < -14.0 or d.length() > 45.0:
			var a := randf() * TAU
			p = meio + base * Vector3(cos(a), sin(a), 0) * randf_range(2.6, 8.0) + rumo * randf_range(5.0, 32.0)
		_pontos[i] = p
		_riscos.multimesh.set_instance_transform(i, Transform3D(base * Basis.from_scale(Vector3(1, 1, pressa * v.length() * 0.07)), p))


func _livre(de: Vector3, desvio: Vector3) -> float:
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = _forma
	q.transform.origin = de
	q.motion = desvio
	q.collision_mask = 1
	return get_world_3d().direct_space_state.cast_motion(q)[0]
