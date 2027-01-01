class_name ChuvaMaluca
extends Node3D
# Botão gigante num telhado. Encostou: chove patinho, bola, pipoca ou gelatina, cada vez uma coisa.

const DURA := 9.0
const POR_SEGUNDO := 7.0
const NO_CHAO := 9.0
const COISAS := ["pato", "bola", "pipoca", "gelatina"]

var alvo: Node3D
var chovendo := 0.0
var coisa := -1
var _conta := 0.0
var _tampa: MeshInstance3D


func _ready() -> void:
	var base := MeshInstance3D.new()
	base.mesh = Forma.new().tubo(Color("ffc928"), Vector3(0, 0.5, 0), 5.0, 4.6, 1.0).anel(Color("1d2b45"), Vector3(0, 1.0, 0), 3.5, 4.3, 0.6).malha()
	add_child(base)
	_tampa = MeshInstance3D.new()
	_tampa.mesh = Forma.new().tubo(Color("e5322d"), Vector3(0, 1.4, 0), 3.5, 3.5, 1.6).bola(Color("e5322d"), Vector3(0, 2.2, 0), Vector3(7, 2.4, 7))\
		.bola(Color("ff9a94"), Vector3(-1.2, 3.05, -1.0), Vector3(1.8, 0.5, 1.2)).malha()
	add_child(_tampa)


func _physics_process(delta: float) -> void:
	if alvo == null:
		return
	if chovendo <= 0.0:
		var d := alvo.global_position - global_position
		if Vector2(d.x, d.z).length() < 5.2 and d.y > -1.0 and d.y < 5.5:
			aperta()
		return
	chovendo -= delta
	_conta += delta * POR_SEGUNDO
	while _conta >= 1.0:
		_conta -= 1.0
		_cai()


func aperta() -> void:
	coisa = (coisa + 1 + randi() % 3) % 4 if coisa >= 0 else 0
	chovendo = DURA
	Som.toca("botao", global_position)
	Efeitos.confete(global_position + Vector3.UP * 4, 60, 12.0)
	var t := create_tween()
	t.tween_property(_tampa, "position:y", -1.1, 0.12)
	t.tween_interval(DURA)
	t.tween_property(_tampa, "position:y", 0.0, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _cai() -> void:
	var o := Pingo.new()
	o.monta(COISAS[coisa])
	var r := 6.0 + randf() * 20.0
	var a := randf() * TAU
	# mais coisa à frente de quem joga, onde dá para ver
	var f := -alvo.global_basis.z * 14.0
	o.position = alvo.global_position + f + Vector3(cos(a) * r, 18.0 + randf() * 8.0, sin(a) * r)
	o.rotation = Vector3(randf(), randf(), randf()) * TAU
	add_child(o)
	o.global_position = o.position
	get_tree().create_timer(NO_CHAO).timeout.connect(o.queue_free)


static func desenho(tipo: String) -> Mesh:
	return Fabrica.malha("chuva_" + tipo, Pingo._desenho.bind(tipo))


class Pingo extends Objeto:
	var _tocou := false

	func monta(tipo: String) -> void:
		som = "plop"
		pulo = 9.0
		mass = 0.6
		freeze = false
		gravity_scale = 1.3
		contact_monitor = true
		max_contacts_reported = 1
		body_entered.connect(_no_chao)
		physics_material_override = PhysicsMaterial.new()
		physics_material_override.bounce = {"pato": 0.45, "bola": 0.85, "pipoca": 0.3, "gelatina": 0.7}[tipo]
		desenha(ChuvaMaluca.desenho(tipo))
		var s := SphereShape3D.new()
		s.radius = 0.62
		forma(s)

	func _no_chao(_c: Node) -> void:
		if not _tocou:
			_tocou = true
			Som.toca("plop", global_position, -6.0)

	static func _desenho(tipo: String) -> Mesh:
		var f := Forma.new()
		match tipo:
			"pato":
				var a := Color("ffdc3c")
				f.bola(a, Vector3(0, -0.15, 0), Vector3(1.0, 0.8, 1.35)).bola(a, Vector3(0, 0.45, -0.35), Vector3.ONE * 0.75).bola(a, Vector3(0, 0.1, 0.65), Vector3(0.4, 0.35, 0.4))
				f.bola(Color("ff8a1f"), Vector3(0, 0.38, -0.78), Vector3(0.42, 0.16, 0.34))
				for s in [-1.0, 1.0]:
					f.bola(Color("1d2b45"), Vector3(0.24 * s, 0.58, -0.62), Vector3.ONE * 0.13)
			"bola":
				f.bola(Color("e5322d"), Vector3.ZERO, Vector3.ONE * 1.25)
				f.anel(Color.WHITE, Vector3.ZERO, 0.52, 0.66, 2.0)
			"pipoca":
				for k in 7:
					f.bola(Color("fff6dc") if k % 3 else Color("ffe08a"), Vector3(sin(k * 2.4) * 0.35, cos(k * 1.7) * 0.3, cos(k * 2.4) * 0.35), Vector3.ONE * (0.6 + 0.12 * (k % 3)))
			"gelatina":
				f.tubo(Color("35d06a"), Vector3(0, -0.15, 0), 0.68, 0.45, 0.85).bola(Color("35d06a"), Vector3(0, 0.27, 0), Vector3(0.9, 0.4, 0.9)).bola(Color("e5322d"), Vector3(0, 0.55, 0), Vector3.ONE * 0.3)
		return f.malha()
