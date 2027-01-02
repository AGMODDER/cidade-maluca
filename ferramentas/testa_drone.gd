extends SceneTree
# Voa de verdade na cidade e confere as regras da etapa 2. Precisa de janela (sem ela a tela do Godot tem 64x64):
#   Godot... --path . --fixed-fps 60 --resolution 1600x900 --script ferramentas/testa_drone.gd [-- PASTA para fotos]
var erros := 0
var jogo: Node
var d: Veiculo
var c: Controles


func _initialize() -> void:
	_analogico()
	jogo = load("res://principal.tscn").instantiate()
	root.add_child(jogo)
	Engine.max_fps = 0  # o teste não precisa esperar o relógio
	d = jogo.get_node("Drone")
	c = jogo.get_node("Tela/Controles")
	await process_frame
	jogo.get_node("Fujao").espera = INF  # só aparece no teste dele
	jogo.heroi("")  # o tiro sozinho mexeria nos objetos das outras medidas
	RenderingServer.render_loop_enabled = false  # só desenha nas fotos: muito mais rápido
	_tamanho()
	await chao()
	await _voo()
	print("DRONE OK" if erros == 0 else "DRONE COM %d ERROS" % erros)
	quit(mini(erros, 1))


func ok(certo: bool, nome: String, valor = "") -> void:
	print("  ok   " if certo else "  ERRO ", nome, " ", valor)
	erros += int(not certo)


func _analogico() -> void:
	ok(Controles.valor(Vector2(10, 0), 100) == Vector2.ZERO, "zona morta de 15%")
	ok(is_equal_approx(Controles.valor(Vector2(0, -50), 100).y, 1.0), "metade do arrasto é tudo")
	ok(is_equal_approx(Controles.valor(Vector2(0, -900), 100).y, 1.0), "dedo fora do círculo continua valendo")


func _tamanho() -> void:
	var era := c.dpi
	var alto := c.get_viewport_rect().size.y
	# densidade que dá a esta janela o mesmo tamanho em centímetros da tela de cada aparelho
	for a in [["tablet", 320.0, 1800.0, 0.17], ["S23", 480.0, 1080.0, 0.19]]:
		c.dpi = roundi(a[1] * root.size.y / a[2])
		c._arruma()
		ok(absf(c.botoes.subir.size.y / alto - a[3]) < 0.002, "tamanho do botão no " + a[0], c.botoes.subir.size.y / alto)
		# nenhum botão em cima de outro, com todos os que podem aparecer juntos
		for quem in ["drone", "carro", "moto"]:
			c.veiculo = quem
			c.convite = "CorridaCarro"
			c.puxando = true
			c._arruma()
			var sobre := []
			for x: String in c.botoes:
				for y: String in c.botoes:
					if x < y and c.botoes[x].intersects(c.botoes[y]):
						sobre.append([x, y])
			ok(sobre.is_empty(), "botões separados, %s no %s" % [quem, a[0]], sobre)
		c.veiculo = "drone"
		c.convite = ""
		c.puxando = false
	c.dpi = era
	c._arruma()


func chao() -> void:
	while not jogo.get_node("Cidade").pronta():
		await physics_frame
	d.set_physics_process(true)


func passa(s: float) -> void:
	for i in int(s * 60):
		await physics_frame


func toque(i: int, p: Vector2, baixo: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = i
	e.position = p
	e.pressed = baixo
	c._input(e)


func poe(p: Vector3, olha: Vector3) -> void:
	while d.explodido:
		await physics_frame
	d.velocity = Vector3.ZERO
	d.look_at_from_position(p, olha)
	d.set_physics_process(false)
	await physics_frame
	await chao()
	jogo.get_node("Camera").encaixa()


func foto(nome: String) -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 0:
		RenderingServer.render_loop_enabled = true
		for i in 3:
			await process_frame
		root.get_texture().get_image().save_png("%s/%s.png" % [a[0], nome])
		RenderingServer.render_loop_enabled = false


func _voo() -> void:
	await passa(1)
	await foto("d1_inicio")
	var y0 := d.global_position.y
	ok(y0 > 11.5 and y0 < 13.0, "parado flutua perto da rua", y0)

	toque(0, c.botoes.subir.get_center(), true)
	await passa(2)
	toque(0, Vector2.ZERO, false)
	await passa(1)
	var y1 := d.global_position.y
	await passa(1)
	ok(y1 > y0 + 25, "sobe só com o botão", y1 - y0)
	ok(absf(d.global_position.y - y1) < 0.2, "soltou, para no ar")

	await poe(Vector3(-472.7, 60, -180.9), Vector3(-430.8, 60, 132.3))
	toque(0, c.centro - Vector2(0, c.raio * 0.5), true)
	await passa(1.5)
	ok(absf(d.velocity.length() * 3.6 - 110) < 2, "110 km/h com meio arrasto", d.velocity.length() * 3.6)
	await foto("d2_voando")
	toque(1, c.botoes.turbo.get_center(), true)
	toque(1, Vector2.ZERO, false)
	await passa(1.5)
	ok(absf(d.velocity.length() * 3.6 - 160) < 2, "turbo a 160 km/h", d.velocity.length() * 3.6)
	await foto("d3_turbo")
	await passa(2.2)
	ok(d.velocity.length() * 3.6 < 125, "turbo acaba em 3 s", d.velocity.length() * 3.6)
	toque(0, Vector2.ZERO, false)
	await passa(1.2)
	ok(d.velocity.length() < 0.3, "soltou, para", d.velocity.length())
	# segurando passa dos 3 s; puxar para trás para
	await passa(1)
	toque(1, c.botoes.turbo.get_center(), true)
	await passa(4.5)
	ok(d.turbo > 0.0 and d.velocity.length() * 3.6 > 155, "segurando, o foguete continua", d.velocity.length() * 3.6)
	toque(0, c.centro + Vector2(0, c.raio), true)
	await passa(0.1)
	ok(d.turbo <= 0.0, "segurando, puxar para trás para")
	toque(0, Vector2.ZERO, false)
	await passa(1.5)
	ok(d.turbo <= 0.0 and d.velocity.length() < 1.0, "e não acende sozinho com o dedo ainda lá", d.velocity.length())
	toque(1, Vector2.ZERO, false)
	await poe(Vector3(-472.7, 60, -180.9), Vector3(-430.8, 60, 132.3))
	await passa(1)
	for k in 3:  # tocar de novo não apaga
		toque(1, c.botoes.turbo.get_center(), true)
		toque(1, Vector2.ZERO, false)
		await passa(0.4)
	ok(d.turbo > 0.0 and c.turbo_ligado, "tocar de novo não para o foguete")
	await foto("d3_aceso")
	toque(0, c.centro + Vector2(0, c.raio), true)
	await passa(0.1)
	toque(0, Vector2.ZERO, false)
	ok(d.turbo <= 0.0 and not c.turbo_ligado, "puxar para trás para o foguete")
	await passa(1)
	ok(d.velocity.length() < 1.0, "parou mesmo", d.velocity.length())

	await poe(Vector3(-472.7, 150, -180.9), Vector3(-430.8, 150, 132.3))
	var r0 := d.rotation.y
	toque(0, c.centro + Vector2(c.raio, 0), true)
	await passa(0.6)
	toque(0, Vector2.ZERO, false)
	ok(angle_difference(r0, d.rotation.y) < -0.5, "para a direita vira à direita", angle_difference(r0, d.rotation.y))

	await poe(Vector3(-472.7, 295, -180.9), Vector3(0, 295, 100))
	toque(0, c.botoes.subir.get_center(), true)
	await passa(4)
	toque(0, Vector2.ZERO, false)
	ok(d.global_position.y > 300 and d.global_position.y < 312, "teto perto de 300 m", d.global_position.y)
	await foto("d4_alto")

	# desce até o chão e não encosta
	await poe(Vector3(-472.7, 40, -180.9), Vector3(-430.8, 40, 132.3))
	toque(0, c.botoes.descer.get_center(), true)
	await passa(4)
	toque(0, Vector2.ZERO, false)
	ok(d.global_position.y > 11.0 and d.global_position.y < 13.0, "desce e para acima da rua", d.global_position.y)

	# 24 direções a toda contra os prédios: nunca atravessa o chão, e a câmera nunca entra na parede
	var presa := 0
	var fundo := 1e9
	var atravessou := 0
	for k in 24:
		await poe(Vector3(-472.7, 20, -180.9), Vector3(-472.7, 20, -180.9) + Vector3.FORWARD.rotated(Vector3.UP, k * TAU / 24))
		toque(0, c.centro - Vector2(0, c.raio), true)
		for i in 150:
			var de := d.global_position
			await physics_frame
			if d.explodido:
				continue
			fundo = minf(fundo, d.global_position.y)
			atravessou += int(_tem_parede(de, d.global_position))
			presa += int(_tem_parede(d.global_position, jogo.get_node("Camera").global_position))
		if k == 3:
			await foto("d5_parede")
		toque(0, Vector2.ZERO, false)
	ok(atravessou == 0, "não atravessa parede", atravessou)
	ok(presa == 0, "câmera nunca atrás de parede", presa)
	ok(fundo > 9.0, "nunca afunda no chão", fundo)

	await poe(Vector3(1120, 60, 0), Vector3(2000, 60, 0))
	toque(0, c.centro - Vector2(0, c.raio), true)
	var longe := 0.0
	for i in 600:
		await physics_frame
		longe = maxf(longe, d.global_position.x - Drone.AREA.end.x)
	toque(0, Vector2.ZERO, false)
	ok(longe < 90 and d.global_position.x < Drone.AREA.end.x, "na borda freia e volta sozinho; passou no máximo", longe)


func _tem_parede(a: Vector3, b: Vector3) -> bool:
	if a.distance_to(b) < 0.001:
		return false
	return not d.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a, b, 1)).is_empty()
