extends SceneTree
# A tela vai de 16:10 (tablet) a 19,5:9 (celular): a foto é larga, e o que importa fica no meio, na parte 16:10.
# Fotografa as 4 opções de capa dentro da própria cidade, em saida/capas/, e o ícone.
#   Godot... --path . --resolution 1760x800 --script ferramentas/capa.gd
var jogo: Node
var cam := Camera3D.new()
var palco: Node3D
var folha := CanvasLayer.new()


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute("res://saida/capas")
	jogo = load("res://principal.tscn").instantiate()
	root.add_child(jogo)
	root.add_child(folha)
	await process_frame
	jogo.heroi("")
	while not jogo.get_node("Cidade").pronta():
		await physics_frame
	for i in 90:
		await physics_frame
	jogo.get_node("Tela").visible = false
	jogo.get_node("Drone").visible = false
	jogo.get_node("Drone").set_physics_process(false)
	jogo.get_node("Transito").visible = false
	jogo.get_node("Baloes").visible = false
	jogo.add_child(cam)
	cam.current = true
	cam.far = 4000
	cam.fov = 52
	await _explosao()
	await _faixas()
	await _herois()
	await _alto()
	await _icone()
	quit()


func _palco() -> void:
	Efeitos._eu.limpa()
	if palco:
		palco.queue_free()
	palco = Node3D.new()
	jogo.add_child(palco)
	for f in folha.get_children():
		f.queue_free()


func _veiculo(tipo: String, heroi: String, p: Vector3, giro: Vector3, tam: float) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = Forma.modelo(tipo, heroi)
	m.scale = Vector3.ONE * tam
	palco.add_child(m)
	m.transform = cam.transform * Transform3D(Basis.from_euler(giro) * Basis.from_scale(Vector3.ONE * tam), p)
	return m


func _titulo(y := 0.03, tam := 185) -> void:
	for k in 2:
		var l := Label.new()
		l.text = ["CIDADE", "MALUCA"][k]
		var s := LabelSettings.new()
		s.font = load("res://capa/LilitaOne.ttf")
		s.font_size = int(tam * root.get_visible_rect().size.y / 1200.0)
		s.font_color = [Color.WHITE, Color("ffd92e")][k]
		s.outline_size = int(s.font_size * 0.22)
		s.outline_color = Color("1d2b45")
		s.shadow_color = Color("1d2b45")
		s.shadow_offset = Vector2(0, s.font_size * 0.07)
		s.shadow_size = s.outline_size
		l.label_settings = s
		folha.add_child(l)
		l.reset_size()
		var t := root.get_visible_rect().size
		l.position = Vector2((t.x - l.size.x) / 2.0, t.y * y + k * s.font_size * 0.93)
		l.pivot_offset = l.size / 2.0
		l.rotation = [-0.035, 0.025][k]


func _bate(nome: String, n := 4) -> void:
	for i in n:
		await process_frame
	root.get_texture().get_image().save_png("res://saida/capas/%s.png" % nome)


func _explosao() -> void:
	_palco()
	cam.look_at_from_position(Vector3(-490, 34, -174), Vector3(-628, 42, -128))
	_titulo()
	_veiculo("drone", "", Vector3(0, -0.55, -9.2), Vector3(0.35, PI + 0.25, 0.15), 1.9)
	_veiculo("carro", "", Vector3(-4.1, -2.2, -11.5), Vector3(0.3, PI - 0.6, 0.25), 1.5)
	_veiculo("moto", "", Vector3(4.1, -2.2, -11.3), Vector3(0.45, PI + 0.65, -0.3), 1.7)
	var o := cam.transform * Vector3(0, -1.2, -17)
	for i in 5:
		Efeitos.confete(o, 150, 22.0)
	for i in 3:
		var q := MeshInstance3D.new()
		q.mesh = _estouro([Color("ff5a1f"), Color("ff9a1f"), Color("ffe14a")][i])
		palco.add_child(q)
		q.transform = cam.transform * Transform3D(Basis(Vector3.BACK, i * 0.2) * Basis.from_scale(Vector3.ONE * (11.0 - i * 2.8)), Vector3(0, -1.0, -20 + i * 0.5))
	Efeitos.estrelas(o, 90)
	await _bate("1_explosao", 24)


func _faixas() -> void:
	_palco()
	var t := root.get_visible_rect().size
	var fundo := CanvasLayer.new()
	palco.add_child(fundo)
	# as faixas ficam atrás: grandes placas de cor na frente da câmera
	for i in 3:
		var q := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3(11, 40, 0.2)
		var c := StandardMaterial3D.new()
		c.albedo_color = [Color("2fb5ff"), Color("ffc928"), Color("ff5a4a")][i]
		c.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		b.material = c
		q.mesh = b
		palco.add_child(q)
		q.transform = cam.transform * Transform3D(Basis(Vector3.BACK, -0.2), Vector3((i - 1) * 11.0, 0, -22))
	_titulo()
	_veiculo("drone", "", Vector3(-5.0, -1.2, -11.5), Vector3(0.4, PI + 0.3, 0.1), 2.0)
	_veiculo("carro", "", Vector3(0, -1.9, -10), Vector3(0.35, PI - 0.5, 0.0), 1.45)
	_veiculo("moto", "", Vector3(5.0, -1.7, -12), Vector3(0.3, PI + 0.6, -0.1), 1.9)
	await _bate("2_faixas")


func _herois() -> void:
	_palco()
	_titulo()
	_veiculo("drone", "aranha", Vector3(0, -0.55, -9.2), Vector3(0.35, PI + 0.2, 0.1), 1.9)
	_veiculo("carro", "hulk", Vector3(-4.1, -2.2, -11.5), Vector3(0.3, PI - 0.6, 0.1), 1.5)
	_veiculo("moto", "batman", Vector3(4.1, -2.2, -11.3), Vector3(0.3, PI + 0.65, -0.12), 1.7)
	Efeitos.estrelas(cam.transform * Vector3(0, -1, -16), 120)
	await _bate("3_herois", 24)


func _alto() -> void:
	_palco()
	cam.look_at_from_position(Vector3(-440, 190, -120), Vector3(-600, 20, -170))
	_titulo()
	_veiculo("drone", "", Vector3(0, -1.3, -9), Vector3(0.75, PI + 0.3, 0.1), 2.6)
	_veiculo("carro", "", Vector3(-7.5, -4.2, -16), Vector3(0.7, PI - 0.7, 0.0), 1.2)
	_veiculo("moto", "", Vector3(7.5, -4.2, -16), Vector3(0.7, PI + 0.7, 0.0), 1.4)
	await _bate("4_alto")


func _icone() -> void:
	_palco()
	cam.look_at_from_position(Vector3(-490, 34, -174), Vector3(-628, 42, -128))
	cam.fov = 40
	for i in 24:
		# raios de sol atrás
		var q := MeshInstance3D.new()
		q.mesh = Fabrica.malha("raio_icone%d" % (i % 2), func():
			return Forma.new().tubo([Color("ffc928"), Color("ff8a1f")][i % 2], Vector3(0, 15, 0), 0.0, 4.0, 30.0).malha())
		palco.add_child(q)
		var c := StandardMaterial3D.new()
		c.albedo_color = [Color("ffcf33"), Color("ff9a2f")][i % 2]
		c.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		q.material_override = c
		q.transform = cam.transform * Transform3D(Basis(Vector3.BACK, i * TAU / 24), Vector3(0, 0, -30 - (i % 2) * 0.3))
	_veiculo("drone", "", Vector3(0, 1.0, -9), Vector3(0.4, PI + 0.25, 0.1), 1.7)
	_veiculo("carro", "", Vector3(-1.45, -1.45, -10.5), Vector3(0.3, PI - 0.55, 0.1), 0.95)
	_veiculo("moto", "", Vector3(1.5, -1.45, -10), Vector3(0.3, PI + 0.6, -0.1), 1.1)
	# o Android corta a borda do ícone adaptável: nele o desenho vai menor
	for par in [[40, "icone"], [54, "icone_fundo"]]:
		cam.fov = par[0]
		await _bate(par[1])
		var im := Image.load_from_file("res://saida/capas/%s.png" % par[1])
		var l := im.get_height()
		im = im.get_region(Rect2i((im.get_width() - l) / 2, 0, l, l))
		im.resize(512 if par[0] == 40 else 432, 512 if par[0] == 40 else 432, Image.INTERPOLATE_LANCZOS)
		im.save_png("res://saida/capas/%s.png" % par[1])


func _estouro(cor: Color) -> Mesh:
	var v := PackedVector3Array()
	for i in 32:
		for k in [i, i + 1]:
			v.append(Vector3(cos(k * TAU / 32), sin(k * TAU / 32), 0) * (1.0 + 0.12 * sin(k * 5.0) if k % 2 == 0 else 0.68))
		v.append(Vector3.ZERO)
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	var c := StandardMaterial3D.new()
	c.albedo_color = cor
	c.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	c.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.surface_set_material(0, c)
	return m
