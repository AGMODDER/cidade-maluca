extends "res://ferramentas/testa_carro.gd"
# Etapa 6: heróis, tiro, Pega-robô, robô comilão, bombeiro e bola de demolição. PARTE=tiro ou PARTE=lugar.


func _voo() -> void:
	await passa(1)
	if OS.get_environment("PARTE") != "lugar":
		await _tiro()
	if OS.get_environment("PARTE") != "tiro":
		await _lugares_novos()
	await passa(0.5)


func perto(nome: String, x: float, alto := 1.2, z := 0.0) -> void:
	var b: Node3D = jogo.get_node(nome)
	await poe(b.to_global(Vector3(x, alto, z)), b.to_global(Vector3(x + 20, alto, z)))
	await passa(0.3)


func _tiro() -> void:
	var h: Herois = jogo.get_node("Herois")
	# escolhe pelo dedo
	aperta("herois")
	await foto("h0_menu")
	ok(c.botoes.has("h_thor"), "abre os desenhos")
	aperta("h_thor")
	await passa(0.2)
	ok(Herois.heroi == "thor" and not c.menu and d.cores[1] == Herois.LISTA.thor.cores[1], "escolheu Thor e o menu fechou")
	aperta("herois")
	toque(0, c.centro, true)
	solta()
	ok(not c.menu, "mexer no analógico fecha os desenhos")
	# cada herói, nos três veículos, acerta uma caixa a 22 m
	var lava: Node3D = jogo.get_node("LavaRapido")
	var veiculos := ["drone", "carro", "moto"]
	var i := 0
	var jeitos := {}
	for nome: String in Herois.LISTA:
		for quem: String in veiculos:
			jogo.heroi("")
			usa(quem)
			await poe(lava.to_global(Vector3(18, 1.3, 0)), lava.to_global(Vector3(60, 1.3, 0)))
			var caixas := Fabrica.cria("caixas", RandomNumberGenerator.new())
			for o: Objeto in caixas:
				o.position += lava.to_global(Vector3(40, 0, 0))
				jogo.add_child(o)
			await passa(0.1)
			jogo.heroi(nome)
			var n := h.acertos
			aperta("tiro")
			for k in 90:
				await physics_frame
				if h.acertos > n:
					break
			var bom := h.acertos > n
			# o pico: o ET levanta devagar, e a pilha em cima logo freia
			var soma := Vector3.ZERO
			for k in 15:
				await physics_frame
				var agora := Vector3.ZERO
				for o: Objeto in caixas:
					agora += o.linear_velocity
				if agora.length() > soma.length():
					soma = agora
			jeitos[nome] = soma.snapped(Vector3.ONE)
			if quem == veiculos[i % 3]:
				await foto("h%d_%s" % [i + 1, nome])
			ok(bom and soma.length() > 1.0, "%s de %s acerta" % [nome, quem])
			jogo.heroi("")
			await passa(1.2)
			for o: Objeto in caixas:
				o.queue_free()
		i += 1
	print("  velocidades: ", jeitos)
	var n := h.acertos
	await poe(lava.to_global(Vector3(18, 1.3, 0)), lava.to_global(Vector3(60, 1.3, 0)))
	await passa(1.5)
	jogo.heroi("aranha")
	var cx := Fabrica.cria("caixas", RandomNumberGenerator.new())
	for o: Objeto in cx:
		o.position += lava.to_global(Vector3(34, 0, 0))
		jogo.add_child(o)
	anda(Vector2(0, -0.3))
	await passa(1.5)
	solta()
	ok(h.acertos == n and h._tiros.is_empty(), "sem o botão não atira")
	await poe(lava.to_global(Vector3(18, 1.3, 0)), lava.to_global(Vector3(60, 1.3, 0)))
	aperta("tiro")
	await passa(1.5)
	ok(h.acertos == n + 1, "um toque, um tiro, mirando sozinho", h.acertos - n)
	await poe(Vector3(-472.7, 250, -180.9), Vector3(-430, 250, 132))
	aperta("tiro")
	await passa(0.1)
	ok(h._tiros.size() == 1, "sem alvo atira reto")
	await passa(2)
	ok(h._tiros.is_empty(), "e o tiro some")
	for o: Objeto in cx:
		o.queue_free()
	jogo.heroi("")
	# Pega-robô com os três
	var r: PegaRobo = jogo.get_node("PegaRobo")
	for par in [["drone", ""], ["carro", "aranha"], ["moto", "thor"]]:
		usa(par[0])
		jogo.heroi(par[1])
		await perto("PegaRobo", -38)
		if par[0] == "drone":
			await foto("h20_robos")
		n = r.pegos
		toque(5, c.botoes.tiro.get_center(), true)
		await passa(3.5)
		toque(5, Vector2.ZERO, false)
		ok(r.pegos > n and not d.explodido, "pega-robô parado, segurando o botão: %s %s" % par, r.pegos - n)
		await foto("h21_robos_" + par[0])
	await passa(5)
	ok(r.robos.any(func(a): return a.vivo), "os robôs voltam")
	usa("moto")
	await perto("PegaRobo", -38)
	for espera in 900:
		await physics_frame
		if r.grande.vivo:
			break
	await foto("h22_robozao")
	while r.grande.vivo:
		n = r.grande.get_meta("falta")
		r.grande.acertado.emit("")
		await passa(0.15)
		ok(r.grande.get_meta("falta") < n, "robozão levou o acerto %d" % n)
	ok(not r.grande.visible, "robozão virou festa")


func _lugares_novos() -> void:
	var g: Comilao = jogo.get_node("Comilao")
	usa("carro")
	await perto("Comilao", 40)
	await poe(g.to_global(Vector3(26, 1.2, 0)), g.to_global(Vector3(0, 1.2, 0)))
	await foto("i1_comilao")
	for k in Comilao.COMIDAS.size():
		while g._ocupado:
			await physics_frame
		g._comidas[k].bate(g.global_basis * Vector3(-12, 0, 0), null)
		for i in 900:
			await physics_frame
			if g.comeu.has(Comilao.COMIDAS[k]) and i % 2 == 0:
				break
		await passa(1.3)
		await foto("i2_" + Comilao.COMIDAS[k])
	ok(g.comeu.size() == 8, "comeu as 8 comidas", g.comeu.keys())
	while g._ocupado:
		await physics_frame
	var ac := g.acertou
	g._comidas[g.pede].bate(g.global_basis * Vector3(-12, 0, 0), null)
	for i in 900:
		await physics_frame
		if g.acertou > ac:
			break
	ok(g.acertou == ac + 1, "comilão: acertou o pedido")
	while g._ocupado:
		await physics_frame
	await poe(g.to_global(Vector3(11, 1.2, 0)), g.to_global(Vector3(0, 1.2, 0)))
	anda(Vector2(0, -0.4))
	for i in 200:
		await physics_frame
		if g.engoliu > 0:
			break
	solta()
	await passa(0.9)
	await foto("i3_engoliu")
	ok(g.engoliu == 1, "engoliu o carro")
	while d.explodido:
		await physics_frame
	ok(g.onde().x > 35, "e cuspiu longe", g.onde())
	for i in 900:
		await physics_frame
		if not g._ocupado:
			break
	ok(not g._ocupado, "comilão pronto de novo")

	var b: Bombeiro = jogo.get_node("Bombeiro")
	usa("moto")
	await perto("Bombeiro", -46)
	await foto("i4_fogo")
	toque(5, c.botoes.tiro.get_center(), true)
	anda(Vector2(0, -0.25))
	await passa(1.6)
	await foto("i5_agua")
	for i in 900:
		await physics_frame
		if b.onde().x > 30:
			break
	solta()
	toque(5, Vector2.ZERO, false)
	ok(b.apagou >= 4, "apagou fogueiras andando", b.apagou)
	ok(b.viraram.size() == 3, "viraram coisas diferentes", b.viraram.keys())
	ok(b.salvou >= 1, "bombeiro: salvou o gato", b.salvou)
	await poe(b.to_global(Vector3(40, 1.2, 0)), b.to_global(Vector3(0, 1.2, 0)))
	await foto("i6_flores")

	var m: Demolicao = jogo.get_node("Demolicao")
	for quem: String in ["moto", "carro", "drone"]:
		usa(quem)
		await perto("Demolicao", -26, 1.3)
		await foto("i7_bola_" + quem)
		var n := m.quedas
		anda(Vector2(0, -1))
		for i in 240:
			await physics_frame
			if m._vel.length() > 5:
				solta()
			if m.quedas > n:
				break
		solta()
		ok(m.quedas > n, quem + ": a bola derrubou o prédio")
		await passa(0.5)
		await foto("i8_cai_" + quem)
		await poe(m.to_global(Vector3(-26, 1.3, 0)), m.to_global(Vector3(0, 1.3, 0)))
		await passa(9)
		ok(m.blocos.all(func(o): return o.freeze and o.position.distance_to(m.lugar(m.blocos.find(o))) < 0.1), "montou de novo, formato", m.formato)
