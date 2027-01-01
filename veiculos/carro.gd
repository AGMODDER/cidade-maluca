class_name Carro
extends Veiculo
# Carro de brinquedo: cola no chão, nunca capota e cai como foguete quando troca lá no alto.

const RE := 35.0 * KMH
const ACELERA_TURBO := 34.0
const SOLTO := 14.0  # freada quando ele larga tudo
const FREIO := 42.0
const ADERENCIA := 48.0
const GRAVIDADE := 34.0
const QUEDA := 62.0  # m/s, mais rápido que o foguete do drone: é para dar frio na barriga
const ALTO := 0.8  # do centro até o chão

var velocidade := 80.0 * KMH
var velocidade_turbo := 120.0 * KMH
var giro := 1.75
var acelera := 17.0
var _inclina := 0.14  # na curva: o carro tomba para fora
var _raio_roda := 0.42
var _dirigem := 2  # quantas rodas viram com o volante
var _subindo := 0  # passos seguidos subindo rampa
var _rodas: Array[Node3D] = []
var _parado_em := Vector3.ZERO
var _tentando := 0.0
var _tomba := Vector2.ZERO


func _ready() -> void:
	floor_max_angle = deg_to_rad(50)
	floor_snap_length = 0.4
	alcance = 2.1
	marcas = [-0.9, 0.9]
	_base = ALTO
	_monta()


func _physics_process(delta: float) -> void:
	if not pode_andar(delta):
		return
	if controles.pediu_buzina():
		Som.toca("buzina", global_position, 2.0)
	if global_position.y < MAR - 1.0:
		Som.toca("agua", global_position, 2.0)
		Efeitos.agua(Vector3(global_position.x, MAR, global_position.z), 90, 14.0)
		volta(0.3)
		return
	var d := controles.direcao
	var no_chao := is_on_floor()
	var frente := -global_basis.z
	var plano := Vector3(velocity.x, 0, velocity.z)
	var v := plano.dot(frente)
	var re := d.y < -0.5

	virada = move_toward(virada, d.x * absf(d.x), delta * 6.0)
	var volante := clampf(v / 7.0, -1.0, 1.0) if no_chao else 0.7
	rotation.y -= virada * giro * volante * delta
	_volta_da_borda(delta)
	frente = -global_basis.z

	# empurrar só para o lado também anda: a força é o tamanho do arrasto
	var alvo := -RE if re else velocidade * d.length()
	var puxa := acelera
	if turbo > 0.0:
		alvo = velocidade_turbo
		puxa = ACELERA_TURBO
	elif re and v > 0.0:
		puxa = FREIO
	elif absf(v) > absf(alvo):
		puxa = SOLTO
	var ladeira := 0.0
	if no_chao:
		var chao := get_floor_normal()
		ladeira = -plano.dot(chao) / chao.y  # m/s que ele sobe por causa da inclinação
		if ladeira < -6.0 and alvo > 0.0:
			alvo *= 1.35
			puxa *= 1.5
	if not no_chao and turbo <= 0.0:
		puxa = 5.0 if d != Vector2.ZERO else 0.0  # no ar segue o embalo
	var de_lado := plano - frente * plano.dot(frente)
	de_lado = de_lado.move_toward(Vector3.ZERO, (ADERENCIA if no_chao else 12.0) * delta)
	plano = frente * move_toward(plano.dot(frente), alvo, puxa * delta) + de_lado
	# subindo rampa por alguns passos (um meio-fio não conta), leva o impulso para o ar em vez de grudar na descida
	_subindo = _subindo + 1 if ladeira > 2.5 else 0
	floor_snap_length = 0.0 if _subindo > 3 else 0.4
	if _subindo > 3:
		velocity.y = ladeira + GRAVIDADE * delta
	velocity = Vector3(plano.x, maxf(velocity.y - GRAVIDADE * delta, -QUEDA), plano.z)

	var antes := velocity
	move_and_slide()
	var pior := Vector3.ZERO
	for i in get_slide_collision_count():
		var n := get_slide_collision(i).get_normal()
		if n.y < 0.6 and (pior == Vector3.ZERO or antes.dot(n) < antes.dot(pior)):
			pior = n
	if pior != Vector3.ZERO:
		bateu(antes, pior)
	if not explodido and is_on_floor() and not no_chao and antes.y < -9.0:
		_pousou(antes.y)
	_desencalha(delta, d)


func _pousou(queda: float) -> void:
	velocity.y = minf(-queda * 0.3, 11.0)
	Som.toca("mola", global_position, 2.0)
	var pe := global_position + Vector3.DOWN * ALTO
	Efeitos.fumaca(pe, Color("e8e0d2"), clampf(-queda * 0.12, 2.0, 6.0))
	if queda < -25.0:
		Efeitos.estrelas(pe, 30)
		for o: Objeto in _procura(pe, 9.0, Objeto.CAMADA, 24):
			o.bum(pe, 12.0)


## Acelerou por um tempo e não saiu do lugar: o jogo tira ele dali.
func _desencalha(delta: float, d: Vector2) -> void:
	if d == Vector2.ZERO or global_position.distance_to(_parado_em) > 2.5:
		_parado_em = global_position
		_tentando = 0.0
		return
	_tentando += delta
	if _tentando > 1.6 and not explodido:
		_tentando = 0.0
		volta()


func _bom_para_voltar() -> bool:
	return is_on_floor() and global_position.y > MAR + 1.5


func _cabe(p: Vector3) -> bool:
	# acima do chão, senão o próprio chão contaria como parede
	return _procura(p + Vector3.UP * 1.2, 1.7, 1, 1).is_empty() and _desconto(p) == 0.0


func _lugar_livre(bateu_em: Vector3) -> Vector3:
	for k in range(_rastro.size() - 1, -1, -1):
		if _rastro[k].distance_to(bateu_em) > 7.0 and _cabe(_rastro[k]):
			return _rastro[k]
	var perto := Vector2(bateu_em.x, bateu_em.z)
	for i in 12:
		var p := bateu_em + Vector3(cos(i * TAU / 12) * 8.0, 0, sin(i * TAU / 12) * 8.0)
		if bateu_em.y > MAR and _cabe(p) and _ve(bateu_em, p):
			return p
	# caiu no mar ou num buraco: rua mais próxima
	var melhor := ruas[0]
	for r in ruas:
		if r.distance_squared_to(perto) < melhor.distance_squared_to(perto):
			melhor = r
	return Vector3(melhor.x, 11.4, melhor.y)


func _voltou() -> void:
	await _espera_chao()
	super()
	_parado_em = global_position
	_tentando = 0.0


## Longe dali o chão ainda pode estar chegando.
func _espera_chao() -> void:
	while _desconto(global_position) > 0.0:
		await get_tree().physics_frame


func _solta_no_lugar() -> void:
	await _espera_chao()
	super()
	_parado_em = global_position
	_tentando = 0.0


## Sem chão logo abaixo, a direção não serve.
func _desconto(p: Vector3) -> float:
	return 60.0 if _ve(p + Vector3.UP * 2.0, p + Vector3.DOWN * 6.0) else 0.0


func _process(delta: float) -> void:
	var corpo: Node3D = $Corpo
	var suave := 1.0 - exp(-9.0 * delta)
	var v := velocity.dot(-global_basis.z)
	var alvo := Vector2(0, virada * clampf(v / 15.0, -1.0, 1.0) * _inclina)
	if is_on_floor():
		var n := global_basis.inverse() * get_floor_normal()
		alvo += Vector2(atan2(n.z, n.y), -atan2(n.x, n.y))
		alvo.x += 0.07 if turbo > 0.0 else 0.0
	else:
		alvo.x = clampf(velocity.y * 0.022, -1.0, 0.35)  # bico para baixo na queda
	_tomba = _tomba.lerp(alvo, suave)
	corpo.rotation = Vector3(_tomba.x, rodopio, _tomba.y)
	corpo.position.y = _base * (corpo.scale.y - 1.0)
	for i in _rodas.size():
		_rodas[i].get_child(0).rotate_x(-v * delta / _raio_roda)
		if i < _dirigem:
			_rodas[i].rotation.y = lerp_angle(_rodas[i].rotation.y, -virada * 0.5, suave)
	_mexe_fogo(suave)


func _monta() -> void:
	_rodas.clear()
	var v := cores[0]
	var a := cores[1]
	var am := cores[2]
	var e := Color("1d2b45")
	var b := Color("f7f7f2")
	var f := Forma.new()
	f.bola(v, Vector3(0, -0.05, 0), Vector3(2.0, 0.95, 4.1)).caixa(v, Vector3(0, -0.2, 0), Vector3(1.75, 0.45, 3.3))
	f.bola(a, Vector3(0, 0.38, 0.25), Vector3(1.45, 1.05, 2.0)).bola(v, Vector3(0, 0.72, 0.3), Vector3(1.2, 0.5, 1.5))
	f.caixa(am, Vector3(0, -0.35, -1.85), Vector3(1.7, 0.2, 0.35)).caixa(am, Vector3(0, -0.35, 1.85), Vector3(1.7, 0.2, 0.35))
	f.caixa(am, Vector3(0, 0.62, 1.75), Vector3(1.9, 0.1, 0.5))
	f.tubo(e, Vector3(0, 0.05, 2.0), 0.24, 0.3, 0.35, Vector3(PI / 2, 0, 0))
	for s in [-1.0, 1.0]:
		f.caixa(e, Vector3(0.7 * s, 0.4, 1.75), Vector3(0.1, 0.45, 0.3))
		f.bola(b, Vector3(0.48 * s, 0.22, -1.62), Vector3(0.55, 0.55, 0.4)).bola(e, Vector3(0.48 * s, 0.22, -1.8), Vector3(0.27, 0.3, 0.15))
		f.bola(am, Vector3(0.62 * s, 0.12, 1.85), Vector3(0.34, 0.24, 0.2))
	var casco := MeshInstance3D.new()
	casco.mesh = f.malha()
	$Corpo.add_child(casco)
	var roda := Forma.new().tubo(e, Vector3.ZERO, 0.42, 0.42, 0.36, Vector3(0, 0, PI / 2)).tubo(am, Vector3.ZERO, 0.22, 0.22, 0.39, Vector3(0, 0, PI / 2))\
		.caixa(b, Vector3.ZERO, Vector3(0.41, 0.09, 0.36)).malha()
	for z in [-1.2, 1.2]:
		for x in [-0.9, 0.9]:
			var eixo := Node3D.new()
			eixo.position = Vector3(x, -0.38, z)
			$Corpo.add_child(eixo)
			var r := MeshInstance3D.new()
			r.mesh = roda
			eixo.add_child(r)
			_rodas.append(eixo)
	_emblema(Vector3(0, 1.15, 0.95), 1.0)
	_monta_fogo(Vector3(0, 0.05, 2.15))
