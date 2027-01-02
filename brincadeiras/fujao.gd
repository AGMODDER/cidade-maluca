class_name Fujao
extends Alvo
# Do nada, um bicho num carro, moto ou drone aparece na frente dele, buzina e foge pelas ruas. Alcançou: rodopia e vira festa.
# Foge sempre mais devagar do que ele, e espera quando ele fica para trás. Ninguém perde: se ele não quiser ir, o bicho some rindo.

const DURA := 90.0
const CANSA := 20.0  # segundos até ficar cansado e fácil de pegar
const RAPIDO := 32.0

var alvo: Veiculo
var guia: Guia
var transito: Transito
var pegou := 0
var apareceu := 0
var tipo := ""
var espera := 20.0  # segundos até aparecer
var fugindo := 0.0  # segundos que ainda foge
var _via := PackedVector2Array()
var _i := 0
var _v := 0.0
var _y := 10.25
var _pula := 0.0  # 1 no começo do pulo, 0 no fim
var _tonto := 0.0
var _buzina := 0.0
var _tempo := 0.0
var _dir := Vector2.UP
var _bicho := ""
var _corpo := Node3D.new()
var _carro := MeshInstance3D.new()
var _quem := MeshInstance3D.new()
var _seta := MeshInstance3D.new()


func _ready() -> void:
	vivo = false
	visible = false
	add_child(_corpo)
	_corpo.add_child(_carro)
	_corpo.add_child(_quem)
	_quem.scale = Vector3.ONE * 0.8
	_seta.mesh = Fabrica.malha("casinha_seta", Bichinhos.desenho_seta)
	add_child(_seta)
	# o tiro não pega, mas atrapalha: ele roda no lugar e fica mais fácil
	acertado.connect(func(_nome): _tonto = 1.2)


func _physics_process(delta: float) -> void:
	if alvo == null:
		return
	_tempo += delta
	var eu := alvo.global_position
	if not vivo:
		if visible:
			# na festa dança à frente dele, sem tapar a câmera
			var f := -alvo.global_basis.z * Vector3(1, 0, 1)
			var palco := eu + f.normalized() * 11.0 - alvo.global_basis.x * 5.5  # ao lado do troféu
			global_position = global_position.lerp(Vector3(palco.x, _y, palco.z), 1.0 - exp(-7.0 * delta))
			return
		# nem na corrida, nem na Lua, nem no meio de outra brincadeira
		if not transito.rota.is_empty() or guia.destino or guia._aqui or eu.y > 90.0 or alvo.explodido:
			return
		espera -= delta
		if espera <= 0.0:
			espera = 1.0
			_aparece()
		return
	fugindo -= delta
	var longe := Vector2(eu.x, eu.z).distance_to(Vector2(global_position.x, global_position.z))
	if fugindo <= 0.0 or longe > 160.0 or not transito.rota.is_empty() or not _anda(delta, longe):
		_some()
		return
	_buzina -= delta
	if _buzina <= 0.0:
		_buzina = 4.0
		Som.toca("buzina" if randf() < 0.5 else Surpresas.BICHOS[_bicho], global_position, 2.0, 1.3)
	if not alvo.explodido and eu.distance_to(global_position) < 4.2 + alvo.alcance * alvo.tamanho:
		_pega()


## Na rua em que ele está, uns 40 m à frente e indo para longe.
func _aparece() -> void:
	var eu := Vector2(alvo.global_position.x, alvo.global_position.z)
	var f := Vector2(-alvo.global_basis.z.x, -alvo.global_basis.z.z).normalized()
	var melhor := 32.0
	var via := PackedVector2Array()
	for q in transito._vias:
		if transito.ruins.has(Transito.chave(q)):
			continue
		for i in q.size() - 1:
			var p := Geometry2D.get_closest_point_to_segment(eu + f * 42.0, q[i], q[i + 1])
			var d := p.distance_to(eu + f * 42.0)
			if d < melhor and p.distance_to(q[i + 1]) > 1.0 and (q[i + 1] - q[i]).normalized().dot(f) > 0.2:
				melhor = d
				via = PackedVector2Array([p]) + q.slice(i + 1)
	if via.is_empty():
		return
	# quem está na rua não alcança um drone, nem ele do alto alcança a rua
	tipo = "drone" if alvo is Drone else ["carro", "moto"].pick_random()
	_bicho = Surpresas.BICHOS.keys().pick_random()
	_carro.mesh = Forma.modelo(tipo, Corrida.RIVAIS.pick_random())
	_quem.mesh = Surpresas.bicho(_bicho)
	var t := _carro.mesh.get_aabb()
	_carro.position.y = -t.position.y
	_quem.position = Vector3(0, t.size.y * (0.55 if tipo == "moto" else 0.75), 0.1)
	_seta.position.y = t.size.y + 4.0
	_via = via
	_i = 1
	_dir = (via[1] - via[0]).normalized()
	_y = 10.25 if tipo != "drone" else clampf(alvo.global_position.y, 16.0, 45.0)
	_v = RAPIDO
	_tonto = 0.0
	_pula = 1.0
	_buzina = 1.5
	fugindo = DURA
	apareceu += 1
	global_position = Vector3(via[0].x, _y, via[0].y)
	scale = Vector3.ONE
	_corpo.transform = Transform3D.IDENTITY
	_seta.visible = true
	visible = true
	vivo = true
	Som.toca("pop", global_position, 4.0)
	Som.toca("buzina", global_position, 4.0, 1.4)
	Efeitos.fumaca(global_position + Vector3.UP, Color.WHITE, 6.0)
	Efeitos.estrelas(global_position + Vector3.UP * 2, 30)


## Falso quando a rua acabou.
func _anda(delta: float, longe: float) -> bool:
	_tonto = maxf(_tonto - delta, 0.0)
	var dele := Vector2(alvo.velocity.x, alvo.velocity.z).length()
	# de perto foge quase tão rápido quanto ele e vai cansando; de longe anda mais devagar, esperando
	var cansaco := clampf((DURA - fugindo) / CANSA, 0.0, 1.0)
	var quer := clampf(dele * lerpf(0.95, 0.72, cansaco), lerpf(13.0, 7.0, cansaco), RAPIDO) if longe < 50.0 else 9.0
	_v = move_toward(_v, 0.0 if _tonto > 0.0 else quer, (40.0 if _tonto > 0.0 else 14.0) * delta)
	var p := Vector2(global_position.x, global_position.z)
	var falta := _v * delta
	while falta > 0.0:
		var d := p.distance_to(_via[_i])
		if d > falta:
			p = p.move_toward(_via[_i], falta)
			break
		p = _via[_i]
		falta -= d
		_i += 1
		if _i >= _via.size():
			_via = transito.segue(_via)
			_i = 0
			if _via.is_empty():
				return false
	if p.distance_to(_via[_i]) > 0.2:
		_dir = _dir.slerp((_via[_i] - p).normalized(), 1.0 - exp(-7.0 * delta)).normalized()
	if tipo == "drone":
		_y = lerpf(_y, clampf(alvo.global_position.y, 16.0, 45.0), 1.0 - exp(-1.5 * delta))
	else:
		var r := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(p.x, _y + 2.5, p.y), Vector3(p.x, 8.5, p.y), 1))
		if r:
			_y = lerpf(_y, r.position.y, 1.0 - exp(-20.0 * delta))
		# carro na frente: pula por cima; cone e caixa ele derruba
		var bico := Vector3(_dir.x, 0, _dir.y)
		if _pula <= 0.0 and transito.npcs.any(func(n): return n.visible and n.tipo != "drone" and (n.global_position - global_position).dot(bico) > 0.0 and (n.global_position - global_position).length() < 6.0 + _v * 0.3):
			_pula = 1.0
			Som.toca("mola", global_position, 1.0)
		Objeto.atropela(alvo, global_position + bico * 2.5, bico * _v)
	_pula = maxf(_pula - delta / 0.9, 0.0)
	global_position = Vector3(p.x, _y + sin(_pula * PI) * 4.5, p.y)
	_corpo.rotation = Vector3(0, atan2(-_dir.x, -_dir.y) + _tonto * 10.0, sin(_tempo * 6.0) * 0.1)
	# dança no banco e olha para trás de vez em quando
	_quem.rotation.y = PI * smoothstep(0.3, 0.6, sin(_tempo * 1.7))
	_quem.scale = Vector3.ONE * (0.8 + sin(_tempo * 12.0) * 0.05)
	_seta.scale = Vector3.ONE * (1.0 + sin(_tempo * 6.0) * 0.15)
	return true


func _pega() -> void:
	pegou += 1
	vivo = false
	_seta.visible = false
	var o := global_position + Vector3.UP * 3.0
	alvo.controles.premio.ganhou("Fujao")
	Som.toca("palmas", o, 4.0)
	Som.toca(Surpresas.BICHOS[_bicho], o, 4.0)
	Som.toca("risada", o, 2.0)
	Efeitos.confete(o, 130, 15.0)
	Efeitos.estrelas(o, 40)
	var t := create_tween()
	t.tween_property(_corpo, "rotation:y", _corpo.rotation.y + TAU * 3.0, 3.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.parallel().tween_method(func(k: float): _corpo.position.y = absf(sin(k * PI * 6.0)) * 1.5, 0.0, 1.0, 3.6)
	t.tween_callback(_some)


func _some() -> void:
	vivo = false
	visible = false
	_via = PackedVector2Array()
	espera = randf_range(25.0, 45.0)
	Som.toca("pop", global_position, 2.0)
	Som.toca("risada", global_position, -2.0, 1.3)
	Efeitos.fumaca(global_position + Vector3.UP, Color.WHITE, 5.0)
