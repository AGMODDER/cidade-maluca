class_name Efeitos
extends Node3D
# Explosões e respingos. Efeitos.explode(onde) nunca repete o tipo anterior e limita o fogo a 3 por segundo.

enum {FOGO, CONFETE, ESTRELAS, BLOCOS}
const CLAROES := 3  # por segundo, somando tudo
const FESTA := [Color("ff3b3b"), Color("ffc928"), Color("35b44a"), Color("2f7de1"), Color("ff6fb5"), Color("ff8a1f"), Color("8a4fe0")]
const AGUA := [Color("bfe9ff"), Color("6cc5ff"), Color("ffffff"), Color("3fa4f0")]

static var _eu: Efeitos
static var ultimo := -1
static var _claroes: Array[float] = []
var _fogo := _folha("res://efeitos/fogo.png")
var _fumaca := _folha("res://efeitos/fumaca.png")
var _papel := StandardMaterial3D.new()
var _malhas := {}


func _ready() -> void:
	_eu = self
	_papel.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_papel.vertex_color_use_as_albedo = true
	_papel.vertex_color_is_srgb = true
	_papel.cull_mode = BaseMaterial3D.CULL_DISABLED
	var q := QuadMesh.new()
	q.size = Vector2(0.34, 0.24)
	_malhas.papel = q
	_malhas.estrela = _estrela()
	var b := BoxMesh.new()
	b.size = Vector3(0.45, 0.3, 0.3)
	_malhas.bloco = b
	var g := SphereMesh.new()
	g.radius = 0.16
	g.height = 0.32
	g.radial_segments = 8
	g.rings = 4
	_malhas.gota = g
	for k in ["papel", "estrela", "gota"]:
		_malhas[k].surface_set_material(0, _papel)
	_malhas.bloco.surface_set_material(0, Forma.tinta())
	for par in [["fogo", _fogo], ["fumaca", _fumaca]]:
		var f := QuadMesh.new()
		f.material = par[1]
		_malhas[par[0]] = f


func _folha(arq: String) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = load(arq)
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.particles_anim_h_frames = 4
	m.particles_anim_v_frames = 4
	m.particles_anim_loop = false
	return m


func _estrela() -> ArrayMesh:
	var v := PackedVector3Array()
	for i in 10:
		var a := PI / 2 + i * PI / 5
		var b := PI / 2 + (i + 1) * PI / 5
		var ra := 0.3 if i % 2 == 0 else 0.13
		var rb := 0.13 if i % 2 == 0 else 0.3
		v.append_array([Vector3.ZERO, Vector3(cos(a), sin(a), 0) * ra, Vector3(cos(b), sin(b), 0) * rb])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m


## Verdadeiro se ainda cabe um clarão neste segundo; já conta este.
static func cabe_clarao(agora: float) -> bool:
	_claroes = _claroes.filter(func(t): return agora - t < 1.0)
	if _claroes.size() >= CLAROES:
		return false
	_claroes.append(agora)
	return true


static func explode(onde: Vector3, tam := 1.0) -> void:
	var tipo := ultimo
	while tipo == ultimo:
		tipo = randi() % 4
	if tipo == FOGO and not cabe_clarao(Time.get_ticks_msec() / 1000.0):
		tipo = CONFETE if ultimo != CONFETE else ESTRELAS
	ultimo = tipo
	Som.toca("boom", onde, -3.0)
	if not is_instance_valid(_eu):
		return
	match tipo:
		FOGO:
			_eu._solta("fogo", onde, 5, 0.75, {vel = 3.0 * tam, tam = 5.5 * tam, cresce = true, grav = 1.5, cor = [Color.WHITE]})
			_eu._solta("fumaca", onde, 7, 1.5, {vel = 4.0 * tam, tam = 5.0 * tam, cresce = true, grav = 2.5, cor = [Color(1, 1, 1, 0.8)]})
			_eu._solta("gota", onde, 26, 0.9, {vel = 17.0 * tam, tam = 0.8, grav = -14.0, cor = [Color("ffe14a"), Color("ff8a1f")]})
		CONFETE:
			_eu._solta("fumaca", onde, 6, 1.0, {vel = 5.0 * tam, tam = 4.0 * tam, cresce = true, grav = 1.0, cor = FESTA})
			_eu._solta("papel", onde, 90, 2.2, {vel = 15.0 * tam, tam = 1.2, grav = -6.0, freia = 7.0, gira = 700.0, cor = FESTA})
		ESTRELAS:
			_eu._solta("fumaca", onde, 6, 1.0, {vel = 4.0 * tam, tam = 4.0 * tam, cresce = true, grav = 1.0, cor = [Color("fff3b0"), Color("ffd0ea")]})
			_eu._solta("estrela", onde, 45, 1.7, {vel = 14.0 * tam, tam = 2.0, grav = -5.0, freia = 6.0, gira = 400.0, cor = [Color("ffe14a"), Color("ffc928"), Color("ff6fb5"), Color("7fd8ff")]})
		BLOCOS:
			_eu._solta("fumaca", onde, 6, 1.1, {vel = 5.0 * tam, tam = 4.5 * tam, cresce = true, grav = 1.0, cor = [Color.WHITE]})
			_eu._solta("bloco", onde, 40, 1.8, {vel = 15.0 * tam, tam = 1.3, grav = -18.0, sobe = 6.0, gira = 600.0, cor = FESTA})


## Um de cada tipo, sem som, para preparar o aparelho na abertura.
func mostra_todos(onde: Vector3) -> void:
	for malha: String in _malhas:
		_solta(malha, onde, 8, 1.0, {vel = 2.0, tam = 1.0, grav = 0.0, cor = FESTA})
	_solta("fumaca", onde, 8, 1.0, {vel = 2.0, tam = 1.0, cresce = true, grav = 0.0, gira = 10.0, cor = FESTA})


func limpa() -> void:
	for p in get_children():
		p.queue_free()


## As peças do próprio veículo voando.
static func pecas(onde: Vector3, cores: Array) -> void:
	if is_instance_valid(_eu):
		_eu._solta("bloco", onde, 14, 1.5, {vel = 12.0, tam = 1.1, grav = -18.0, sobe = 6.0, gira = 500.0, cor = cores})


static func confete(onde: Vector3, n := 50, forca := 10.0) -> void:
	if is_instance_valid(_eu):
		_eu._solta("papel", onde, n, 2.2, {vel = forca, tam = 1.2, grav = -5.0, freia = 5.0, gira = 700.0, cor = FESTA})


static func estrelas(onde: Vector3, n := 20) -> void:
	if is_instance_valid(_eu):
		_eu._solta("estrela", onde, n, 1.3, {vel = 8.0, tam = 1.5, grav = -3.0, freia = 5.0, gira = 400.0, cor = FESTA})


static func agua(onde: Vector3, n := 40, forca := 9.0) -> void:
	if is_instance_valid(_eu):
		_eu._solta("gota", onde, n, 1.3, {vel = forca * 0.6, tam = 1.3, grav = -18.0, sobe = forca, cor = AGUA})


static func fumaca(onde: Vector3, cor: Color, tam := 7.0) -> void:
	if is_instance_valid(_eu):
		_eu._solta("fumaca", onde, 12, 2.2, {vel = tam * 0.8, tam = tam, cresce = true, grav = 1.0, freia = 2.0, cor = [cor, cor.lightened(0.3)]})


## Jato de água que fica saindo; quem chama cuida de ligar e de apagar.
static func jato(alto: float, n := 40) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	if is_instance_valid(_eu):
		_eu._ajusta(p, "gota", n, 1.1, {vel = 0.0, tam = 1.2, grav = -20.0, cor = AGUA})
	p.direction = Vector3.UP
	p.spread = 9.0
	p.initial_velocity_min = sqrt(40.0 * alto) * 0.85
	p.initial_velocity_max = sqrt(40.0 * alto)
	p.one_shot = false
	p.explosiveness = 0.0
	p.emitting = false
	return p


func _solta(malha: String, onde: Vector3, n: int, vida: float, c: Dictionary) -> void:
	var p := CPUParticles3D.new()
	_ajusta(p, malha, n, vida, c)
	p.position = onde
	p.finished.connect(p.queue_free)
	add_child(p)
	p.emitting = true


func _ajusta(p: CPUParticles3D, malha: String, n: int, vida: float, c: Dictionary) -> void:
	p.mesh = _malhas[malha]
	p.amount = n
	p.lifetime = vida
	p.one_shot = true
	p.explosiveness = 0.95
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.5
	p.direction = Vector3.UP
	p.spread = 180.0 if not c.has("sobe") else 75.0
	p.initial_velocity_min = c.vel * 0.35 + c.get("sobe", 0.0) * 0.5
	p.initial_velocity_max = c.vel + c.get("sobe", 0.0)
	p.gravity = Vector3(0, c.grav, 0)
	p.damping_min = c.get("freia", 0.0)
	p.damping_max = c.get("freia", 0.0) * 1.5
	p.scale_amount_min = c.tam * 0.65
	p.scale_amount_max = c.tam
	var folha := malha == "fogo" or malha == "fumaca"
	var curva := Curve.new()
	if c.get("cresce", false):
		curva.add_point(Vector2(0, 0.35))
		curva.add_point(Vector2(0.35, 0.9))
		curva.add_point(Vector2(1, 1))
	else:
		curva.add_point(Vector2(0, 1))
		curva.add_point(Vector2(0.75, 1))
		curva.add_point(Vector2(1, 0))
	p.scale_amount_curve = curva
	if folha:
		p.anim_speed_min = 1.0
		p.anim_speed_max = 1.0
		p.angle_min = -180.0 if malha == "fogo" else -25.0
		p.angle_max = 180.0 if malha == "fogo" else 25.0
	elif c.has("gira"):
		p.particle_flag_rotate_y = true
		p.angle_max = 360.0
		p.angular_velocity_min = -c.gira
		p.angular_velocity_max = c.gira
	var g := Gradient.new()
	g.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	g.offsets = range(c.cor.size()).map(func(k): return float(k) / c.cor.size())
	g.colors = c.cor
	p.color_initial_ramp = g
