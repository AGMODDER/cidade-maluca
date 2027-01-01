class_name Herois
extends Node3D
# Cores e tiros dos heróis. Só atira com o botão; a mira é sozinha: robôs e fogueiras primeiro, depois os objetos da rua.

const ICONES := preload("res://herois/icones.png")
# a ordem é a dos desenhos em icones.png
const LISTA := {
	"aranha": {cores = [Color("e0161c"), Color("1d46b8"), Color("f4f4f4")]},
	"hulk": {cores = [Color("35a82e"), Color("7a2bb5"), Color("a6ef5c")]},
	"capitao": {cores = [Color("1b49b8"), Color("d8202a"), Color("f7f7f2")]},
	"et": {cores = [Color("8ee36a"), Color("3b3f4c"), Color("cfffb8")]},
	"ferro": {cores = [Color("b8141b"), Color("f3b51f"), Color("7fe3ff")]},
	"thor": {cores = [Color("aab4c4"), Color("1f4fb0"), Color("d8202a")]},
	"batman": {cores = [Color("23252f"), Color("3d4150"), Color("f8c51c")]},
	"flash": {cores = [Color("d8161c"), Color("f8c51c"), Color("fff4c2")]},
	"pantera": {cores = [Color("1a1a24"), Color("6a2bc2"), Color("c9b5ff")]},
}
const LONGE := 58.0
const LONGE_COISA := 42.0
const MIRA := 0.6  # cosseno: uns 50 graus para cada lado, ele só aponta mais ou menos
const RAPIDEZ := 62.0

static var heroi := ""
static var _adesivos := {}

var alvo: Veiculo
var acertos := 0
var _espera := 0.0
var _tiros: Array[Dictionary] = []
var _ja := {}  # objeto -> até quando não atirar de novo
var _fios: Array[Dictionary] = []
var _depois: Array[Dictionary] = []  # o que volta ao normal: {t, id}


static func adesivo(nome: String) -> StandardMaterial3D:
	if not _adesivos.has(nome):
		var m := StandardMaterial3D.new()
		m.albedo_texture = ICONES
		m.uv1_scale = Vector3(1.0 / 9.0, 1, 1)
		m.uv1_offset = Vector3(LISTA.keys().find(nome) / 9.0, 0, 0)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		m.roughness = 0.5
		_adesivos[nome] = m
	return _adesivos[nome]


func _physics_process(delta: float) -> void:
	_voa(delta)
	_puxa_fios(delta)
	for d in _depois:
		d.t -= delta
		if d.t <= 0.0 and is_instance_id_valid(d.id):
			instance_from_id(d.id).gravity_scale = 1.0
	_depois = _depois.filter(func(d): return d.t > 0.0)
	_espera -= delta
	if alvo == null or alvo.explodido or _espera > 0.0 or not alvo.controles.quer_atirar():
		return
	var quem := _mira()
	atira(quem)
	_espera = 0.14 if quem is Alvo and quem.agua else 0.45


## O alvo mais perto do que está à frente e à vista; robô e fogueira antes dos objetos.
func _mira() -> Node3D:
	var melhor: Node3D = null
	var perto := LONGE
	for a: Alvo in get_tree().get_nodes_in_group("alvo"):
		if a.vivo and _serve(a, perto):
			melhor = a
			perto = a.global_position.distance_to(alvo.global_position)
	if melhor:
		return melhor
	var agora := Time.get_ticks_msec()
	perto = LONGE_COISA
	var meio := alvo.global_position - alvo.global_basis.z * LONGE_COISA * 0.55
	for o: Objeto in alvo._procura(meio, LONGE_COISA * 0.5, Objeto.CAMADA, 32):
		if _ja.get(o, 0) < agora and _serve(o, perto):
			melhor = o
			perto = o.global_position.distance_to(alvo.global_position)
	if melhor:
		if _ja.size() > 80:
			_ja.clear()
		_ja[melhor] = agora + 7000
	return melhor


func _serve(a: Node3D, perto: float) -> bool:
	var d := a.global_position + Vector3.UP * 0.8 - alvo.global_position
	if d.length() > perto or d.normalized().dot(-alvo.global_basis.z) < MIRA:
		return false
	return alvo._ve(alvo.global_position + Vector3.UP * 0.6, a.global_position + Vector3.UP * 0.8)


## Sem alvo (null), o tiro vai reto: o botão sempre faz alguma coisa.
func atira(quem: Node3D) -> void:
	var tipo := "agua" if quem is Alvo and quem.agua else heroi if heroi else "bola"
	var no := MeshInstance3D.new()
	no.mesh = desenho(tipo)
	no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(no)
	no.global_position = alvo.global_position - alvo.global_basis.z * 1.6 + Vector3.UP * 0.5
	var fim := no.global_position - alvo.global_basis.z * LONGE_COISA
	if quem:
		fim = quem.global_position + Vector3.UP * 0.5
	else:
		var parede := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(alvo.global_position, fim, 1))
		if parede:
			fim = parede.position
	no.look_at(fim)
	_tiros.append({no = no, id = quem.get_instance_id() if quem else 0, fim = fim, tipo = tipo, saltos = 2, volta = false, tempo = 0.0})
	if tipo == "aranha":
		_fio(no, Color.WHITE, 0.9)
	Som.toca({"agua": "agua", "thor": "mola", "capitao": "lata", "hulk": "boom"}.get(tipo, "plop"), no.global_position, -12.0, randf_range(1.1, 1.4))


func _voa(delta: float) -> void:
	for t in _tiros:
		var no: MeshInstance3D = t.no
		t.tempo += delta
		var ate := Vector3.ZERO
		if t.volta:
			ate = alvo.global_position
		elif t.id == 0:
			ate = t.fim
		elif is_instance_id_valid(t.id):
			ate = (instance_from_id(t.id) as Node3D).global_position + Vector3.UP * (0.8 if instance_from_id(t.id) is Alvo else 0.0)
		else:
			t.tempo = 9.0
		if t.tempo > 2.5:
			no.queue_free()
			t.no = null
			continue
		var passo := (RAPIDEZ + alvo.velocity.length()) * delta
		no.global_position = no.global_position.move_toward(ate, passo)
		match t.tipo:
			"thor", "batman": no.rotate_object_local(Vector3.RIGHT, -26.0 * delta)
			"capitao", "flash": no.rotate_y(30.0 * delta)
		if no.global_position.distance_to(ate) > passo:
			continue
		if not t.volta:
			_acerta(t)
		if t.volta and t.tempo > 0.05 and no.global_position.distance_to(alvo.global_position) < 3.0 or not t.tipo in ["thor", "capitao"]:
			no.queue_free()
			t.no = null
	_tiros = _tiros.filter(func(t): return t.no != null)


func _acerta(t: Dictionary) -> void:
	t.volta = true
	t.tempo = 0.0
	if t.id == 0:
		Efeitos.estrelas(t.fim, 8)
		return
	var quem: Node3D = instance_from_id(t.id)
	var onde := quem.global_position
	if quem is Alvo:
		if not quem.vivo:
			return
		acertos += 1
		reage(t.tipo, onde, null)
		quem.acertado.emit(t.tipo)
	else:
		acertos += 1
		reage(t.tipo, onde, quem)
	# o escudo quica para o próximo antes de voltar
	if t.tipo == "capitao" and t.saltos > 0:
		for o: Objeto in alvo._procura(onde, 16.0, Objeto.CAMADA, 12):
			if o != quem and _ja.get(o, 0) < Time.get_ticks_msec():
				_ja[o] = Time.get_ticks_msec() + 7000
				t.id = o.get_instance_id()
				t.saltos -= 1
				t.volta = false
				return


## Cada herói mexe nas coisas do seu jeito. `o` é nulo quando acertou um robô ou uma fogueira.
func reage(tipo: String, onde: Vector3, o: Objeto) -> void:
	var frente := (onde - alvo.global_position) * Vector3(1, 0, 1)
	frente = frente.normalized()
	if o:
		o.bate(frente * 14.0, null)
		if tipo in ["thor", "ferro"]:
			o.set_meta("assada", true)
	match tipo:
		"agua": Efeitos.agua(onde + Vector3.UP, 7, 5.0)
		"bola": Efeitos.estrelas(onde, 10)
		"aranha":
			Efeitos.estrelas(onde, 8)
			if o and not o.freeze:
				o.linear_velocity = -frente * 15.0 + alvo.velocity * 0.6 + Vector3.UP * 9.0
				var teia := MeshInstance3D.new()
				teia.mesh = desenho("aranha")
				teia.scale = Vector3.ONE * 2.6
				o.add_child(teia)
				_fio(o, Color.WHITE, 0.7)
		"thor":
			_raio(onde)
			for p: Objeto in alvo._procura(onde, 5.0, Objeto.CAMADA, 10):
				if p != o:
					p.bate(Vector3.UP * 6.0, null)
				_joga(p, Vector3.UP * 15.0)
		"hulk":
			_onda(onde, Color("6fe04a"), 13.0)
			Efeitos.fumaca(onde, Color("bfe8a8"), 4.0)
			for p: Objeto in alvo._procura(onde, 13.0, Objeto.CAMADA, 24):
				if p != o:
					p.bate(Vector3.UP * 5.0, null)
				_joga(p, Vector3.UP * randf_range(11.0, 15.0))
		"capitao": Efeitos.estrelas(onde, 14)
		"ferro":
			Efeitos.explode(onde, 0.7)
			_joga(o, frente * 20.0 + Vector3.UP * 9.0)
		"batman":
			# o gancho leva para o alto e solta
			_joga(o, Vector3.UP * 12.0, -0.5, 1.2)
			if o:
				_fio(o, Color("30333f"), 1.3, onde + Vector3.UP * 60.0)
		"flash":
			Efeitos.fumaca(onde, Color("ffe27a"), 4.0)
			_joga(o, frente.rotated(Vector3.UP, 0.7) * 22.0 + Vector3.UP * 12.0)
			if o:
				o.angular_velocity = Vector3.UP * 34.0
		"pantera":
			_onda(onde, Color("8a4fe0"), 11.0)
			for p: Objeto in alvo._procura(onde, 10.0, Objeto.CAMADA, 20):
				if p != o:
					p.bate(frente * 6.0, null)
				_joga(p, (p.global_position - onde + frente).normalized() * 16.0 + Vector3.UP * 7.0)
		"et":
			_joga(o, Vector3.UP * 3.4, 0.0, 3.0)
			if o:
				o.angular_velocity = Vector3(0.6, 1.5, 0.4)
			var luz := MeshInstance3D.new()
			luz.mesh = desenho("luz")
			add_child(luz)
			luz.global_position = onde + Vector3.UP * 6.0
			_some(luz, 2.6)


func _joga(o: Objeto, v: Vector3, peso := 1.0, tempo := 0.0) -> void:
	if o == null or o.freeze:
		return
	o.linear_velocity = v
	o.gravity_scale = peso
	if tempo > 0.0:
		_depois.append({t = tempo, id = o.get_instance_id()})


func _some(no: Node3D, tempo: float) -> void:
	var t := no.create_tween()
	t.tween_interval(tempo)
	t.tween_property(no, "scale", Vector3.ONE * 0.01, 0.2)
	t.tween_callback(no.queue_free)


## Linha esticada do veículo (ou de `de`) até o nó, enquanto o nó existir.
func _fio(ate: Node3D, cor: Color, tempo: float, de := Vector3.INF) -> void:
	var m := MeshInstance3D.new()
	m.mesh = Fabrica.malha("fio" + cor.to_html(), func(): return Forma.new().caixa(cor, Vector3.ZERO, Vector3(0.09, 0.09, 1)).malha())
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	_fios.append({no = m, id = ate.get_instance_id(), de = de, t = tempo})
	_puxa_fios(0.0)


func _puxa_fios(delta: float) -> void:
	for f in _fios:
		f.t -= delta
		if f.t <= 0.0 or not is_instance_id_valid(f.id):
			f.no.queue_free()
			f.t = 0.0
			continue
		var b: Vector3 = (instance_from_id(f.id) as Node3D).global_position
		var a: Vector3 = f.de if f.de != Vector3.INF else alvo.global_position + Vector3.UP * 0.3
		if a.distance_to(b) > 0.1:
			f.no.look_at_from_position((a + b) / 2.0, b, Vector3.RIGHT)
			f.no.scale.z = a.distance_to(b)
	_fios = _fios.filter(func(f): return f.t > 0.0)


func _onda(onde: Vector3, cor: Color, raio: float) -> void:
	var m := MeshInstance3D.new()
	m.mesh = Fabrica.malha("onda" + cor.to_html(), func(): return Forma.new().anel(cor, Vector3.ZERO, 0.86, 1.0, 1.6).malha())
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	m.global_position = onde
	var t := m.create_tween()
	t.tween_property(m, "scale", Vector3(raio, raio * 0.5, raio), 0.45).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	t.tween_property(m, "scale:y", 0.01, 0.15)
	t.tween_callback(m.queue_free)


## Um traço desenhado, sem clarão.
func _raio(onde: Vector3) -> void:
	if not Efeitos.cabe_clarao(Time.get_ticks_msec() / 1000.0):
		return
	var m := MeshInstance3D.new()
	m.mesh = desenho("raio")
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	m.global_position = onde
	m.rotation.y = randf() * TAU
	_some(m, 0.4)
	Efeitos.estrelas(onde, 16)


static func desenho(tipo: String) -> Mesh:
	return Fabrica.malha("tiro_" + tipo, func():
		var f := Forma.new()
		match tipo:
			"bola": f.bola(Color("ff6fb5"), Vector3.ZERO, Vector3.ONE * 0.7)
			"agua": f.bola(Color("6cc5ff"), Vector3.ZERO, Vector3(0.45, 0.45, 1.3)).bola(Color("dff4ff"), Vector3(0, 0.1, 0.5), Vector3.ONE * 0.35)
			"aranha":
				for i in 3:
					f.anel(Color.WHITE, Vector3.ZERO, 0.42 - i * 0.14, 0.47 - i * 0.14)
				for i in 6:
					f.caixa(Color.WHITE, Vector3.ZERO, Vector3(1.0, 0.05, 0.05), Vector3(0, i * PI / 6, 0)).caixa(Color.WHITE, Vector3.ZERO, Vector3(1.0, 0.05, 0.05), Vector3(0, 0, i * PI / 6))
			"hulk":
				var g := Color("3fb936")
				f.caixa(g, Vector3.ZERO, Vector3(1.3, 1.2, 1.1))
				for i in 4:
					f.bola(g.lightened(0.15), Vector3(-0.48 + i * 0.32, 0.15, -0.6), Vector3(0.34, 0.75, 0.5))
				f.bola(g.darkened(0.15), Vector3(0.6, -0.3, -0.45), Vector3(0.45, 0.4, 0.8)).tubo(Color("7a2bb5"), Vector3(0, 0, 0.75), 0.5, 0.5, 0.5, Vector3(PI / 2, 0, 0))
			"capitao":
				var c := [Color("d8202a"), Color("f7f7f2"), Color("d8202a"), Color("1b49b8")]
				for i in 4:
					f.tubo(c[i], Vector3(0, i * 0.04, 0), 1.0 - i * 0.24, 1.0 - i * 0.24, 0.12)
				f.caixa(Color.WHITE, Vector3(0, 0.2, 0), Vector3(0.3, 0.06, 0.1)).caixa(Color.WHITE, Vector3(0, 0.2, 0), Vector3(0.1, 0.06, 0.3))
			"ferro":
				for s in [-0.3, 0.3]:
					f.tubo(Color("7fe3ff"), Vector3(s, 0, 0), 0.13, 0.13, 2.6, Vector3(PI / 2, 0, 0)).bola(Color.WHITE, Vector3(s, 0, -1.3), Vector3.ONE * 0.45)
			"thor":
				f.tubo(Color("7a4a22"), Vector3(0, -0.5, 0), 0.11, 0.11, 1.3).caixa(Color("b9c2d0"), Vector3(0, 0.3, 0), Vector3(1.35, 0.75, 0.75))
				f.caixa(Color("8d97a8"), Vector3(0, 0.3, 0), Vector3(0.9, 0.8, 0.8)).bola(Color("b9c2d0"), Vector3(0, -1.15, 0), Vector3.ONE * 0.3)
			"batman":
				for s in [-1.0, 1.0]:
					f.caixa(Color("23252f"), Vector3(0.5 * s, 0, 0.1), Vector3(1.0, 0.12, 0.4), Vector3(0, 0.45 * s, 0)).caixa(Color("23252f"), Vector3(0.85 * s, 0, 0.45), Vector3(0.45, 0.12, 0.25), Vector3(0, 1.1 * s, 0))
				f.caixa(Color("f8c51c"), Vector3(0, 0.03, 0), Vector3(0.4, 0.14, 0.35))
			"flash":
				for i in 5:
					f.anel(Color("ffd83a") if i % 2 else Color.WHITE, Vector3(0.12 * (i % 2), i * 0.42 - 0.8, 0), 0.2 + i * 0.16, 0.34 + i * 0.16)
			"pantera":
				for i in 3:
					f.caixa(Color("a566ff"), Vector3((i - 1) * 0.45, 0, 0), Vector3(0.16, 0.16, 1.7), Vector3(0, 0, 0)).bola(Color("e2ccff"), Vector3((i - 1) * 0.45, 0, -0.85), Vector3.ONE * 0.28)
			"et": f.anel(Color("9dff7a"), Vector3.ZERO, 0.45, 0.75).bola(Color("d9ffd0"), Vector3.ZERO, Vector3.ONE * 0.5)
			"raio":
				var p := Vector3.ZERO
				for i in 9:
					var q := Vector3((1.7 if i % 2 else -1.7) * (0.6 + 0.1 * i), (i + 1) * 3.2, 0)
					var d := q - p
					f.caixa(Color("ffe14a"), (p + q) / 2.0, Vector3(0.45 + i * 0.05, d.length() + 0.3, 0.3), Vector3(0, 0, -atan2(d.x, d.y)))
					p = q
			"luz": f.tubo(Color("a8ff8a"), Vector3.ZERO, 2.2, 0.5, 12.0)
		var m := f.malha()
		if tipo == "luz":
			var v := StandardMaterial3D.new()
			v.albedo_color = Color(0.6, 1.0, 0.5, 0.35)
			v.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			v.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			m.surface_set_material(0, v)
		return m)


## Para a abertura preparar tudo que costuma estar escondido.
func mostra_todos(onde: Vector3, pai: Node3D) -> void:
	for tipo: String in LISTA.keys() + ["bola", "agua", "raio", "luz"]:
		var m := MeshInstance3D.new()
		m.mesh = desenho(tipo)
		m.position = onde
		pai.add_child(m)
	for tipo: String in LISTA:
		var q := QuadMesh.new()
		q.material = adesivo(tipo)
		var m := MeshInstance3D.new()
		m.mesh = q
		m.position = onde
		pai.add_child(m)
