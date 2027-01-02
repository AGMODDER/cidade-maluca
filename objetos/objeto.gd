class_name Objeto
extends RigidBody3D
# Qualquer coisa da cidade que reage quando o veículo encosta ou quando algo explode perto.
# Fica congelado (e barato) até alguém mexer. Quem cria e recolhe é brincadeiras/lugares.gd.

const CAMADA := 4
var mexido := 0.0  # quando mexeram pela última vez, em segundos; 0 = intacto
var pilha: Array = []  # mexeu em um, todos caem
var som := "caixa"
var pulo := 5.0
var leva := 0.55  # quanto da velocidade do veículo passa para ele


func _init() -> void:
	freeze = true
	collision_layer = CAMADA
	collision_mask = 1 | CAMADA


func desenha(m: Mesh, onde := Vector3.ZERO) -> MeshInstance3D:
	var i := MeshInstance3D.new()
	i.mesh = m
	i.position = onde
	i.visibility_range_end = 170.0
	add_child(i)
	return i


func forma(f: Shape3D, onde := Vector3.ZERO) -> void:
	var c := CollisionShape3D.new()
	c.shape = f
	c.position = onde
	add_child(c)


func marca() -> void:
	mexido = Time.get_ticks_msec() / 1000.0


func acorda() -> void:
	marca()
	for o in pilha:
		if is_instance_valid(o) and o.freeze:
			o.marca()
			o.freeze = false
	freeze = false


## O veículo encostou, com velocidade v.
func bate(v: Vector3, _quem: Node3D) -> void:
	acorda()
	var lado := Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * (1.0 + v.length() * 0.12)
	linear_velocity = (v * leva).limit_length(24.0) + lado + Vector3.UP * (pulo * 0.5 + minf(v.length() * 0.2, pulo))
	angular_velocity = Vector3(randf_range(-9, 9), randf_range(-9, 9), randf_range(-9, 9))
	Som.toca(som, global_position)


## Trânsito e rivais também derrubam o que está na frente, mesmo o que já caiu. `v` é o veículo dele, que sabe procurar.
static func atropela(v: Veiculo, onde: Vector3, rapidez: Vector3) -> void:
	for o in v._procura(onde, 1.6, CAMADA, 8):
		if o is Objeto and o is not Transito.Npc and o is not Fabrica.Vento and Time.get_ticks_msec() / 1000.0 - o.mexido > (0.7 if o.mexido else -1.0):
			o.bate(rapidez, null)


## Algo explodiu em `de`.
func bum(de: Vector3, forca: float) -> void:
	var d := global_position - de
	bate(d.normalized() * forca / (1.0 + d.length() * 0.08), null)
