class_name Tinta
extends Brincadeira
# Parte do lava-rápido: poças coloridas que pintam o veículo inteiro. As rodas saem pintando a rua; o drone pinga lá de cima.

const DURA := 8.0
const MARCAS := 420  # as mais antigas somem

const CORES := [Color("ff3b6b"), Color("ffc928"), Color("2fb5ff"), Color("3ccf5a"), Color("a05cf0")]

var pintadas := 0
var _marcas := MultiMeshInstance3D.new()
var _ultimo := Vector3.INF


func monta() -> void:
	for i in CORES.size():
		var f := Forma.new()
		for k in 7:
			var a := k * 2.4
			f.tubo(CORES[i], Vector3(cos(a) * 1.1 * (k % 3) * 0.7, 0.03 + k * 0.001, sin(a) * 1.3 * (k % 3) * 0.7), 1.5, 1.4, 0.05)
		desenha(f.malha(), _poca(i))
	var m := MultiMesh.new()
	m.transform_format = MultiMesh.TRANSFORM_3D
	m.use_colors = true
	var disco := CylinderMesh.new()
	disco.top_radius = 0.5
	disco.bottom_radius = 0.5
	disco.height = 0.03
	disco.radial_segments = 10
	disco.rings = 1
	disco.material = Forma.TINTA
	m.mesh = disco
	m.instance_count = MARCAS
	m.visible_instance_count = 0
	_marcas.multimesh = m
	_marcas.top_level = true
	_marcas.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# a tinta vai aonde ele for: sem isto sumiria quando a poça sai da vista
	_marcas.custom_aabb = AABB(Vector3(-1300, 0, -1200), Vector3(2600, 260, 2100))
	add_child(_marcas)
	_marcas.global_transform = Transform3D.IDENTITY


func _poca(i: int) -> Vector3:
	return Vector3(i * 4.8, 0, 2.3 if i % 2 else -2.3)


func _physics_process(_delta: float) -> void:
	if alvo == null:
		return
	if acordada():
		var p := onde()
		for i in CORES.size():
			var q := p - _poca(i)
			if q.y < 4.5 and Vector2(q.x, q.z).length() < 3.0 and (alvo.tinta != CORES[i] or alvo.tinta_tempo < DURA - 0.6):
				alvo.tinta = CORES[i]
				alvo.tinta_tempo = DURA
				alvo.pinta_de(CORES[i])
				Som.toca("plop", alvo.global_position, 2.0)
				Efeitos.fumaca(alvo.global_position + Vector3.DOWN, CORES[i], 2.0)
	if not _assentada or alvo.tinta_tempo <= 0.0 or alvo.explodido:
		return
	var eu := alvo.global_position
	if alvo is Drone:
		if eu.distance_to(_ultimo) > 3.5:
			_ultimo = eu
			var r := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(eu, eu + Vector3.DOWN * 120.0, 1))
			if r:
				_marca(r.position, r.normal, Vector3.ONE * randf_range(1.2, 2.4))
	elif alvo.is_on_floor() and eu.distance_to(_ultimo) > 0.65:
		_ultimo = eu
		for s: float in alvo.marcas:
			var pe: Vector3 = eu + alvo.global_basis.x * s * alvo.tamanho + Vector3.DOWN * alvo._base
			_marca(pe, alvo.get_floor_normal(), Vector3.ONE * 0.9 * alvo.tamanho)


func _marca(p: Vector3, n: Vector3, tam: Vector3) -> void:
	var i := pintadas % MARCAS
	pintadas += 1
	var b := Basis(Quaternion(Vector3.UP, n)) * Basis.from_scale(Vector3(tam.x, 1, tam.z))
	_marcas.multimesh.set_instance_transform(i, Transform3D(b, p + n * (0.03 + (pintadas % 5) * 0.003)))
	_marcas.multimesh.set_instance_color(i, alvo.tinta)
	_marcas.multimesh.visible_instance_count = mini(pintadas, MARCAS)
