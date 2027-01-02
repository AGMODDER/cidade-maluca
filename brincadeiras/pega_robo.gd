class_name PegaRobo
extends Brincadeira
# Robôs de brinquedo passeando na avenida. Segurou o botão, a mira é sozinha. Desviam um pouco e viram confete.

const QUANTOS := 7
const VOLTA := 3.0
const VIDAS := 6

var pegos := 0
var robos: Array[Alvo] = []
var grande: Alvo  # o robozão: cada acerto solta um robozinho, e no fim ele vira festa
var _bateu := 0.0


func monta() -> void:
	for i in QUANTOS:
		var r := Alvo.new()
		var cor: Color = Efeitos.FESTA[i]
		r.add_child(_robo(cor, i >= 5))
		r.set_meta("y", 0.0 if i < 5 else 5.0 + i)
		r.set_meta("ate", _lugar())
		r.position = _lugar() + Vector3.UP * r.get_meta("y")
		r.acertado.connect(_pegou.bind(r, cor))
		add_child(r)
		robos.append(r)


	grande = Alvo.new()
	var m := _robo(Color("8a4fe0"), false)
	m.name = "corpo"
	m.scale = Vector3.ONE * 2.7
	grande.add_child(m)
	grande.set_meta("falta", VIDAS)
	grande.set_meta("volta", 0.0)
	grande.acertado.connect(_acerta_grande)
	add_child(grande)


func _acerta_grande(_nome: String) -> void:
	var falta: int = grande.get_meta("falta") - 1
	grande.set_meta("falta", falta)
	var o := grande.global_position + Vector3.UP * 5.0
	var corpo := grande.get_node("corpo")
	corpo.scale = Vector3(3.2, 2.1, 3.2)
	corpo.create_tween().tween_property(corpo, "scale", Vector3.ONE * (2.0 + 0.7 * falta / VIDAS), 0.5).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	Som.toca("lata", o, 2.0, 0.7)
	Efeitos.estrelas(o, 14)
	for r in robos:
		if r.vivo and not r.has_meta("caindo"):
			# sai um robozinho de cima dele e desce andando
			r.position = grande.position + Vector3.UP * 7.0
			r.set_meta("ate", _lugar())
			break
	if falta > 0:
		return
	pegos += 3
	grande.vivo = false
	grande.visible = false
	grande.set_meta("volta", 9.0)
	Som.toca("palmas", o, 4.0)
	Som.toca("grito", o, 3.0, 0.7)
	for k in 3:
		Efeitos.confete(o + Vector3(0, k * 2, 0), 70, 15.0)


func _anda_grande(delta: float, p: Vector3) -> void:
	_bateu = maxf(_bateu - delta, 0.0)
	if not grande.vivo:
		grande.set_meta("volta", grande.get_meta("volta") - delta)
		if grande.get_meta("volta") <= 0.0 and p.length() > 12.0:
			grande.vivo = true
			grande.visible = true
			grande.set_meta("falta", VIDAS)
			grande.get_node("corpo").scale = Vector3.ONE * 2.7
			Som.toca("boom", grande.global_position, -8.0, 1.5)
		return
	var t := Time.get_ticks_msec() * 0.001
	grande.position = Vector3(12.0 + sin(t * 0.35) * 9.0, absf(sin(t * 2.2)) * 0.35, 0)
	grande.rotation = Vector3(0, atan2(-p.x + grande.position.x, -p.z + grande.position.z), sin(t * 2.2) * 0.08)
	if _bateu <= 0.0 and not alvo.explodido and Vector2(p.x - grande.position.x, p.z - grande.position.z).length() < 2.6 + alvo.alcance and p.y < 9.0:
		_bateu = 0.8
		grande.acertado.emit("")


func _lugar() -> Vector3:
	return Vector3(randf_range(-26, 26), 0, randf_range(-5.5, 5.5))


static func _robo(cor: Color, voa: bool) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = Fabrica.malha("robo%s%s" % [cor.to_html(), voa], func():
		var e := Color("1d2b45")
		var c := Color("d5dbe6")
		var f := Forma.new().caixa(cor, Vector3(0, 1.1, 0), Vector3(1.5, 1.3, 1.1)).caixa(c, Vector3(0, 2.25, 0), Vector3(1.35, 0.95, 1.1)).tubo(e, Vector3(0, 1.8, 0), 0.25, 0.25, 0.2)
		f.tubo(e, Vector3(0, 2.95, 0), 0.05, 0.05, 0.5).bola(Color("ff3b3b"), Vector3(0, 3.25, 0), Vector3.ONE * 0.32).caixa(Color("ffe14a"), Vector3(0, 1.15, 0), Vector3(0.7, 0.5, 1.16))
		for l in [-1.0, 1.0]:
			for z in [-1.0, 1.0]:
				# rosto dos dois lados: dá para ver de onde ele vier
				f.bola(Color.WHITE, Vector3(0.32 * l, 2.35, 0.55 * z), Vector3(0.5, 0.5, 0.25)).bola(e, Vector3(0.32 * l, 2.33, 0.66 * z), Vector3(0.22, 0.26, 0.14))
				f.caixa(e, Vector3(0, 1.98, 0.56 * z), Vector3(0.6, 0.09, 0.06))
				if not voa:
					f.tubo(e, Vector3(0.62 * l, 0.3, 0.38 * z), 0.3, 0.3, 0.3, Vector3(0, 0, PI / 2))
			f.tubo(c, Vector3(0.98 * l, 1.15, 0), 0.13, 0.13, 1.0, Vector3(0, 0, 0.35 * l)).bola(cor, Vector3(1.15 * l, 0.62, 0), Vector3.ONE * 0.4)
			if voa:
				f.tubo(Color("ff8a1f"), Vector3(0.4 * l, 0.1, 0), 0.05, 0.28, 0.8)
		return f.malha())
	m.visibility_range_end = 260.0
	return m


func _physics_process(delta: float) -> void:
	if not acordada():
		return
	var p := onde()
	_anda_grande(delta, p)
	var mira := (global_basis.inverse() * -alvo.global_basis.z)
	for r in robos:
		if not r.vivo:
			continue
		var ate: Vector3 = r.get_meta("ate")
		var v := 4.0
		var d := r.position - p
		# viu o veículo apontando de perto: sai um pouco para o lado, mais devagar do que ele vira
		if d.length() < 28.0 and d.normalized().dot(mira) > 0.9 and not alvo.explodido:
			ate.z = 5.5 * (1.0 if r.position.z > p.z else -1.0)
			v = 5.5
		ate.y = r.get_meta("y") + sin(Time.get_ticks_msec() * 0.003 + r.get_index()) * (0.6 if r.get_meta("y") > 0.0 else 0.0)
		r.position = r.position.move_toward(ate, v * delta)
		if absf(ate.x - r.position.x) > 0.5:
			r.rotation.y = lerp_angle(r.rotation.y, atan2(ate.x - r.position.x, ate.z - r.position.z), 1.0 - exp(-4.0 * delta))
		r.rotation.z = sin(Time.get_ticks_msec() * 0.008 + r.get_index()) * 0.07
		if Vector2(r.position.x - ate.x, r.position.z - ate.z).length() < 0.6:
			r.set_meta("ate", _lugar())
		if not alvo.explodido and d.length() < 1.6 + alvo.alcance * maxf(alvo.tamanho, 1.0):
			r.acertado.emit("")


func _pegou(_nome: String, r: Alvo, cor: Color) -> void:
	pegos += 1
	r.vivo = false
	r.visible = false
	var o := r.global_position + Vector3.UP * 1.2
	Efeitos.confete(o, 90, 13.0)
	Efeitos.pecas(o, [cor, Color("d5dbe6"), Color("ffe14a")])
	Som.toca("pop", o, 2.0)
	Som.toca("graca", o, -2.0)
	var t := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	t.tween_interval(VOLTA)
	t.tween_callback(func():
		r.position = _lugar() + Vector3.UP * 22.0
		r.visible = true)
	# cai do céu e quica
	t.tween_property(r, "position:y", r.get_meta("y"), 0.9).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	t.tween_callback(func(): r.vivo = true)
