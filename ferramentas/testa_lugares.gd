extends "res://ferramentas/testa_carro.gd"
# Etapa 7. PARTE=corridas (as quatro, só empurrando para a frente) ou PARTE=viva (trânsito, passageiro, trem, solta e Lua).


func _voo() -> void:
	await passa(1)
	if OS.get_environment("PARTE") == "corridas":
		for nome: String in jogo.CORRIDAS if OS.get_environment("SO") == "" else [OS.get_environment("SO")]:
			await _corrida(nome)
	else:
		await _viva()


func _corrida(nome: String) -> void:
	var k: Corrida = jogo.get_node(nome)
	usa("carro" if nome == "CorridaMoto" else "drone" if nome == "CorridaDrone" else "moto")
	await poe(k.to_global(Vector3(-16, 1.2, 0)), k.to_global(Vector3(0, 1.2, 0)))
	await passa(0.4)
	await foto("r_%s_0" % nome)
	anda(Vector2(0, -0.4))
	for i in 240:
		await physics_frame
		if k.estado == Corrida.LARGADA:
			break
	ok(k.estado == Corrida.LARGADA and jogo.veiculos[k.tipo] == jogo.atual, nome + ": o arco larga no veículo certo")
	d = jogo.atual
	if k.obstaculos.is_empty():
		await physics_frame
		await physics_frame
		ok(not c.botoes.has("carro"), nome + ": troca travada")
	anda(Vector2(0, -1))
	var t := 0
	var bateu := 0
	var antes := false
	var longe := 0.0
	var fotos := 0
	while k.estado in [Corrida.LARGADA, Corrida.CORRENDO] and t < 60 * 150:
		await physics_frame
		t += 1
		d = jogo.atual
		bateu += int(d.explodido and not antes and k.estado == Corrida.CORRENDO)
		if d.explodido and not antes and k.estado == Corrida.CORRENDO:
			print("    bateu em s=%.0f " % k.andou, d.global_position, " fora do meio ", k.ponto(k.andou).distance_to(d.global_position), " rampas ", k._rampas)
		antes = d.explodido
		for r in k.rivais:
			if t > 300:
				longe = maxf(longe, absf(r.get_meta("s") - k.andou))
		if t % 420 == 100 and fotos < 5:
			fotos += 1
			await foto("r_%s_%d" % [nome, fotos])
		for s: float in k.obstaculos:
			if absf(s - k.andou - 20) < 0.5 and fotos < 9:
				fotos += 1
				await foto("r_%s_ob%d" % [nome, s])
	ok(k.chegadas == 1, "%s: chegou em %.0f s, %.0f m, batidas" % [nome, t / 60.0, k.total], bateu)
	ok(longe < 60, nome + ": rivais sempre por perto", longe)
	if k.chegadas == 0:
		print("    parou em ", k.andou, " ", d.global_position)
	solta()
	await passa(1.5)
	await foto("r_%s_fim" % nome)
	await passa(6)
	ok(k.estado == Corrida.PARADA and not k.prende_troca and k.rivais.is_empty(), nome + ": acabou e liberou a troca")


func _viva() -> void:
	var tr: Transito = jogo.get_node("Transito")
	usa("carro")
	var andou := 0.0
	var antes := {}
	await poe(Vector3(-460, 11.2, -168), Vector3(-400, 11.2, -112))
	for s in 20:
		for n in tr.npcs:
			if n.visible and antes.has(n):
				andou = maxf(andou, n.global_position.distance_to(antes[n]))
			antes[n] = n.global_position
		await passa(1)
	var vivos := tr.npcs.filter(func(n): return n.visible).size()
	ok(vivos >= 16, "trânsito andando", "%d de %d" % [vivos, tr.npcs.size()])
	ok(andou > 8, "andam pelas ruas", andou)
	await foto("v1_transito")
	# de cima, de uma esquina movimentada
	var carros := tr.npcs.filter(func(n): return n.visible and n.tipo == "carro" and n.freeze)
	var n: Node3D = carros[0]
	usa("drone")
	await poe(n.global_position + n.global_basis.z * 16.0 + Vector3.UP * 7.0, n.global_position)
	await foto("v2_npc")
	usa("carro")
	await poe(n.global_position - n.global_basis.z * 9.0, n.global_position)
	await passa(2.5)
	ok(n.freeze and n.global_position.distance_to(d.global_position) > 2.0, "o carro para e espera", n.global_position.distance_to(d.global_position))
	n.bate(Vector3(0, 0, 15), d)
	await passa(0.4)
	ok(not n.freeze, "bateu, o carro voa")
	await foto("v3_voa")

	var p: Passageiro = jogo.get_node("Passageiro")
	await poe(Vector3(-470, 11.2, -185), Vector3(-456, 11.2, -182))
	await passa(0.6)
	anda(Vector2(0, -0.3))
	for i in 200:
		await physics_frame
		if p.subiram > 0:
			break
	solta()
	await passa(1.2)
	ok(p.subiram == 1 and p._vai != null, "o boneco subiu")
	await foto("v4_boneco")
	var lava: Node3D = jogo.get_node("LavaRapido")
	await poe(lava.to_global(Vector3(10, 1.2, 0)), lava.to_global(Vector3(60, 1.2, 0)))
	anda(Vector2(0, -1))
	await passa(1.6)
	solta()
	await poe(Vector3(-472.7, 11.2, -180.9), Vector3(-430, 11.2, -140))
	anda(Vector2(1, 0))
	await passa(3)
	solta()
	ok(p.reagiu.size() >= 2, "ri e fica tonto", p.reagiu.keys())
	while d.explodido:
		await physics_frame
	d.explode()
	await passa(0.5)
	ok(p._vai == null, "na batida ele sai de guarda-chuva")

	var q: Trem = jogo.get_node("Trem")
	usa("moto")
	for z in [4.2, -4.2]:
		await poe(q.to_global(Vector3(-34, 1.2, z)), q.to_global(Vector3(0, 1.2, z)))
		await passa(0.3)
		anda(Vector2(0, -0.3))
		await passa(5.5)
	await foto("v5_trem")
	ok(q.fila.size() >= 10, "engatou a fila", q.fila.size())
	solta()
	d.explode()
	await passa(0.5)
	ok(q.fila.is_empty() and q.espalhou == 1, "bateu, espalhou")
	await foto("v6_espalha")
	await passa(4)
	ok(q._voando.is_empty(), "as coisas voltaram ao lugar")

	var s: Solta = jogo.get_node("Solta")
	for i in 4:
		usa("carro" if i < 3 else "drone")
		var casa := s._casa(i)
		await poe(s.to_global(casa + Vector3(0, 0, signf(casa.z) * 7.0)), s.to_global(casa))
		if i == 0:
			await foto("v7_solta")
		anda(Vector2(0, -0.35))
		for k in 120:
			await physics_frame
			if s._leva:
				break
		solta()
		ok(s._leva != null, "pegou " + Solta.COISAS[i])
		if i < 3:
			await poe(s.to_global(Vector3(-12, 1.2, 0)), s.to_global(Vector3(0, 1.2, 0)))
			anda(Vector2(0, -0.4))
			for k in 120:
				await physics_frame
				if d.explodido:
					break
			while d.explodido:
				await physics_frame
			if i == 0:
				await foto("v8_plataforma")
		else:
			toque(7, c.botoes.subir.get_center(), true)
		for k in 500:
			await physics_frame
			if s.caiu.has(Solta.COISAS[i]):
				break
		await foto("v9_" + Solta.COISAS[i])
		toque(7, Vector2.ZERO, false)
		solta()
		if not s.caiu.has(Solta.COISAS[i]):
			print("    caindo ", s._caindo, " leva ", s._leva, " em ", s.onde())
		ok(s.caiu.has(Solta.COISAS[i]), "caiu lá de cima: " + Solta.COISAS[i])
		await passa(1.5)

	var l: Lua = jogo.get_node("Lua")
	usa("moto")
	await poe(l.to_global(Vector3(-12, 1.2, 0)), l.to_global(Vector3(0, 1.2, 0)))
	await foto("v10_base")
	anda(Vector2(0, -0.35))
	for i in 150:
		await physics_frame
		if l.viagens > 0:
			break
	solta()
	await passa(5)
	await foto("v11_sobe")
	await passa(6.5)
	await foto("v12_lua")
	await passa(7)
	await foto("v13_cidade")
	await passa(9)
	await foto("v14_desce")
	for i in 600:
		await physics_frame
		if not d.explodido:
			break
	ok(l.maximo > 425 and not d.explodido and d.global_position.y < 14, "foi à Lua e voltou", [l.maximo, d.global_position.y])
