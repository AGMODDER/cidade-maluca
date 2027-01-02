extends SceneTree
# Fotografa as placas de brincadeiras/guia.gd em brincadeiras/icones.png e os desenhos dos botões em tela/icones.png, 192 px cada.
# Rodar se uma placa ou um modelo mudar:
#   Godot... --path . --resolution 640x360 --script ferramentas/icones_lugares.gd


func _initialize() -> void:
	var v := SubViewport.new()
	v.size = Vector2i(384, 384)
	v.transparent_bg = true
	v.own_world_3d = true
	v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	v.msaa_3d = Viewport.MSAA_4X
	root.add_child(v)
	var luz := DirectionalLight3D.new()
	luz.rotation = Vector3(-0.7, 0.5, 0)
	v.add_child(luz)
	var ar := WorldEnvironment.new()
	ar.environment = Environment.new()
	ar.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	ar.environment.ambient_light_color = Color.WHITE
	ar.environment.ambient_light_energy = 0.6
	v.add_child(ar)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	v.add_child(cam)
	cam.position.z = 30
	var m := MeshInstance3D.new()
	v.add_child(m)
	var placas := Guia.LUGARES.keys() + ["Fujao"]
	await _folha(placas.map(func(n): return [Guia.placa(n), Vector3(0, 0.3, 0)]), "res://brincadeiras/icones.png", v, cam, m)
	await _folha(Controles.DESENHOS.map(_botao), "res://tela/icones.png", v, cam, m)
	quit()


## Cada item é [malha, giro].
func _folha(itens: Array, arq: String, v: SubViewport, cam: Camera3D, m: MeshInstance3D) -> void:
	var folha := Image.create(192 * itens.size(), 192, false, Image.FORMAT_RGBA8)
	for i in itens.size():
		m.mesh = itens[i][0]
		m.rotation = itens[i][1]
		var c := m.transform * m.mesh.get_aabb()
		cam.size = maxf(c.size.x, c.size.y) * 1.08
		cam.position = Vector3(c.get_center().x, c.get_center().y, 30)
		for k in 4:
			await process_frame
		var im := v.get_texture().get_image()
		im.convert(Image.FORMAT_RGBA8)
		# sem sobra em volta: o desenho enche o botão
		var util := im.get_used_rect()
		var lado := maxi(util.size.x, util.size.y) + 8
		im = im.get_region(Rect2i(util.get_center() - Vector2i(lado, lado) / 2, Vector2i(lado, lado)))
		im.resize(192, 192, Image.INTERPOLATE_LANCZOS)
		folha.blit_rect(im, Rect2i(0, 0, 192, 192), Vector2i(i * 192, 0))
	folha.save_png(arq)


func _botao(nome: String) -> Array:
	var e := Color("2a2f45")
	var b := Color("fffaf0")
	match nome:
		"drone", "carro", "moto": return [Forma.modelo(nome, ""), Vector3(-0.3, PI - (0.4 if nome == "drone" else 0.75), 0)]
		"empinar": return [Forma.modelo("moto", ""), Vector3(0.6, PI / 2 + 0.35, 0)]
		"turbo":
			var f := Forma.new().tubo(b, Vector3(0, -0.1, 0), 0.62, 0.6, 1.5).bola(Color("ff4b3e"), Vector3(0, 0.62, 0), Vector3(1.21, 2.0, 1.21)).tubo(Color("ff4b3e"), Vector3(0, -0.72, 0), 0.66, 0.66, 0.3)
			f.bola(Color("fffaf0"), Vector3(0, 0.15, 0.5), Vector3(0.72, 0.72, 0.4)).bola(Color("3f8fe8"), Vector3(0, 0.15, 0.62), Vector3(0.52, 0.52, 0.3))
			for s in [-1.0, 1.0]:
				f.caixa(Color("3f6fd8"), Vector3(0.78 * s, -0.75, 0), Vector3(0.5, 0.9, 0.25), Vector3(0, 0, 0.35 * s))
			f.tubo(e, Vector3(0, -0.95, 0), 0.36, 0.45, 0.3).bola(Color("ffb01f"), Vector3(0, -1.4, 0), Vector3(0.75, 1.3, 0.75)).bola(Color("fff0a0"), Vector3(0, -1.3, 0.2), Vector3(0.4, 0.8, 0.5))
			return [f.malha(), Vector3(0, 0, -PI / 4)]
		"buzina":
			var f := Forma.new().bola(Color("ff4b3e"), Vector3(-1.1, 0, 0), Vector3(1.0, 0.95, 0.95)).tubo(b, Vector3(-0.3, 0, 0), 0.16, 0.2, 0.9, Vector3(0, 0, -PI / 2))
			f.tubo(b, Vector3(0.45, 0, 0), 0.2, 0.75, 0.8, Vector3(0, 0, -PI / 2)).tubo(e, Vector3(0.86, 0, 0), 0.6, 0.6, 0.06, Vector3(0, 0, -PI / 2))
			for i in 3:
				var a := (i - 1) * 0.55
				f.caixa(Color("3f6fd8"), Vector3(0.6 + cos(a) * 0.95, sin(a) * 1.05, 0), Vector3(0.5, 0.16, 0.16), Vector3(0, 0, a))
			return [f.malha(), Vector3(0.1, -0.35, 0.1)]
	# herói: rosto de máscara e capa, que não lembra nenhum veículo
	var p := Color("ffc79a")
	var h := Forma.new().bola(p, Vector3(0, 0.3, 0), Vector3(1.9, 1.8, 1.7)).bola(Color("7a4528"), Vector3(0, 0.72, -0.12), Vector3(2.0, 1.3, 1.75)).bola(Color("3f6fd8"), Vector3(0, 0.35, 0.25), Vector3(1.86, 0.72, 1.4))
	h.caixa(Color("ff4b3e"), Vector3(0, -0.95, -0.1), Vector3(1.9, 0.9, 0.9)).bola(Color("ffc928"), Vector3(0, -0.72, 0.4), Vector3(0.42, 0.42, 0.3))
	for s in [-1.0, 1.0]:
		h.bola(b, Vector3(0.36 * s, 0.36, 0.84), Vector3(0.5, 0.52, 0.3)).bola(e, Vector3(0.34 * s, 0.35, 0.97), Vector3(0.26, 0.3, 0.14)).bola(Color.WHITE, Vector3(0.34 * s + 0.05, 0.42, 1.03), Vector3(0.1, 0.1, 0.06))
		h.bola(Color("ff8f8f"), Vector3(0.52 * s, -0.08, 0.68), Vector3(0.3, 0.2, 0.14))
	for i in 5:
		var a := PI + PI * (i + 0.5) / 5.0
		h.bola(Color("b5483a"), Vector3(cos(a) * 0.24, -0.12 + sin(a) * 0.12, 0.82), Vector3.ONE * 0.1)
	return [h.malha(), Vector3(0.05, 0.2, 0)]
