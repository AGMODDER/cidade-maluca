class_name CamaElastica
extends Brincadeira
# Entrou, pula cada vez mais alto. Empurrar para o lado faz girar no ar; puxar para trás desce antes.

const RAIO := 7.0
const ALTURAS := [6.0, 12.0, 19.0, 28.0]
const GRAVIDADE := 34.0
const SAIDA := Vector3(26, 1.5, 0)

var voou := 0
var pulos := 0
var _quem: Veiculo
var _pulo := -1  # qual salto está dando; -1 = ninguém na cama
var _t := 0.0
var _livre := 0.0
var _pano: MeshInstance3D


func monta() -> void:
	var f := Forma.new()
	for i in 16:
		var a := i * TAU / 16
		f.bola(Efeitos.FESTA[i % 7], Vector3(cos(a), 0, sin(a)) * RAIO + Vector3.UP * 0.5, Vector3(1.9, 1.0, 1.9))
	for a in [PI / 4, -PI / 4, PI * 0.75, -PI * 0.75]:
		f.tubo(Color("ffc928"), Vector3(cos(a) * RAIO, 3.0, sin(a) * RAIO), 0.18, 0.18, 5.0).bola(Color("e5322d"), Vector3(cos(a) * RAIO, 5.8, sin(a) * RAIO), Vector3.ONE * 0.9)
	desenha(f.malha())
	var p := Forma.new().tubo(Color("2b4fd8"), Vector3(0, 0.35, 0), RAIO - 0.4, RAIO - 0.4, 0.12)
	for i in 3:
		p.tubo([Color("fbfbf5"), Color("2fb5ff"), Color("ffe14a")][i], Vector3(0, 0.42 + i * 0.02, 0), 4.5 - i * 1.5, 4.5 - i * 1.5, 0.04)
	_pano = desenha(p.malha())


func _physics_process(delta: float) -> void:
	_livre = maxf(_livre - delta, 0.0)
	if _pulo >= 0:
		_no_ar(delta)
		return
	if not acordada() or alvo.explodido or _livre > 0.0:
		return
	var p := onde()
	if Vector2(p.x, p.z).length() < RAIO - 1.5 and p.y < 5.0:
		_quem = alvo
		_quem.explodido = true
		_quem.velocity = Vector3.ZERO
		_quem.turbo = 0.0
		_quem.afasta = 1.5
		_pulo = 0
		_bate()


func _bate() -> void:
	_t = 0.0
	pulos += 1
	Som.toca("mola", global_position, 4.0, 0.8 + _pulo * 0.14)
	Efeitos.estrelas(global_position + Vector3.UP, 12 + _pulo * 10)
	var t := create_tween()
	t.tween_property(_pano, "position:y", -0.3, 0.06)
	t.tween_property(_pano, "position:y", 0.0, 0.5).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


func _no_ar(delta: float) -> void:
	_t += delta
	var v0 := sqrt(2.0 * GRAVIDADE * ALTURAS[_pulo])
	var dura := 2.0 * v0 / GRAVIDADE
	var d := _quem.controles.direcao
	var centro := to_global(Vector3(0, 1.5 + maxf(v0 * _t - GRAVIDADE * _t * _t / 2.0, 0.0), 0))
	var x := lerpf(_quem.global_position.x, centro.x, 1.0 - exp(-6.0 * delta))
	var z := lerpf(_quem.global_position.z, centro.z, 1.0 - exp(-6.0 * delta))
	_quem.global_position = Vector3(x, centro.y, z)
	# um rodopio inteiro nos dois saltos altos, e mais quanto ele quiser
	_quem.rodopio -= (d.x * 7.0 + (TAU / dura if _pulo >= 2 else 0.0)) * delta
	if _t < dura:
		return
	_pulo += 1
	if _pulo < ALTURAS.size() and d.y > -0.5:
		if _pulo == ALTURAS.size() - 1:
			Som.toca("risada", global_position, 3.0)
		_bate()
		return
	voou += int(_pulo == ALTURAS.size())
	_pulo = -1
	_livre = 3.0
	var v := _quem
	v.afasta = 1.0
	create_tween().tween_property(v, "rodopio", roundf(v.rodopio / TAU) * TAU, 0.6)
	Som.toca("mola", global_position, 4.0, 1.4)
	v.arremessa(to_global(SAIDA), global_rotation.y - PI / 2, func():
		v.rodopio = 0.0
		Som.toca("graca", v.global_position, 3.0)
		Efeitos.confete(v.global_position + Vector3.UP * 2, 80, 13.0), 5.0)
