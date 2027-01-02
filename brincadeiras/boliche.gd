class_name Boliche
extends Brincadeira
# Dez pinos gigantes na avenida. O veículo é a bola. Caiu, levanta sozinho.

const MONTA_DE_NOVO := 5.0

var pinos: Array[Objeto] = []
var derrubou := 0
var strikes := 0
var _casa: Array[Transform3D] = []
var _caiu := 0.0


func monta() -> void:
	for fila in 4:
		for i in fila + 1:
			var p := Objeto.new()
			p.som = "caixa"
			p.pulo = 7.0
			p.leva = 0.75
			p.mass = 1.5
			p.desenha(Fabrica.malha("pino", func():
				var b := Color("fbfbf5")
				return Forma.new().tubo(b, Vector3(0, -1.2, 0), 0.42, 0.68, 0.9).bola(b, Vector3(0, -0.5, 0), Vector3(1.4, 1.7, 1.4)).tubo(b, Vector3(0, 0.45, 0), 0.55, 0.28, 0.9)\
					.bola(b, Vector3(0, 1.15, 0), Vector3(0.85, 1.0, 0.85)).tubo(Color("e5322d"), Vector3(0, 0.55, 0), 0.47, 0.4, 0.16).tubo(Color("e5322d"), Vector3(0, 0.8, 0), 0.38, 0.35, 0.14)\
					.bola(Color("1d2b45"), Vector3(-0.4, 1.3, -0.18), Vector3(0.2, 0.3, 0.22)).bola(Color("1d2b45"), Vector3(-0.4, 1.3, 0.18), Vector3(0.2, 0.3, 0.22)).bola(Color("c0392b"), Vector3(-0.42, 1.0, 0), Vector3(0.16, 0.22, 0.24))\
					.bola(Color("2f7de1"), Vector3(-0.68, -0.4, 0), Vector3(0.2, 0.5, 0.7)).malha()))
			var c := CylinderShape3D.new()
			c.radius = 0.6
			c.height = 3.3
			p.forma(c)
			p.position = Vector3(fila * 2.0, 1.66, (i - fila / 2.0) * 2.3)
			add_child(p)
			pinos.append(p)
			_casa.append(p.transform)
	for p in pinos:
		p.pilha = pinos


func _physics_process(delta: float) -> void:
	if not acordada():
		return
	if _caiu <= 0.0:
		if pinos.any(func(p): return p.mexido > 0.0):
			_caiu = MONTA_DE_NOVO
			Som.toca("grito", global_position, 3.0)
		return
	_caiu -= delta
	# espera o veículo sair de cima
	if _caiu <= 0.0 and onde().length() < 12.0:
		_caiu = 0.5
	if _caiu <= 0.0:
		_levanta()


func _levanta() -> void:
	derrubou = 0
	for i in pinos.size():
		var p := pinos[i]
		derrubou += int(p.transform.basis.y.y < 0.7 or p.position.distance_to(_casa[i].origin) > 1.5)
		p.freeze = true
		p.linear_velocity = Vector3.ZERO
		p.angular_velocity = Vector3.ZERO
		p.mexido = 0.0
		var t := create_tween()
		t.tween_interval(i * 0.06)
		t.tween_property(p, "transform", _casa[i].translated(Vector3.UP * 2.0), 0.5).set_trans(Tween.TRANS_SINE)
		t.tween_property(p, "transform", _casa[i], 0.25).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	if derrubou >= 6:
		strikes += 1
		Som.toca("palmas", global_position, 4.0)
		Efeitos.confete(global_position + Vector3.UP * 6, 100, 14.0)
	else:
		Som.toca("plop", global_position, 2.0)
