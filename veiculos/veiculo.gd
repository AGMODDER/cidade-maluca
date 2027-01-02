class_name Veiculo
extends CharacterBody3D
# O que drone, carro e moto têm em comum: foguete, encostar nas coisas, explodir e voltar logo, fantasias e a troca.

const KMH := 1.0 / 3.6
const FORTE := 12.0  # m/s contra a parede; com o foguete ligado, a partir daqui explode
const VOLTA := 1.0
const PROTEGIDO := 1.0
const RASTRO := 30  # lugares guardados, um a cada 0,1 s
const TURBO_DURA := 3.0
const TURBO_RECARGA := 1.0
const MAR := 7.3
const CORES: Array[Color] = [Color("e5322d"), Color("2457c5"), Color("ffc928")]
# borda do chão da cidade em x e z
const AREA := Rect2(-1119, -1066, 2282, 1853)
const FANTASIA := 10.0  # segundos
const LADO := 0.96  # 55 graus: daqui para fora o dedo escolhe um lado da tela
const RETO := 0.35  # 20 graus: dedo torto perto da frente ainda vai reto
const TRAS := 2.4  # 137 graus: daqui em diante é ré
const GIRO_LADO := 3.0  # radianos por segundo

static var alturas := {}  # teto dos prédios em quadrados de 8 m, de cidade/dados.json
static var ruas: Array[Vector2] = []  # pontos no meio das ruas, para onde voltar quando não há caminho guardado

var controles: Controles
var cores: Array[Color] = CORES  # corpo, detalhe e enfeite; mudam com o herói
var _heroi := ""
var virada := 0.0  # o quanto está virando, de -1 a 1; a câmera e o desenho usam
var explodido := false  # também verdadeiro enquanto é carregado ou arremessado: ninguém dirige
var voando_longe := false  # arremessado por um brinquedo; a câmera mostra a velocidade
var rodopio := 0.0  # giro só do desenho, para a câmera não girar junto
var marcas := [0.0]  # de que lado saem as marcas de tinta
var protegido := 0.0
var leve := 1.0  # gravidade: na Lua é bem menor
var sobe_sozinho := 0.0  # m/s que a corrida pede ao drone; os botões de subir e descer mandam mais
var turbo := 0.0  # segundos que ainda faltam
var recarga := 0.0
var tamanho := 1.0
var afasta := 1.0  # câmera mais longe, quando algo grande fica em volta dele
var tinta := Color.WHITE
var tinta_tempo := 0.0
var alcance := 1.3  # até onde encosta nas coisas
var _base := 0.0  # do centro até o chão: gigante cresce para cima
var _indo_lado := false  # o dedo está para o lado: vira até o rumo dele e segue reto
var _ref := 0.0  # para onde olhava quando o dedo foi para o lado
var _dedo := 0.0  # ângulo do dedo naquela hora
var _rastro: Array[Vector3] = []
var _passo := 0
var _encostados := {}  # objeto -> até quando ignorar
var _bola := SphereShape3D.new()
var _fantasia := 0.0
var _espuma: Node3D
var _fogo: Node3D


func liga(sim: bool) -> void:
	visible = sim
	set_physics_process(sim)
	set_process(sim)
	$Forma.set_deferred("disabled", not sim)


## Assume o lugar de outro veículo sem perder posição, direção, velocidade nem foguete.
func assume(outro: Veiculo) -> void:
	global_position = outro.global_position
	rotation.y = outro.rotation.y
	velocity = outro.velocity
	turbo = outro.turbo
	recarga = outro.recarga
	tinta = outro.tinta
	tinta_tempo = outro.tinta_tempo
	protegido = 0.5
	_rastro = outro._rastro.duplicate()
	_indo_lado = outro._indo_lado
	_ref = outro._ref
	_dedo = outro._dedo
	_encostados.clear()
	tira_fantasia()
	liga(true)
	_aparece()


## Ângulo do dedo: 0 para a frente, positivo para a direita.
func _angulo() -> float:
	return atan2(controles.direcao.x, controles.direcao.y)


func _para_tras() -> bool:
	return controles.direcao.length() > 0.5 and absf(_angulo()) > TRAS


## Vira o veículo por fora do analógico, sem brigar com o rumo escolhido.
func gira(quanto: float) -> void:
	rotation.y += quanto
	_ref += quanto


## Quanto virar agora, de -1 a 1. Dedo quase para a frente faz curva; dedo para o lado leva para aquele lado da tela e
## segue reto: girando enquanto o dedo ficasse ali, a criança rodava sem sair do lugar.
func _quer_virar() -> float:
	var d := controles.direcao
	var a := _angulo()
	if d == Vector2.ZERO or absf(a) < LADO:
		_indo_lado = false
		return signf(a) * clampf((absf(a) - RETO) / (LADO - RETO), 0.0, 1.0) * 0.67 * d.length()
	if _para_tras():
		_indo_lado = false
		return d.x * absf(d.x)
	if not _indo_lado or absf(angle_difference(a, _dedo)) > 1.05:
		_indo_lado = true
		_ref = rotation.y
		_dedo = a
	var sobra := falta_virar()
	# já passou do rumo porque o dedo voltou um pouco: segue reto, não desvira
	return clampf(sobra * 1.6, -1.0, 1.0) if sobra * a > 0.0 else 0.0


## Radianos até o rumo do dedo, positivo para a direita.
func falta_virar() -> float:
	return angle_difference(_ref - _angulo(), rotation.y) if _indo_lado else 0.0


## Para virar em pouco espaço: devagar enquanto falta muito.
func _calma() -> float:
	return lerpf(1.0, 0.35, clampf(absf(falta_virar()) / 0.9, 0.0, 1.0))


func _aparece() -> void:
	$Corpo.visible = true
	$Corpo.scale = Vector3.ONE * tamanho * 0.2
	create_tween().tween_property($Corpo, "scale", Vector3.ONE * tamanho, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Som.toca("plop", global_position)


## Chamar no começo de cada passo. Falso enquanto está explodido.
func pode_andar(delta: float) -> bool:
	if explodido:
		_indo_lado = false
		turbo = 0.0
		controles.turbo_ligado = false
		return false
	protegido = maxf(protegido - delta, 0.0)
	tinta_tempo = maxf(tinta_tempo - delta, 0.0)
	if _fantasia > 0.0:
		_fantasia -= delta
		if _fantasia <= 0.0:
			tira_fantasia()
			Som.toca("pop", global_position, -4.0)
	_passo += 1
	if _passo % 6 == 0 and _bom_para_voltar():
		_rastro.append(global_position)
		if _rastro.size() > RASTRO:
			_rastro.pop_front()
	_encosta()
	_cuida_turbo(delta)
	_desvia(delta)
	return true


func _bom_para_voltar() -> bool:
	return true


func _cuida_turbo(delta: float) -> void:
	var tocou := controles.pediu_turbo()
	# só puxar para trás para o foguete; tocar de novo não faz nada
	if turbo > 0.0 and _para_tras():
		turbo = 0.0
		recarga = TURBO_RECARGA
		velocity *= Vector3(0.55, 1.0, 0.55)
		Som.toca("pop", global_position, -2.0)
		Efeitos.fumaca(global_position, Color.WHITE, 3.0)
	elif tocou and turbo <= 0.0 and recarga <= 0.0:
		turbo = TURBO_DURA
	elif turbo > 0.0:
		# segurando o botão ele não acaba; soltou, termina logo
		turbo = maxf(turbo - delta, 0.3) if controles.segura_turbo() else turbo - delta
		if turbo <= 0.0:
			recarga = TURBO_RECARGA
	elif recarga > 0.0:
		recarga -= delta
	controles.turbo_ligado = turbo > 0.0
	controles.turbo_carga = 0.0 if turbo > 0.0 else 1.0 - maxf(recarga, 0.0) / TURBO_RECARGA


## Parede chegando: vira sozinho para o lado mais livre. Com o foguete não ajuda, para ele poder explodir quando quiser.
func _desvia(delta: float) -> void:
	if turbo > 0.0 or controles.direcao.length() < 0.1 or _para_tras():
		return
	var frente := -global_basis.z
	var longe := maxf(velocity.dot(frente), 0.0) * 0.9 + 4.0
	var de := global_position + Vector3.UP * 0.5
	var r := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(de, de + frente * longe, 1))
	# ladeira e rampa não são parede
	if r.is_empty() or absf(r.normal.y) > 0.5:
		return
	# o lado que ele já escolheu no analógico pesa mais
	var lado := _livre_ate(de, frente.rotated(Vector3.UP, 0.7)) - _livre_ate(de, frente.rotated(Vector3.UP, -0.7)) - controles.direcao.x * 30.0
	gira((1.0 if lado >= 0.0 else -1.0) * 3.2 * (1.0 - de.distance_to(r.position) / longe) * delta)


func _livre_ate(de: Vector3, rumo: Vector3) -> float:
	var r := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(de, de + rumo * 40.0, 1))
	return de.distance_to(r.position) if r else 40.0


## Trata a batida na parede: só explode com o foguete ligado; sem ele, quica.
func bateu(antes: Vector3, normal: Vector3) -> void:
	var forca := -antes.dot(normal)
	if forca >= FORTE and turbo > 0.0 and protegido <= 0.0:
		explode()
	elif forca > 3.0:
		# raspou: só a parte contra a parede volta, o resto segue
		velocity = antes.slide(normal) + normal * minf(forca * 0.4, 6.0)
		Som.toca("mola", global_position, -4.0)
		Efeitos.estrelas(global_position - normal, 6)


func empurra(v: Vector3) -> void:
	velocity += v


func _procura(onde: Vector3, raio: float, camada: int, quantos := 24) -> Array:
	_bola.radius = raio
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = _bola
	q.transform.origin = onde
	q.collision_mask = camada
	return get_world_3d().direct_space_state.intersect_shape(q, quantos).map(func(r): return r.collider)


func _encosta() -> void:
	var agora := Time.get_ticks_msec()
	for o: Objeto in _procura(global_position, alcance * maxf(tamanho, 1.0), Objeto.CAMADA):
		if _encostados.get(o, 0) < agora:
			_encostados[o] = agora + 700
			o.bate(velocity, self)
	if _encostados.size() > 60:
		_encostados.clear()


func explode() -> void:
	var onde := global_position
	Efeitos.explode(onde)
	Efeitos.pecas(onde, cores)
	for o: Objeto in _procura(onde, 13.0, Objeto.CAMADA, 32):
		o.bum(onde, 16.0)
	volta(VOLTA * 0.35)


## Some daqui e reaparece num lugar livre por perto, virado para um caminho aberto.
func volta(espera := 0.0) -> void:
	explodido = true
	var onde := global_position
	velocity = Vector3.ZERO
	$Corpo.visible = false
	var destino := _lugar_livre(onde)
	var giro := _caminho_aberto(destino)
	var tempo := clampf(onde.distance_to(destino) / 60.0, VOLTA * 0.65, 2.0)
	# a viagem de volta é um deslizar suave: a câmera acompanha sem corte
	var t := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	t.tween_interval(espera)
	t.tween_property(self, "global_position", destino, tempo).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.parallel().tween_property(self, "rotation:y", rotation.y + angle_difference(rotation.y, giro), tempo).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_callback(_voltou)


func _voltou() -> void:
	explodido = false
	protegido = PROTEGIDO
	_rastro.clear()
	_aparece()


## Voa num arco por cima dos prédios até `destino` e só então volta a ser dirigido. `chegou` é chamado na chegada.
func arremessa(destino: Vector3, giro: float, chegou := Callable(), folga := 12.0) -> void:
	explodido = true
	voando_longe = true
	turbo = 0.0
	var de := global_position
	var topo := maxf(de.y, destino.y) + folga
	for i in 41:
		var p := de.lerp(destino, i / 40.0)
		for dx in [-6.0, 6.0]:
			for dz in [-6.0, 6.0]:
				topo = maxf(topo, alturas.get("%d,%d" % [floori((p.x + dx) / 8), floori((p.z + dz) / 8)], 0.0) + 8.0)
	# destino ou partida ao pé de um prédio não conta: ele sobe e desce reto
	var tempo := 1.1 + (topo - de.y + topo - destino.y) / 130.0 + Vector2(destino.x - de.x, destino.z - de.z).length() / 130.0
	var reto := clampf((topo - maxf(de.y, destino.y) - folga) / 60.0, 0.0, 1.0) * 0.25
	var passo := func(t: float) -> void:
		var h := smoothstep(reto, 1.0 - reto, t)
		var p := de.lerp(destino, h)
		p.y = lerpf(de.y if t < 0.5 else destino.y, topo, sin(PI * t))
		velocity = (p - global_position) * Engine.physics_ticks_per_second
		global_position = p
	var g0 := rotation.y
	var t := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	t.tween_method(passo, 0.0, 1.0, tempo)
	t.parallel().tween_property(self, "rotation:y", g0 + angle_difference(g0, giro), tempo * 0.6)
	t.tween_callback(func():
		voando_longe = false
		velocity = Vector3.ZERO
		_solta_no_lugar()
		if chegou.is_valid():
			chegou.call())


func _solta_no_lugar() -> void:
	explodido = false
	protegido = PROTEGIDO
	_rastro.clear()


func _cabe(p: Vector3) -> bool:
	return _procura(p, 2.5, 1, 1).is_empty()


## Por onde ele veio estava livre: volta para o ponto mais recente do caminho que tenha espaço em volta.
func _lugar_livre(bateu_em: Vector3) -> Vector3:
	for k in range(_rastro.size() - 1, -1, -1):
		var p := _rastro[k]
		if p.distance_to(bateu_em) > 7.0 and _cabe(p):
			return p
	# quase não andou: procura em volta, subindo
	for alto in [0.0, 6.0, 15.0, 40.0]:
		for i in 12:
			var p := bateu_em + Vector3(cos(i * TAU / 12) * 8.0, alto, sin(i * TAU / 12) * 8.0)
			if _cabe(p) and _ve(bateu_em, p):
				return p
	return _rastro[0] if not _rastro.is_empty() else bateu_em


func _ve(a: Vector3, b: Vector3) -> bool:
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a, b, 1)).is_empty()


## Direção com mais espaço à frente; entre as boas, a mais parecida com a que ele já tinha.
func _caminho_aberto(de: Vector3) -> float:
	var melhor := rotation.y
	var nota := -INF
	for i in 24:
		var a := rotation.y + i * TAU / 24
		var f := Basis(Vector3.UP, a) * Vector3.FORWARD
		var lado := f.cross(Vector3.UP) * 1.5
		var livre := 90.0
		for d in [-lado, Vector3.ZERO, lado]:
			var r := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(de + d, de + d + f * 90.0, 1))
			if r:
				livre = minf(livre, de.distance_to(r.position))
		var n := livre - absf(angle_difference(rotation.y, a)) * 8.0 - _desconto(de + f * 25.0)
		if n > nota:
			nota = n
			melhor = a
	return melhor


func _desconto(_p: Vector3) -> float:
	return 0.0


## Quanto passou da borda, apontando para fora. Zero dentro da cidade.
func _fora() -> Vector3:
	var p := Vector2(global_position.x, global_position.z)
	var q := p - p.clamp(AREA.position, AREA.end)
	return Vector3(q.x, 0, q.y)


func _volta_da_borda(delta: float) -> void:
	var fora := _fora()
	if fora == Vector3.ZERO:
		return
	var angulo := (-global_basis.z).signed_angle_to(-fora, Vector3.UP)
	gira(clampf(angulo, -1.0, 1.0) * minf(fora.length() / 20.0, 1.0) * 2.5 * delta)


# ---- Fantasias do lava-rápido ----

func veste(tipo: String) -> void:
	tira_fantasia()
	_fantasia = FANTASIA
	match tipo:
		"cor":
			var capa := StandardMaterial3D.new()
			capa.albedo_color = Color([Color("ff4fa8"), Color("35d06a"), Color("9a4fe0"), Color("ff9a1f")].pick_random(), 0.72)
			capa.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			capa.roughness = 0.4
			_pinta(capa)
		"espuma":
			var f := Forma.new()
			for i in 26:
				var a := i * 2.4
				f.bola(Color("fbfdff") if i % 4 else Color("bfe6ff"), Vector3(cos(a) * 0.75, 0.15 + (i % 5) * 0.13, sin(a) * (0.5 + (i % 4) * 0.35)), Vector3.ONE * (0.38 + (i % 3) * 0.14))
			_espuma = MeshInstance3D.new()
			_espuma.mesh = f.malha()
			$Corpo.add_child(_espuma)
		"lama":
			var lama := StandardMaterial3D.new()
			lama.albedo_color = Color(0.42, 0.25, 0.12, 0.8)
			lama.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			_pinta(lama)
		"gigante": tamanho = 2.1
		"mini": tamanho = 0.45
	_aparece()


## Só a cor: quem está gigante ou com espuma continua assim.
func pinta_de(cor: Color) -> void:
	_fantasia = FANTASIA
	var capa := StandardMaterial3D.new()
	capa.albedo_color = Color(cor, 0.78)
	capa.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	capa.roughness = 0.4
	_pinta(capa)


func tira_fantasia() -> void:
	_fantasia = 0.0
	tamanho = 1.0
	$Corpo.scale = Vector3.ONE
	_pinta(null)
	if _espuma:
		_espuma.queue_free()
		_espuma = null


func _pinta(capa: Material) -> void:
	for m: MeshInstance3D in $Corpo.find_children("*", "MeshInstance3D", true, false):
		m.material_overlay = capa


# ---- Herói: só cor e desenho; o tiro é de herois/herois.gd ----

func _monta() -> void:
	pass


func vira(nome: String) -> void:
	if nome == _heroi:
		return
	tira_fantasia()
	_heroi = nome
	cores = CORES.duplicate()
	if nome:
		cores.assign(Herois.LISTA[nome].cores)
	for f in $Corpo.get_children():
		$Corpo.remove_child(f)
		f.queue_free()
	_monta()


## O desenho do herói, virado para a câmera de trás.
func _emblema(onde: Vector3, tam: float) -> void:
	if _heroi == "":
		return
	var q := QuadMesh.new()
	q.size = Vector2(tam, tam)
	q.material = Herois.adesivo(_heroi)
	var m := MeshInstance3D.new()
	m.mesh = q
	m.position = onde
	m.rotation.x = -0.7
	$Corpo.add_child(m)


# ---- Foguete, igual para todos ----

func _monta_fogo(onde: Vector3) -> void:
	_fogo = Node3D.new()
	_fogo.position = onde
	_fogo.scale = Vector3.ONE * 0.001
	$Corpo.add_child(_fogo)
	for f in [[0.24, 1.6, Color("ff7a1a")], [0.13, 1.0, Color("fff0a0")]]:
		var cone := CylinderMesh.new()
		cone.bottom_radius = f[0]
		cone.top_radius = 0.0
		cone.height = f[1]
		var brilho := StandardMaterial3D.new()
		brilho.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		brilho.albedo_color = f[2]
		cone.material = brilho
		var c := MeshInstance3D.new()
		c.mesh = cone
		c.position = Vector3(0, 0, f[1] / 2.0 + (0.0 if f[0] > 0.15 else 0.02))
		c.rotation.x = PI / 2
		c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_fogo.add_child(c)


func _mexe_fogo(suave: float) -> void:
	_fogo.scale = _fogo.scale.lerp(Vector3.ONE * (1.0 if turbo > 0.0 else 0.001), suave)
	_fogo.visible = _fogo.scale.x > 0.05
