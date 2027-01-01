class_name BaloesDoCeu
extends Node3D
# Balões gigantes no alto. Ninguém sabe o que tem dentro: confete, água, fumaça colorida ou som engraçado.

const QUANTOS := 34
const RAIO := 4.5
const VOLTA := 20.0

var alvo: Node3D
var _alt := {}
var _area: Rect2
var _antes := Vector3.ZERO
var _tempo := 0.0
var _ultima := -1


func prepara(alturas: Dictionary, area: Rect2, inicio: Vector3, frente: Vector3) -> void:
	_alt = alturas
	_area = area.grow(-120.0)
	_antes = inicio
	for i in QUANTOS:
		var b := MeshInstance3D.new()
		var cor: Color = Efeitos.FESTA[i % Efeitos.FESTA.size()]
		b.mesh = Fabrica.malha("gigante" + cor.to_html(), _desenho.bind(cor))
		b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		b.set_meta("fase", randf() * TAU)
		add_child(b)
		# os primeiros ficam à vista de quem acabou de chegar, cada um mais alto
		b.position = inicio + frente * (85.0 + i * 22.0) + Vector3.UP * (18.0 + i * 17.0) + frente.cross(Vector3.UP) * ((i % 3) - 1) * 5.0 if i < 5 else _sorteia()


func _desenho(cor: Color) -> Mesh:
	var f := Forma.new().bola(cor, Vector3.ZERO, Vector3(8.2, 9.4, 8.2)).tubo(cor.darkened(0.15), Vector3(0, -4.9, 0), 0.8, 0.3, 0.9)
	# carinha alegre dos dois lados
	for l in [-1.0, 1.0]:
		for s in [-1.0, 1.0]:
			f.bola(Color.WHITE, Vector3(1.3 * s, 0.9, 3.85 * l), Vector3(1.5, 1.9, 0.7)).bola(Color("1d2b45"), Vector3(1.25 * s, 0.8, 4.15 * l), Vector3(0.75, 1.0, 0.4))
		for k in 7:
			var a := PI + PI * (k + 0.5) / 7.0
			f.bola(Color("1d2b45"), Vector3(cos(a) * 1.6, -0.9 + sin(a) * 1.0, 3.93 * l), Vector3(0.6, 0.45, 0.4))
	return f.malha()


func _sorteia() -> Vector3:
	for tenta in 40:
		var p := Vector2(randf_range(_area.position.x, _area.end.x), randf_range(_area.position.y, _area.end.y))
		if alvo and p.distance_to(Vector2(alvo.global_position.x, alvo.global_position.z)) < 170.0:
			continue
		var alto := 10.0
		for dx in range(-2, 3):
			for dz in range(-2, 3):
				alto = maxf(alto, _alt.get("%d,%d" % [floori(p.x / 8) + dx, floori(p.y / 8) + dz], 10.0))
		if alto < 260.0:
			return Vector3(p.x, randf_range(alto + 14.0, 295.0), p.y)
	return Vector3(0, 290, 0)


func _physics_process(delta: float) -> void:
	_tempo += delta
	if alvo == null:
		return
	var p := alvo.global_position
	for b: MeshInstance3D in get_children():
		if not b.visible:
			continue
		b.rotation.y = sin(_tempo * 0.5 + b.get_meta("fase")) * 0.6
		b.rotation.z = sin(_tempo * 0.9 + b.get_meta("fase")) * 0.06
		# o caminho todo desde o passo anterior, para não passar por dentro em alta velocidade
		if Geometry3D.get_closest_point_to_segment(b.position, _antes, p).distance_to(b.position) < RAIO + 0.9:
			_estoura(b)
	_antes = p


func _estoura(b: MeshInstance3D) -> void:
	b.visible = false
	var onde := b.position
	Som.toca("pop", onde, 3.0)
	var s := _ultima
	while s == _ultima:
		s = randi() % 4
	_ultima = s
	match s:
		0: Efeitos.confete(onde, 130, 16.0)
		1:
			Som.toca("agua", onde)
			Efeitos.agua(onde, 130, 11.0)
		2: Efeitos.fumaca(onde, Efeitos.FESTA.pick_random(), 9.0)
		3:
			Som.toca("graca", onde, 3.0)
			Efeitos.estrelas(onde, 50)
	await get_tree().create_timer(VOLTA).timeout
	b.position = _sorteia()
	b.visible = true
