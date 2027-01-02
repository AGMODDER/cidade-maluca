class_name Drone
extends Veiculo
# Voa com um polegar: frente anda, para o lado vai para aquele lado (e a câmera vai junto), soltou parou no ar.

const VELOCIDADE := 110.0 * KMH
const VELOCIDADE_TURBO := 160.0 * KMH
const RE := 60.0 * KMH
const SUBIDA := 18.0
const DESCIDA := 15.0
const GIRO := 1.7  # radianos por segundo com o analógico todo de lado
const ACELERA := 32.0
const FREIA := 45.0
const ALTURA_MIN := 2.0
const TETO := 310.0
const FOLGA := 80.0  # até aqui para fora ele freia de vez e volta

var _tempo := 0.0
var _helices: Array[Node3D] = []


func _ready() -> void:
	motion_mode = MOTION_MODE_FLOATING
	_monta()


func _physics_process(delta: float) -> void:
	if not pode_andar(delta):
		return
	var d := controles.direcao
	# ao quadrado: empurrar para a frente meio torto quase não vira
	virada = move_toward(virada, _quer_virar(), delta * 5.0)
	rotation.y -= virada * (GIRO_LADO if _indo_lado else GIRO) * delta
	_volta_da_borda(delta)

	var frente := -global_basis.z
	var alvo := frente * (d.y * (VELOCIDADE if d.y > 0 else RE))
	if _indo_lado:
		alvo = frente * VELOCIDADE * d.length() * _calma()
	if turbo > 0.0:
		# o turbo leva para a frente mesmo sem o analógico: um dedo só basta
		alvo = frente * VELOCIDADE_TURBO
	var plano := Vector3(velocity.x, 0, velocity.z)
	var fora := _fora()
	var para_fora := alvo.dot(fora.normalized()) if fora != Vector3.ZERO else 0.0
	if para_fora > 0.0:
		alvo -= fora.normalized() * para_fora * minf(fora.length() / FOLGA * 2.0, 1.0)
	plano = plano.move_toward(alvo, (FREIA * 2.0 if _indo_lado else ACELERA if alvo.length() > plano.length() else FREIA) * delta)

	var sobe := 0.0
	if controles.subindo:
		sobe = SUBIDA * clampf((TETO + (170.0 if leve < 1.0 else 0.0) - global_position.y) / 15.0, 0.0, 1.0)
	elif controles.descendo:
		sobe = -DESCIDA
	else:
		sobe = sobe_sozinho
	sobe_sozinho = 0.0
	var folga := global_position.y - _chao() - ALTURA_MIN
	# perto do chão a descida amansa, e abaixo do mínimo ele sobe sozinho
	sobe = maxf(sobe, -folga * 5.0)
	velocity = Vector3(plano.x, move_toward(velocity.y, sobe, 70.0 * delta), plano.z)

	var antes := velocity
	move_and_slide()
	if get_slide_collision_count() > 0:
		bateu(antes, get_slide_collision(0).get_normal())


func _chao() -> float:
	var de := global_position
	var raio := PhysicsRayQueryParameters3D.create(de, de + Vector3.DOWN * 40.0, 1)
	var bate := get_world_3d().direct_space_state.intersect_ray(raio)
	return bate.position.y if bate else MAR


func _process(delta: float) -> void:
	_tempo += delta
	var v := global_basis.inverse() * velocity
	var corpo: Node3D = $Corpo
	var suave := 1.0 - exp(-8.0 * delta)
	corpo.rotation.x = lerp_angle(corpo.rotation.x, clampf(v.z * 0.011, -0.45, 0.3), suave)
	corpo.rotation.z = lerp_angle(corpo.rotation.z, -virada * 0.45, suave)
	corpo.rotation.y = rodopio
	corpo.position.y = sin(_tempo * 2.2) * 0.06
	for i in _helices.size():
		_helices[i].rotate_y((24.0 if i % 2 else -24.0) * delta)
	_mexe_fogo(suave)


# ---- Desenho: drone de brinquedo feito com formas simples ----

func _monta() -> void:
	_helices.clear()
	var casco := MeshInstance3D.new()
	casco.mesh = Forma.new().molde("drone", cores).malha()
	$Corpo.add_child(casco)
	var helice := Forma.new().molde("drone_helice", cores).malha()
	for lado in [-1.0, 1.0]:
		for frente in [-1.0, 1.0]:
			var eixo := Node3D.new()
			eixo.position = Vector3(0.78 * lado, 0.29, 0.68 * frente)
			$Corpo.add_child(eixo)
			_helices.append(eixo)
			var pas := MeshInstance3D.new()
			pas.mesh = helice
			eixo.add_child(pas)
	_emblema(Vector3(0, 0.44, 0.3), 0.62)
	_monta_fogo(Vector3(0, 0, 0.6))
