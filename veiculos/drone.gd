class_name Drone
extends Veiculo
# Voa com um polegar: frente anda, lados viram (e a câmera vai junto), soltou parou no ar.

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
	virada = move_toward(virada, d.x * absf(d.x), delta * 5.0)
	rotation.y -= virada * GIRO * delta
	_volta_da_borda(delta)

	var frente := -global_basis.z
	var alvo := frente * (d.y * (VELOCIDADE if d.y > 0 else RE))
	if turbo > 0.0:
		# o turbo leva para a frente mesmo sem o analógico: um dedo só basta
		alvo = frente * VELOCIDADE_TURBO
	var plano := Vector3(velocity.x, 0, velocity.z)
	var fora := _fora()
	var para_fora := alvo.dot(fora.normalized()) if fora != Vector3.ZERO else 0.0
	if para_fora > 0.0:
		alvo -= fora.normalized() * para_fora * minf(fora.length() / FOLGA * 2.0, 1.0)
	plano = plano.move_toward(alvo, (ACELERA if alvo.length() > plano.length() else FREIA) * delta)

	var sobe := 0.0
	if controles.subindo:
		sobe = SUBIDA * clampf((TETO - global_position.y) / 15.0, 0.0, 1.0)
	elif controles.descendo:
		sobe = -DESCIDA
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
	var vermelho := _cor(cores[0])
	var azul := _cor(cores[1])
	var amarelo := _cor(cores[2])
	var escuro := _cor(Color("1d2b45"))
	var branco := _cor(Color("f7f7f2"))
	var casco := SphereMesh.new()
	casco.radius = 0.5
	casco.height = 1.0
	_peca(casco, vermelho, Vector3(0, 0.05, 0), Vector3(0.9, 0.55, 1.25))
	_peca(casco, azul, Vector3(0, 0.2, 0.05), Vector3(0.55, 0.4, 0.75))
	_peca(casco, escuro, Vector3(0, -0.12, 0), Vector3(0.7, 0.35, 1.0))
	for lado in [-1.0, 1.0]:
		# olhos na frente e lanternas atrás
		_peca(casco, branco, Vector3(0.2 * lado, 0.1, -0.52), Vector3(0.26, 0.26, 0.16))
		_peca(casco, escuro, Vector3(0.2 * lado, 0.1, -0.59), Vector3(0.12, 0.14, 0.08))
		_peca(casco, amarelo, Vector3(0.22 * lado, 0.08, 0.55), Vector3(0.18, 0.13, 0.12))
		var pe := CapsuleMesh.new()
		pe.radius = 0.045
		pe.height = 0.9
		_peca(pe, escuro, Vector3(0.32 * lado, -0.42, 0), Vector3.ONE, Vector3(PI / 2, 0, 0))
		for frente in [-1.0, 1.0]:
			var ponta := Vector3(0.78 * lado, 0.1, 0.68 * frente)
			var braco := CapsuleMesh.new()
			braco.radius = 0.075
			braco.height = 1.0
			var m := _peca(braco, azul, ponta * 0.55, Vector3.ONE)
			m.basis = Basis(Quaternion(Vector3.UP, ponta.normalized()))
			var motor := CylinderMesh.new()
			motor.top_radius = 0.11
			motor.bottom_radius = 0.13
			motor.height = 0.22
			_peca(motor, escuro, ponta + Vector3(0, 0.05, 0), Vector3.ONE)
			var eixo := Node3D.new()
			eixo.position = ponta + Vector3(0, 0.19, 0)
			$Corpo.add_child(eixo)
			_helices.append(eixo)
			var pa := BoxMesh.new()
			pa.size = Vector3(0.95, 0.025, 0.12)
			_peca(pa, amarelo, Vector3.ZERO, Vector3.ONE, Vector3.ZERO, eixo)
			_peca(casco, vermelho, Vector3(0, 0.02, 0), Vector3(0.14, 0.12, 0.14), Vector3.ZERO, eixo)
	_emblema(Vector3(0, 0.44, 0.3), 0.62)
	_monta_fogo(Vector3(0, 0, 0.6))


func _cor(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.35
	return m


func _peca(malha: Mesh, cor: Material, onde: Vector3, tam: Vector3, giro := Vector3.ZERO, pai: Node3D = null) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = malha
	m.material_override = cor
	m.position = onde
	m.rotation = giro
	m.scale = tam
	(pai if pai else $Corpo).add_child(m)
	return m
