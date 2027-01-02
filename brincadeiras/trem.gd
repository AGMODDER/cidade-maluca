class_name Trem
extends Brincadeira
# Encostou, engatou: forma uma fila comprida que balança atrás dele pela cidade toda. Na estação eles descem e dançam. Solta no botão, na batida ou ao começar uma corrida.

const QUANTOS := 12
const ESPACO := 2.7
const ESTACAO := Vector3(34, 0, 0)
const DESCEM := 9.0

var fila: Array[Node3D] = []
var espalhou := 0
var cheio := 0  # vezes que engatou todos ou levou uma fila boa até a estação
var desceram := 0
var _na_estacao := {}  # coisa -> segundos que ainda fica
var _coisas: Array[Node3D] = []
var _rastro := PackedVector3Array()  # de 0,5 em 0,5 m; o último é o mais novo
var _voando := {}  # coisa -> velocidade
var _tempo := 0.0
var _quem: Veiculo  # quem puxa; a câmera dele fica mais longe para o trem não tapar a rua


func acordada() -> bool:
	return not _na_estacao.is_empty() or not fila.is_empty() or not _voando.is_empty() or super()


func monta() -> void:
	# plataforma do lado da rua, com telhado listrado e um arco por cima
	var f := Forma.new().caixa(Color("9fb0c8"), ESTACAO + Vector3(0, 0.25, -6.6), Vector3(16, 0.5, 5.0)).caixa(Color("ffe14a"), ESTACAO + Vector3(0, 0.3, -4.2), Vector3(16, 0.5, 0.3))
	for i in 8:
		f.caixa(Color("e5322d") if i % 2 else Color("fbfbf5"), ESTACAO + Vector3(i * 2.0 - 7.0, 5.6, -7.0), Vector3(2.0, 0.35, 5.0), Vector3(0.12, 0, 0))
	for s in [-1.0, 1.0]:
		f.caixa(Color("2fb5ff"), ESTACAO + Vector3(7.0 * s, 2.9, -8.6), Vector3(0.5, 5.4, 0.5)).caixa(Color("2fb5ff"), ESTACAO + Vector3(0, 3.6, 5.4 * s), Vector3(0.7, 7.2, 0.7))
	f.caixa(Color("ffc928"), ESTACAO + Vector3(0, 7.4, 0), Vector3(0.9, 0.9, 11.6))
	desenha(f.malha())
	desenha(Guia.placa("Trem"), ESTACAO + Vector3(0, 9.4, 0)).rotation.y = PI / 2
	for i in QUANTOS:
		var m := desenha(_desenho(i % 6), _casa(i))
		m.visibility_range_end = 220.0
		m.top_level = true
		m.global_transform = global_transform * Transform3D(Basis.IDENTITY, _casa(i))
		_coisas.append(m)


func _casa(i: int) -> Vector3:
	return Vector3((i - 5.5) * 4.5, 0.9, 4.2 if i % 2 else -4.2)


func _desenho(i: int) -> Mesh:
	return Fabrica.malha("trem%d" % i, func():
		var cor: Color = Efeitos.FESTA[i]
		var e := Color("1d2b45")
		var f := Forma.new().caixa(cor, Vector3(0, -0.15, 0), Vector3(1.6, 0.7, 2.0)).tubo(Color("ffc928"), Vector3(0, -0.3, -1.15), 0.12, 0.12, 0.5, Vector3(PI / 2, 0, 0))
		for x in [-0.8, 0.8]:
			for z in [-0.6, 0.6]:
				f.tubo(e, Vector3(x, -0.5, z), 0.38, 0.38, 0.2, Vector3(0, 0, PI / 2)).tubo(Color("ffc928"), Vector3(x, -0.5, z), 0.16, 0.16, 0.24, Vector3(0, 0, PI / 2))
		match i:
			0: f.bola(Color("ffe14a"), Vector3(0, 0.6, 0.1), Vector3(1.3, 1.0, 1.5)).bola(Color("ffe14a"), Vector3(0, 1.3, -0.45), Vector3.ONE * 0.85).caixa(Color("ff8a1f"), Vector3(0, 1.25, -0.95), Vector3(0.4, 0.14, 0.35))
			1: f.bola(Color("8fd3ff"), Vector3(0, 0.8, 0), Vector3.ONE * 1.5).anel(Color.WHITE, Vector3(0, 0.8, 0), 0.68, 0.82)
			2: f.caixa(Color("ff6fb5"), Vector3(0, 0.8, 0), Vector3.ONE * 1.25).caixa(Color.WHITE, Vector3(0, 0.8, 0), Vector3(0.3, 1.28, 1.28)).caixa(Color.WHITE, Vector3(0, 0.8, 0), Vector3(1.28, 1.28, 0.3))
			3: f.bola(Color("f7f7f2"), Vector3(0, 0.7, 0.1), Vector3(1.4, 1.1, 1.7)).bola(e, Vector3(0.3, 0.95, 0.3), Vector3(0.7, 0.6, 0.6)).bola(Color("f7f7f2"), Vector3(0, 1.2, -0.75), Vector3(0.85, 0.85, 0.7)).bola(Color("ff9fb8"), Vector3(0, 1.05, -1.05), Vector3(0.6, 0.4, 0.3))
			4: f.tubo(Color("d9953f"), Vector3(0, 0.6, 0), 0.25, 0.6, 1.0).bola(Color("ffb3d1"), Vector3(0, 1.3, 0), Vector3.ONE * 1.1).bola(Color("fff3e0"), Vector3(0, 1.85, 0), Vector3.ONE * 0.8).bola(Color("e5322d"), Vector3(0, 2.3, 0), Vector3.ONE * 0.3)
			5: f.bola(Color("35b44a"), Vector3(0, 0.6, 0.1), Vector3(1.3, 1.0, 1.7)).tubo(Color("35b44a"), Vector3(0, 1.3, -0.5), 0.3, 0.25, 1.3).bola(Color("35b44a"), Vector3(0, 2.0, -0.7), Vector3(0.7, 0.6, 1.0))
		if i in [0, 3, 5]:
			var y: float = [1.45, 0, 0, 1.35, 0, 2.15][i]
			for s in [-1.0, 1.0]:
				f.bola(Color.WHITE, Vector3(0.25 * s, y, -0.8), Vector3.ONE * 0.28).bola(e, Vector3(0.25 * s, y, -0.92), Vector3.ONE * 0.14)
		return f.malha())


func _physics_process(delta: float) -> void:
	if not acordada():
		return
	_tempo += delta
	_voa(delta)
	_danca(delta)
	var p := alvo.global_position
	var solta: bool = alvo.controles.soltou_trem or alvo.controles.corrida
	alvo.controles.soltou_trem = false
	alvo.controles.puxando = not fila.is_empty() and not solta
	if fila.size() and (solta or alvo.explodido and not alvo.voando_longe and not alvo.get_node("Corpo").visible):
		_espalha()
		return
	for i in _coisas.size():
		var o := _coisas[i]
		if o not in fila and not _voando.has(o) and not _na_estacao.has(o) and not alvo.explodido and p.distance_to(o.global_position) < 1.7 + alvo.alcance:
			if fila.is_empty():
				_rastro = PackedVector3Array([p + alvo.global_basis.z * 3.0, p])
			fila.append(o)
			cheio += int(fila.size() == QUANTOS)
			o.scale = Vector3.ONE * 0.75
			Som.toca("plop", p, 3.0, 0.8 + fila.size() * 0.09)
			Efeitos.estrelas(o.global_position, 10)
	if fila.is_empty():
		return
	var e := onde() - ESTACAO
	if absf(e.x) < 6.0 and absf(e.z) < 6.0 and e.y < 8.0 and not alvo.explodido:
		_desembarca()
		return
	if _quem != alvo:
		_solta_camera()
		_quem = alvo
	alvo.afasta = maxf(alvo.afasta, 2.0)
	while _rastro[-1].distance_to(p) >= 0.5:
		_rastro.append(_rastro[-1].move_toward(p, 0.5))
	var guarda := int((fila.size() + 2) * ESPACO / 0.5) + 10
	if _rastro.size() > guarda + 60:
		_rastro = _rastro.slice(_rastro.size() - guarda)
	for k in fila.size():
		var i := _rastro.size() - 1 - int((alvo.alcance + 1.0 + (k + 0.5) * ESPACO) / 0.5)
		if i < 1:
			i = 1
		var o := fila[k]
		var ate := _rastro[i]
		var d := _rastro[i] - _rastro[i - 1]
		o.global_position = o.global_position.lerp(ate + Vector3.UP * (0.1 + 0.12 * absf(sin(_tempo * 9.0 + k))), 1.0 - exp(-14.0 * delta))
		if Vector2(d.x, d.z).length() > 0.05:
			o.rotation.y = lerp_angle(o.rotation.y, atan2(-d.x, -d.z), 1.0 - exp(-10.0 * delta))
		o.rotation.z = sin(_tempo * 5.0 - k * 0.8) * 0.1


func _vaga(i: int) -> Vector3:
	return ESTACAO + Vector3((i % 6 - 2.5) * 2.5, 1.3, -5.6 - (i / 6) * 2.1)


## Cada um pula para a plataforma, dança e depois volta para o lugar dele.
func _desembarca() -> void:
	desceram += fila.size()
	cheio += int(fila.size() >= 4)
	alvo.controles.puxando = false
	Som.toca("buzina", to_global(ESTACAO), 2.0, 0.8)
	Som.toca("palmas", to_global(ESTACAO), 3.0)
	Efeitos.confete(to_global(ESTACAO + Vector3(0, 5, -5)), 110, 13.0)
	for k in fila.size():
		var o := fila[k]
		_na_estacao[o] = DESCEM + k * 0.25
		var de := o.global_position
		var t := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
		t.tween_interval(k * 0.15)
		t.tween_method(func(q: float): o.global_position = de.lerp(to_global(_vaga(k)), q) + Vector3.UP * sin(q * PI) * 4.0, 0.0, 1.0, 0.7)
		t.tween_callback(func(): Som.toca("plop", o.global_position, 1.0, 0.9 + k * 0.08))
	fila.clear()
	_rastro.clear()
	_solta_camera()


func _danca(delta: float) -> void:
	for o: Node3D in _na_estacao.keys():
		_na_estacao[o] -= delta
		o.rotation = Vector3(0, global_rotation.y + PI + sin(_tempo * 6.0) * 0.5, sin(_tempo * 9.0) * 0.15)
		if _na_estacao[o] <= 0.0:
			_na_estacao.erase(o)
			_volta_para_casa(o)


func _espalha() -> void:
	espalhou += 1
	alvo.controles.puxando = false
	for k in fila.size():
		_voando[fila[k]] = Vector3(randf_range(-9, 9), randf_range(9, 17), randf_range(-9, 9))
		fila[k].set_meta("t", 2.6 + k * 0.1)
	Som.toca("graca", alvo.global_position, 3.0)
	fila.clear()
	_rastro.clear()
	_solta_camera()


func _solta_camera() -> void:
	if _quem:
		_quem.afasta = 1.0
	_quem = null


func _voa(delta: float) -> void:
	for o: Node3D in _voando.keys():
		var v: Vector3 = _voando[o]
		v.y -= 26.0 * delta
		o.global_position += v * delta
		o.rotate_object_local(Vector3(0.6, 0.3, 0.7).normalized(), 7.0 * delta)
		if v.y < 0.0 and o.global_position.y < 11.1:
			v = Vector3(v.x * 0.6, -v.y * 0.55, v.z * 0.6)
		_voando[o] = v
		o.set_meta("t", o.get_meta("t") - delta)
		if o.get_meta("t") <= 0.0:
			_voando.erase(o)
			_volta_para_casa(o)


func _volta_para_casa(o: Node3D) -> void:
	Efeitos.estrelas(o.global_position, 8)
	o.global_transform = global_transform * Transform3D(Basis.IDENTITY, _casa(_coisas.find(o)))
	o.scale = Vector3.ONE * 0.1
	create_tween().tween_property(o, "scale", Vector3.ONE, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
