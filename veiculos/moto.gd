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
	var casco := MeshInstance3D.new()
	casco.mesh = Forma.new().molde("moto", cores).malha()
	$Corpo.add_child(casco)
	var roda := Forma.new().molde("moto_roda", cores).malha()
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
