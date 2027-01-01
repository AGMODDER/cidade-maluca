class_name Moto
extends Carro
# Moto de brinquedo: fica de pé sozinha, deita na curva e empina. No ar, empinar vira mortal.

const EMPINA := 1.3
const MORTAL := 0.75

var empinando := 0.0
var mortal := 0.0


func _ready() -> void:
	super()
	velocidade = 95.0 * KMH
	velocidade_turbo = 140.0 * KMH
	giro = 1.95
	acelera = 21.0
	_inclina = -0.62
	_raio_roda = 0.5
	_dirigem = 1
	alcance = 1.9
	marcas = [0.0]


func _physics_process(delta: float) -> void:
	super(delta)
	empinando = maxf(empinando - delta, 0.0)
	if explodido:
		empinando = 0.0
		mortal = 0.0
		return
	if controles.pediu_empinar():
		if is_on_floor():
			empinando = EMPINA
			Som.toca("mola", global_position, -2.0)
		elif mortal <= 0.0:
			mortal = MORTAL
			Som.toca("graca", global_position, 2.0)
			Efeitos.estrelas(global_position, 24)


func _process(delta: float) -> void:
	super(delta)
	var corpo: Node3D = $Corpo
	if mortal > 0.0:
		# sempre termina de pé, mesmo se o chão chegar antes
		mortal = maxf(mortal - delta * (3.0 if is_on_floor() else 1.0), 0.0)
		corpo.rotation.x += TAU * (1.0 - mortal / MORTAL)
	elif empinando > 0.0:
		var f := minf(smoothstep(0.0, 0.25, EMPINA - empinando), smoothstep(0.0, 0.3, empinando))
		corpo.rotation.x += 0.75 * f
		corpo.position.y += 0.62 * f  # gira apoiada na roda de trás


func _monta() -> void:
	_rodas.clear()
	var v := cores[0]
	var a := cores[1]
	var am := cores[2]
	var e := Color("1d2b45")
	var b := Color("f7f7f2")
	var f := Forma.new()
	f.bola(v, Vector3(0, 0.22, -0.25), Vector3(0.75, 0.75, 1.5)).bola(v, Vector3(0, 0.3, 0.85), Vector3(0.55, 0.45, 1.3))
	f.caixa(a, Vector3(0, 0.5, 0.45), Vector3(0.5, 0.2, 1.1)).bola(e, Vector3(0, -0.15, 0), Vector3(0.6, 0.6, 1.0))
	f.caixa(am, Vector3(0, 0.62, 1.35), Vector3(0.9, 0.08, 0.35))
	for s in [-1.0, 1.0]:
		f.tubo(e, Vector3(0.24 * s, 0.05, -1.0), 0.06, 0.06, 1.1, Vector3(0.35, 0, 0))
		f.tubo(am, Vector3(0.3 * s, -0.2, 0.9), 0.1, 0.13, 1.1, Vector3(PI / 2, 0, 0))
		f.tubo(e, Vector3(0.42 * s, 0.72, -0.75), 0.06, 0.06, 0.55, Vector3(0, 0, PI / 2)).bola(am, Vector3(0.68 * s, 0.72, -0.75), Vector3(0.2, 0.16, 0.16))
		f.bola(b, Vector3(0.22 * s, 0.48, -0.95), Vector3(0.36, 0.38, 0.28)).bola(e, Vector3(0.22 * s, 0.48, -1.08), Vector3(0.18, 0.21, 0.1))
	f.bola(am, Vector3(0, 0.36, 1.5), Vector3(0.3, 0.2, 0.14))
	var casco := MeshInstance3D.new()
	casco.mesh = f.malha()
	$Corpo.add_child(casco)
	var deitado := Vector3(0, 0, PI / 2)
	var roda := Forma.new().tubo(e, Vector3.ZERO, 0.5, 0.5, 0.3, deitado).tubo(am, Vector3.ZERO, 0.27, 0.27, 0.33, deitado).caixa(b, Vector3.ZERO, Vector3(0.35, 0.1, 0.45)).malha()
	for z in [-1.15, 1.1]:
		var eixo := Node3D.new()
		eixo.position = Vector3(0, -0.3, z)
		$Corpo.add_child(eixo)
		var r := MeshInstance3D.new()
		r.mesh = roda
		eixo.add_child(r)
		_rodas.append(eixo)
	_emblema(Vector3(0, 0.98, 1.3), 0.75)
	_monta_fogo(Vector3(0, 0.1, 1.6))
