class_name Lua
extends Brincadeira
# Plataforma de foguete: sobe acima das nuvens até a Lua sorrindo, flutua, vê a cidade toda e desce de paraquedas.

const ALTO := 430.0
const RAIO := 5.0

var viagens := 0
var maximo := 0.0
var _foguete: Node3D
var _paraquedas: MeshInstance3D
var _lua: MeshInstance3D
var _indo := false
var _livre := 0.0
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
	_lua = desenha(l.malha(), Vector3(0, ALTO - 4.0, -75))
	_lua.visibility_range_end = 0.0
	_lua.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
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
	if not _indo and not acordada():
		return
	_tempo += delta
	if _indo:
		_foguete.global_position = alvo.global_position
		_foguete.rotation.y = alvo.rotation.y
		maximo = maxf(maximo, onde().y)
		return
	var p := onde()
	if not alvo.explodido and _livre <= 0.0 and Vector2(p.x, p.z).length() < RAIO - 1.0 and p.y < 5.0:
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
		Som.toca("foguete", v.global_position, 3.0)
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
	# flutua devagar, olha a Lua e depois a cidade em volta
	t.tween_method(func(k: float):
		v.global_position.y = base.y + ALTO + sin(k * TAU) * 2.5
		v.rodopio = sin(k * TAU) * 0.5
		v.rotation.y = global_rotation.y + smoothstep(0.3, 1.0, k) * TAU, 0.0, 1.0, 11.0)
	t.tween_callback(func():
		_paraquedas.visible = true
		Som.toca("mola", v.global_position, 2.0))
	t.tween_property(v, "global_position:y", base.y + 0.4, 11.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_callback(func():
		_indo = false
		_livre = 4.0
		_foguete.visible = false
		v.rodopio = 0.0
		v.afasta = 1.0
		v._solta_no_lugar()
		Som.toca("plop", v.global_position)
		Efeitos.confete(v.global_position + Vector3.UP * 3, 90, 13.0))
