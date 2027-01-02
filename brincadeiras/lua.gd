class_name Lua
extends Brincadeira
# Plataforma de foguete: sobe acima das nuvens e pousa na Lua. Lá ele dirige sozinho, com pulos altos e lentos, e desce de paraquedas.
# As estrelas que ele pega giram em volta dele; juntou todas, a Lua faz festa e elas voltam.

const ALTO := 430.0
const RAIO := 5.0
const CHAO := Vector3(0, ALTO, -95)  # o meio do chão da Lua; fica de lado para o foguete subir livre
const LARGO := 72.0
const SAIDA := Vector3(0, 0, 50)
const CRATERAS := [Vector3(-26, 0, -4), Vector3(26, 0, 4), Vector3(0, 0, -22), Vector3(-36, 0, -32), Vector3(38, 0, 30)]

var viagens := 0
var voltou := 0
var maximo := 0.0
var na_lua := false
var pulos := 0
var pegou := 0
var festas := 0
var juntas: Array[MeshInstance3D] = []  # as que já estão com ele
var _seta: MeshInstance3D  # pula em cima da estrela mais perto
var _motor := AudioStreamPlayer.new()
var _quem: Veiculo  # quem está leve
var _estrelas: Array[MeshInstance3D] = []
var _ets: Array[MeshInstance3D] = []
var _foguete: Node3D
var _paraquedas: MeshInstance3D
var _lua: MeshInstance3D
var _indo := false
var _livre := 0.0
var _festa := 0.0
var _ceu: Array[Vector3] = []  # o lugar de cada estrela
var _tempo := 0.0


func monta() -> void:
	var f := Forma.new().tubo(Color("5b6475"), Vector3(0, 0.1, 0), RAIO + 0.8, RAIO + 0.5, 0.2).tubo(Color("1d2b45"), Vector3(0, 0.22, 0), RAIO, RAIO, 0.06)
	for i in 8:
		var a := i * TAU / 8
		f.bola(Color("ffc928") if i % 2 else Color("e5322d"), Vector3(cos(a), 0.05, sin(a)) * RAIO * 1.08 + Vector3.UP * 0.3, Vector3.ONE * 0.8)
	f.caixa(Color("f7f7f2"), Vector3(0, 0.27, 0), Vector3(5, 0.05, 0.7)).caixa(Color("f7f7f2"), Vector3(0, 0.27, 0), Vector3(0.7, 0.05, 5))
	# torre ao lado com um foguete de enfeite, para reconhecer de longe
	for i in 7:
		f.caixa(Color("e5322d") if i % 2 else Color("f7f7f2"), Vector3(0, i * 2.0 + 1.0, -8.5), Vector3(1.0, 2.0, 1.0))
	desenha(f.malha())
	desenha(_desenho_foguete(), Vector3(0, 17.5, -8.5)).scale = Vector3.ONE * 0.8
	_foguete = Node3D.new()
	_foguete.top_level = true
	_foguete.visible = false
	add_child(_foguete)
	for s in [-1.0, 1.0]:
		var m := MeshInstance3D.new()
		m.mesh = _desenho_foguete()
		m.position = Vector3(2.2 * s, 0.4, 0)
		_foguete.add_child(m)
	_paraquedas = MeshInstance3D.new()
	_paraquedas.mesh = Fabrica.malha("paraquedas", func():
		var g := Forma.new()
		for i in 10:
			var a := i * TAU / 10
			g.bola(Efeitos.FESTA[i % 7], Vector3(cos(a) * 3.0, 7.5, sin(a) * 3.0), Vector3(4.0, 2.0, 4.0))
			g.tubo(Color("f7f7f2"), Vector3(cos(a) * 2.1, 4.0, sin(a) * 2.1), 0.03, 0.03, 7.6, Vector3(sin(a) * 0.5, 0, -cos(a) * 0.5))
		return g.bola(Color("f7f7f2"), Vector3(0, 8.1, 0), Vector3(3.6, 1.5, 3.6)).malha())
	_paraquedas.visible = false
	_foguete.add_child(_paraquedas)
	var l := Forma.new().bola(Color("fff3c4"), Vector3.ZERO, Vector3.ONE * 46)
	for c in [Vector3(-9, 12, 17), Vector3(12, -9, 17), Vector3(15, 9, 14), Vector3(-15, -8, 15)]:
		l.bola(Color("ecd894"), c, Vector3(7, 7, 4))
	for s in [-1.0, 1.0]:
		l.bola(Color.WHITE, Vector3(6.5 * s, 3.5, 20.5), Vector3(8, 10, 5)).bola(Color("1d2b45"), Vector3(6.0 * s, 2.8, 22.8), Vector3(4, 5.5, 2.4)).bola(Color("ffb3a0"), Vector3(12.5 * s, -3.5, 18.5), Vector3(5, 3.5, 3))
	for k in 11:
		var a := PI + PI * (k + 0.5) / 11.0
		l.bola(Color("c0392b"), Vector3(cos(a) * 7.5, -5.0 + sin(a) * 4.5, 21.6 - absf(sin(a)) * 1.2), Vector3.ONE * 2.0)
	_lua = desenha(l.malha(), CHAO + Vector3(0, 14, -82))
	_lua.visibility_range_end = 0.0
	_lua.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_monta_chao()
	# nuvens no caminho
	var n := Fabrica.malha("nuvem", func():
		var g := Forma.new()
		for i in 7:
			g.bola(Color("fbfdff"), Vector3((i - 3) * 6.0, (3 - absi(i - 3)) * 1.6, (i % 2) * 3.0), Vector3(13, 8 + (3 - absi(i - 3)) * 2, 11))
		return g.malha())
	for i in 9:
		var a := i * 2.4
		var m := desenha(n, Vector3(cos(a) * (34 + i * 9), 318 + (i % 3) * 16, sin(a) * (34 + i * 9)))
		m.visibility_range_end = 0.0
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _desenho_foguete() -> Mesh:
	return Fabrica.malha("foguetao", func():
		var v := Color("e5322d")
		var f := Forma.new().tubo(Color("f7f7f2"), Vector3.ZERO, 0.75, 0.75, 3.4).tubo(v, Vector3(0, 2.5, 0), 0.75, 0.05, 1.6).tubo(Color("2457c5"), Vector3(0, 0.6, 0), 0.78, 0.78, 0.3).tubo(Color("1d2b45"), Vector3(0, -1.9, 0), 0.65, 0.45, 0.5)
		for i in 3:
			f.caixa(v, Vector3(cos(i * TAU / 3) * 0.95, -1.3, sin(i * TAU / 3) * 0.95), Vector3(0.9, 1.3, 0.15), Vector3(0, -i * TAU / 3, 0))
		return f.malha())


func _physics_process(delta: float) -> void:
	_livre = maxf(_livre - delta, 0.0)
	if not _indo and not na_lua and not acordada():
		return
	_tempo += delta
	if na_lua:
		_passeia(delta)
		return
	if _indo:
		_foguete.global_position = alvo.global_position
		_foguete.rotation.y = alvo.rotation.y
		maximo = maxf(maximo, onde().y)
		return
	var p := onde()
	if alvo.explodido or Vector2(p.x, p.z).length() > RAIO - 1.0 or p.y > 5.0:
		return
	if _livre > 0.0:
		_livre = maxf(_livre, 0.5)  # acabou de descer: só sobe de novo depois de sair de cima
	else:
		_decola()


func _decola() -> void:
	_indo = true
	viagens += 1
	var v := alvo
	v.explodido = true
	v.velocity = Vector3.ZERO
	v.turbo = 0.0
	v.afasta = 1.9
	_foguete.visible = true
	_paraquedas.visible = false
	_foguete.get_child(0).visible = true
	_foguete.get_child(1).visible = true
	Som.toca("nota", v.global_position, 2.0, 0.75)
	var base := to_global(Vector3(0, 1.0, 0))
	var g := v.rotation.y
	var giro := global_rotation.y + angle_difference(global_rotation.y, g)
	var t := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	t.tween_property(v, "global_position", base, 0.6)
	# vira para a Lua antes de subir
	t.parallel().tween_property(v, "rotation:y", giro + angle_difference(giro, global_rotation.y), 1.2)
	t.tween_callback(func():
		_motor.pitch_scale = 1.0
		_motor.volume_db = -5.0
		_motor.play()
		Efeitos.fumaca(v.global_position, Color.WHITE, 9.0))
	for i in 10:
		t.tween_callback(func(): Efeitos.fumaca(v.global_position + Vector3.DOWN * 3, Color("ffd9a0") if i % 2 else Color.WHITE, 5.0))
		var a := ALTO * smoothstep(0.0, 1.0, (i + 1) / 10.0)
		t.tween_property(v, "global_position:y", base.y + a, 0.85)
	t.tween_callback(func():
		Som.toca("palmas", v.global_position, 2.0)
		Som.toca("risada", v.global_position)
		Efeitos.estrelas(v.global_position, 60)
		for k in 2:
			_foguete.get_child(k).visible = false)
	# passa por cima da beirada e pousa no meio da Lua; o motor só cala na chegada
	t.tween_callback(func(): create_tween().tween_property(_motor, "pitch_scale", 0.6, 3.0))
	t.tween_property(v, "global_position", to_global(CHAO + Vector3(0, 14, 25)), 1.6).set_trans(Tween.TRANS_SINE)
	t.tween_property(v, "global_position", to_global(CHAO + Vector3(0, 1.2, 25)), 1.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	t.tween_callback(func():
		_indo = false
		na_lua = true
		_motor.stop()
		_foguete.visible = false
		v.afasta = 1.4
		v._solta_no_lugar()
		Som.toca("risada", v.global_position, 3.0)
		Efeitos.confete(v.global_position + Vector3.UP * 3, 90, 13.0))


## Solto na Lua: pulos altos e lentos, crateras que jogam para cima e estrelas para pegar.
func _passeia(delta: float) -> void:
	if _quem != alvo:
		_deixa_leve(false)
		_quem = alvo
		_deixa_leve(true)
	var p := to_local(alvo.global_position) - CHAO
	var longe := Vector2(p.x, p.z).length()
	# voltou para a rua depois de uma batida: a visita acabou
	if p.y < -120.0:
		_acaba()
		return
	if alvo.explodido:
		return
	var outro: String = get_parent().get_node("Guia").destino
	if p.y < -9.0 or longe > LARGO + 9.0 or Vector2(p.x - SAIDA.x, p.z - SAIDA.z).length() < 4.0 and p.y < 6.0 or outro not in ["", "Lua"]:
		_desce()
		return
	# na beirada, a frente vira sozinha para o meio
	if longe > LARGO - 16.0:
		var frente := global_basis.inverse() * -alvo.global_basis.z
		var giro := angle_difference(atan2(-frente.x, -frente.z), atan2(p.x, p.z))
		if absf(giro) > 0.9:
			alvo.rotation.y += clampf(giro, -1.0, 1.0) * 3.2 * delta
		# no meio de um pulo as rodas não seguram: o embalo para fora acaba antes da borda
		var r := global_basis * Vector3(p.x, 0, p.z) / longe
		var sobra := alvo.velocity.dot(r) - maxf(LARGO - 2.0 - longe, 0.0) * 2.0
		if sobra > 0.0:
			alvo.velocity -= r * sobra
	_livre = maxf(_livre - delta, 0.0)
	for c: Vector3 in CRATERAS:
		if _livre <= 0.0 and p.y < 2.6 and Vector2(p.x - c.x, p.z - c.z).length() < 4.0:
			_livre = 1.0
			pulos += 1
			alvo.empurra(Vector3.UP * 17.0)
			Som.toca("mola", alvo.global_position, 4.0, 0.7)
			Efeitos.fumaca(alvo.global_position + Vector3.DOWN, Color("fff3c4"), 5.0)
	for i in _estrelas.size():
		var e := _estrelas[i]
		e.rotation.y = _tempo * 2.0 + i
		if e in juntas:
			var a := _tempo * 2.5 + juntas.find(e) * TAU / _estrelas.size()
			e.global_position = alvo.global_position + Vector3(cos(a) * 2.8, 1.8 + sin(_tempo * 4.0 + i) * 0.2, sin(a) * 2.8)
		elif _festa <= 0.0 and e.global_position.distance_to(alvo.global_position) < 3.5 + alvo.alcance:
			juntas.append(e)
			e.scale = Vector3.ONE * 0.35
			pegou += 1
			Som.toca("nota", e.global_position, 2.0, 0.8 + juntas.size() * 0.12)
			Efeitos.estrelas(e.global_position, 40)
			if juntas.size() == _estrelas.size():
				_faz_festa()
	_festa = maxf(_festa - delta, 0.0)
	_lua.rotation.z = sin(_tempo * 5.0) * 0.18 if _festa > 0.0 else 0.0
	var livres := _estrelas.filter(func(e): return e not in juntas)
	_seta.visible = not livres.is_empty() and _festa <= 0.0
	if _seta.visible:
		var eu := alvo.global_position
		livres.sort_custom(func(a, b): return a.global_position.distance_squared_to(eu) < b.global_position.distance_squared_to(eu))
		_seta.position = livres[0].position + Vector3.UP * (4.2 + absf(sin(_tempo * 5.0)) * 1.2)
	for i in _ets.size():
		_ets[i].position.y = CHAO.y + absf(sin(_tempo * 2.4 + i)) * 1.6
		_ets[i].rotation.y = atan2(_ets[i].position.x - CHAO.x - p.x, _ets[i].position.z - CHAO.z - p.z)


func _faz_festa() -> void:
	festas += 1
	_festa = 7.0
	Som.toca("palmas", alvo.global_position, 4.0)
	Som.toca("risada", alvo.global_position, 2.0)
	for k in 4:
		get_tree().create_timer(k * 0.9).timeout.connect(func():
			Efeitos.confete(alvo.global_position + Vector3(randf_range(-8, 8), 7, randf_range(-8, 8)), 90, 15.0)
			Som.toca("pop", alvo.global_position))
	get_tree().create_timer(6.5).timeout.connect(_solta_estrelas)


func _solta_estrelas() -> void:
	juntas.clear()
	for i in _estrelas.size():
		_estrelas[i].position = _ceu[i]
		_estrelas[i].scale = Vector3.ONE


func _deixa_leve(sim: bool) -> void:
	if _quem:
		_quem.leve = 0.22 if sim else 1.0
		_quem.afasta = 1.4 if sim else 1.0


func _acaba() -> void:
	na_lua = false
	_solta_estrelas()
	_seta.visible = false
	_deixa_leve(false)
	_quem = null
	_livre = 4.0


func _desce() -> void:
	_acaba()
	_indo = true
	var v := alvo
	v.explodido = true
	v.velocity = Vector3.ZERO
	v.turbo = 0.0
	v.afasta = 1.9
	_foguete.visible = true
	for k in 2:
		_foguete.get_child(k).visible = false
	_paraquedas.visible = true
	Som.toca("mola", v.global_position, 2.0)
	var casa := to_global(Vector3(0, 1.4, 0))
	# primeiro sai de lado, para não atravessar o chão da Lua
	var p := to_local(v.global_position) - CHAO
	var fora := Vector2(p.x, p.z).normalized() * (LARGO + 8.0)
	var beira := to_global(CHAO + Vector3(fora.x, 3.0 if p.y > -3.0 else p.y, fora.y))
	var t := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	t.tween_property(v, "global_position", beira, 1.0).set_trans(Tween.TRANS_SINE)
	t.tween_property(v, "global_position:y", to_global(CHAO).y - 20.0, 1.0)
	t.tween_property(v, "global_position", casa, 8.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	t.tween_callback(func():
		_indo = false
		_livre = 4.0
		voltou += 1
		_foguete.visible = false
		v.rodopio = 0.0
		v.afasta = 1.0
		v._solta_no_lugar()
		Som.toca("plop", v.global_position)
		Efeitos.confete(v.global_position + Vector3.UP * 3, 90, 13.0))


## O chão da Lua, com crateras de mola, estrelas, ETs e a placa do paraquedas para descer.
func _monta_chao() -> void:
	# mais escuro do que parece: lá em cima nada faz sombra, e a cor clara estourava em branco
	var c := Color("b9a673")
	var s := Color("8d7a4c")
	var f := Forma.new().tubo(c, CHAO + Vector3(0, -3, 0), LARGO - 9.0, LARGO, 6.0).tubo(s, CHAO + Vector3(0, -11, 0), LARGO * 0.35, LARGO - 9.0, 10.0)
	for k: Vector3 in CRATERAS:
		f.anel(s, CHAO + k, 3.6, 5.4, 0.45).tubo(Color("b79cf2"), CHAO + k + Vector3.UP * 0.06, 3.7, 3.7, 0.1)
	for i in 14:
		var a := i * 2.4
		f.tubo(s, CHAO + Vector3(cos(a), 0, sin(a)) * (16.0 + i * 3.3) + Vector3.UP * 0.02, 1.4 + i % 3, 1.4 + i % 3, 0.06)
	f.tubo(Color("2fb5ff"), CHAO + SAIDA + Vector3.UP * 0.06, 4.0, 4.0, 0.12).anel(Color("e5322d"), CHAO + SAIDA + Vector3.UP * 0.1, 3.7, 4.4, 0.4)
	var g := desenha(f.malha())
	# chão liso e enorme: com o brilho do plástico, o sol virava um clarão branco
	var fosco := Forma.TINTA.duplicate() as ShaderMaterial
	fosco.set_shader_parameter("aspereza", 1.0)
	fosco.set_shader_parameter("reflexo", 0.0)
	g.material_override = fosco
	g.visibility_range_end = 0.0
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# o paraquedas em cima da placa mostra para que ela serve
	desenha(_paraquedas.mesh, CHAO + SAIDA + Vector3.UP * 2.0).scale = Vector3.ONE * 0.9
	var corpo := StaticBody3D.new()
	var b := CylinderShape3D.new()
	b.radius = LARGO
	b.height = 6.0
	var n := CollisionShape3D.new()
	n.shape = b
	n.position = CHAO + Vector3.DOWN * 3.0
	corpo.add_child(n)
	add_child(corpo)
	var estrela := Fabrica.malha("lua_estrela", func():
		var e := Forma.new().bola(Color("ffe14a"), Vector3.ZERO, Vector3(1.9, 1.9, 1.0))
		for i in 5:
			var a := i * TAU / 5 + PI / 2
			e.tubo(Color("ffe14a"), Vector3(cos(a), sin(a), 0) * 1.3, 0.7, 0.0, 1.6, Vector3(0, 0, a - PI / 2))
		return e.malha())
	for k: Vector3 in CRATERAS:
		_estrelas.append(desenha(estrela, CHAO + k + Vector3.UP * 12.0))
	for k in [Vector3(-14, 2.5, 8), Vector3(14, 2.5, 8), Vector3(0, 2.5, -6)]:
		_estrelas.append(desenha(estrela, CHAO + k))
	for e in _estrelas:
		_ceu.append(e.position)
	_seta = desenha(Fabrica.malha("casinha_seta", Bichinhos.desenho_seta))
	_seta.visible = false
	_motor.stream = Som.sem_fim("foguete1")
	_motor.volume_db = -5.0
	add_child(_motor)
	var et := Fabrica.malha("lua_et", func():
		var v := Color("5fd35a")
		var e := Color("1d2b45")
		var m := Forma.new().bola(v, Vector3(0, 0.9, 0), Vector3(1.3, 1.7, 1.1)).bola(v, Vector3(0, 2.3, 0), Vector3(1.9, 1.5, 1.4)).bola(Color("ff6f8a"), Vector3(0, 1.95, -0.66), Vector3(0.6, 0.25, 0.15))
		for l in [-1.0, 1.0]:
			m.bola(Color.WHITE, Vector3(0.42 * l, 2.4, -0.58), Vector3(0.6, 0.7, 0.3)).bola(e, Vector3(0.42 * l, 2.4, -0.73), Vector3(0.3, 0.4, 0.15))
			m.tubo(v, Vector3(0.45 * l, 3.2, 0), 0.07, 0.07, 0.8, Vector3(0, 0, -0.3 * l)).bola(Color("ffe14a"), Vector3(0.57 * l, 3.6, 0), Vector3.ONE * 0.35).tubo(v, Vector3(0.95 * l, 1.5, 0), 0.14, 0.14, 1.1, Vector3(0, 0, -0.9 * l))
		return m.malha())
	for k in [Vector3(-20, 0, -24), Vector3(24, 0, -18), Vector3(-30, 0, 20)]:
		var m := desenha(et, CHAO + k)
		m.scale = Vector3.ONE * 1.6
		_ets.append(m)
