class_name GiraGira
extends Brincadeira
# Disco que pega o veículo, gira cada vez mais rápido e joga longe, num monte de almofadas. A câmera não gira junto.

const RAIO := 6.0
const GIRA := 3.0  # segundos
const MACIO := Vector3(32, 0, 40)

var jogou := 0
var caiu := 0
var _disco: Node3D
var _girando := 0.0
var _livre := 0.0
var _vel := 0.6
var _almofadas: MeshInstance3D


func monta() -> void:
	var f := Forma.new().tubo(Color("1d2b45"), Vector3(0, 0.1, 0), RAIO + 0.3, RAIO + 0.3, 0.2)
	for i in 12:
		var a := i * TAU / 12
		f.caixa(Efeitos.FESTA[i % 6], Vector3(cos(a), 0, sin(a)) * RAIO * 0.55 + Vector3.UP * 0.24, Vector3(RAIO * 0.85, 0.12, 1.3), Vector3(0, -a, 0))
		f.bola(Color("fff3b0"), Vector3(cos(a) * RAIO, 0.35, sin(a) * RAIO), Vector3.ONE * 0.6)
	_disco = desenha(f.tubo(Color("f7f7f2"), Vector3(0, 0.3, 0), 1.4, 1.2, 0.2).malha())
	var m := Forma.new()
	for i in 16:
		var a := i * 2.4
		var r := sqrt(i / 16.0) * 6.0
		m.bola(Efeitos.FESTA[i % 7].lightened(0.25), Vector3(cos(a) * r, 0.5 + (1.0 - r / 6.0) * 0.8, sin(a) * r), Vector3(3.4, 1.5, 3.4))
	_almofadas = desenha(m.malha(), MACIO)


func _physics_process(delta: float) -> void:
	if not acordada():
		return
	_livre = maxf(_livre - delta, 0.0)
	var p := onde()
	if _girando > 0.0:
		_girando -= delta
		_vel = lerpf(0.6, 11.0, pow(1.0 - _girando / GIRA, 2.0))
		alvo.rodopio += _vel * delta
		alvo.global_position = alvo.global_position.lerp(to_global(Vector3(0, 1.4, 0)), 1.0 - exp(-4.0 * delta))
		if _girando <= 0.0:
			_joga()
	else:
		_vel = move_toward(_vel, 0.6, delta * 6.0)
		if not alvo.explodido and _livre <= 0.0 and Vector2(p.x, p.z).length() < RAIO - 1.0 and p.y < 4.0:
			_girando = GIRA
			alvo.explodido = true
			alvo.velocity = Vector3.ZERO
			alvo.turbo = 0.0
			Som.toca("risada", global_position, 3.0)
	_disco.rotation.y += _vel * delta


func _joga() -> void:
	jogou += 1
	_livre = 3.0
	Som.toca("mola", global_position, 3.0)
	var v := alvo
	create_tween().tween_property(v, "rodopio", ceilf(v.rodopio / TAU) * TAU, 0.8)
	var ate := to_global(MACIO)
	v.arremessa(ate + Vector3.UP * 2.0, atan2(global_position.x - ate.x, global_position.z - ate.z), func():
		caiu += 1
		v.rodopio = 0.0
		v.empurra(Vector3.UP * 8.0)
		Som.toca("pum", ate, 3.0)
		Efeitos.confete(ate + Vector3.UP * 2, 70, 11.0)
		var t := create_tween()
		t.tween_property(_almofadas, "scale:y", 0.4, 0.1)
		t.tween_property(_almofadas, "scale:y", 1.0, 0.9).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT))
