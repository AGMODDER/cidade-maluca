extends "res://ferramentas/testa_carro.gd"
# Etapa 5: moto, rampas, salto gigante, gira-gira e túnel.

func _voo() -> void:
	await passa(1)
	usa("moto")
	var m: Moto = d
	v = m
	var lava: Node3D = jogo.get_node("LavaRapido")
	await poe(lava.to_global(Vector3(10, 1.2, 0)), lava.to_global(Vector3(60, 1.2, 0)))
	await passa(0.5)
	await foto("m1_parada")
	anda(Vector2(0, -1))
	await passa(1.8)
	ok(absf(m.velocity.length() * 3.6 - 95) < 5, "95 km/h", m.velocity.length() * 3.6)
	aperta("empinar")
	await passa(0.6)
	ok(m.empinando > 0 and m.get_node("Corpo").rotation.x > 0.5, "empina", m.get_node("Corpo").rotation.x)
	await foto("m2_empina")
	solta()
	await passa(2)
	ok(absf(m.get_node("Corpo").rotation.x) < 0.1 and absf(m.get_node("Corpo").rotation.z) < 0.1, "parada fica de pé")
	await poe(lava.to_global(Vector3(10, 1.2, 0)), lava.to_global(Vector3(60, 1.2, 0)))
	anda(Vector2(0.5, -0.6))
	await passa(0.7)
	ok(m.get_node("Corpo").rotation.z < -0.15, "deita para dentro da curva", m.get_node("Corpo").rotation.z)
	solta()

	# rampa: cria uma na frente e pula
	await poe(lava.to_global(Vector3(10, 1.2, 0)), lava.to_global(Vector3(60, 1.2, 0)))
	var r := Fabrica.Rampa.new()
	jogo.add_child(r)
	r.look_at_from_position(lava.to_global(Vector3(38, 0.02, 0)), lava.to_global(Vector3(60, 0.02, 0)))
	await foto("m3_rampa")
	anda(Vector2(0, -1))
	var alto := 0.0
	var no_ar := 0
	var mortal := false
	for i in 200:
		await physics_frame
		alto = maxf(alto, m.global_position.y - 11.0)
		if not m.is_on_floor():
			no_ar += 1
			if no_ar == 8:
				aperta("empinar")
			if no_ar == 24:
				mortal = m.mortal > 0
				await foto("m4_mortal")
	solta()
	ok(alto > 2.6 and no_ar > 25, "pula na rampa; altura e passos no ar", [alto, no_ar])
	ok(mortal, "mortal no ar")
	ok(not m.explodido and absf(m.get_node("Corpo").rotation.x) < 0.2, "pousou de pé", m.get_node("Corpo").rotation.x)
	r.queue_free()

	# salto gigante, com moto, carro e foguete
	var s: Salto = jogo.get_node("Salto")
	for nome: String in ["moto", "carro", "foguete"]:
		usa("carro" if nome == "carro" else "moto")
		await poe(s.to_global(Vector3(-30, 1.3, 0)), s.to_global(Vector3(0, 1.3, 0)))
		await passa(0.5)
		if nome == "moto":
			await foto("m5_torre")
		var n := s.subidas
		anda(Vector2(0, -0.35))
		for i in 200:
			await physics_frame
			if s.subidas > n:
				break
		solta()
		ok(s.subidas > n, nome + ": o disco leva para cima")
		while d.explodido:
			await physics_frame
		await passa(0.6)
		ok(d.global_position.y > 35, nome + ": está no alto da torre", d.global_position.y)
		if nome == "moto":
			await foto("m6_alto")
		anda(Vector2(0, -1))
		var bum := false
		var longe := 0.0
		var voo := 0
		if nome == "foguete":
			aperta("turbo")
		for i in 420:
			await physics_frame
			bum = bum or (d.explodido and s.to_local(d.global_position).x < Salto.FIM)
			var p := s.to_local(d.global_position)
			if p.x > Salto.FIM and not d.is_on_floor():
				voo += 1
				if voo == 20 and nome == "moto":
					await foto("m7_voo")
			elif p.x > Salto.FIM:
				longe = p.x
				break
		await passa(0.15)
		if nome == "moto":
			await foto("m8_cai")
		solta()
		ok(not bum and voo > 30 and longe > 68, nome + ": voou; caiu em x", longe)
		await passa(2)
	ok(s.tchibuns > 0, "alguém caiu na piscina", s.tchibuns)

	# gira-gira
	var g: GiraGira = jogo.get_node("GiraGira")
	for nome: String in ["moto", "drone"]:
		usa(nome)
		await poe(g.to_global(Vector3(-12, 1.3, 0)), g.to_global(Vector3(0, 1.3, 0)))
		await passa(0.3)
		if nome == "moto":
			await foto("m9_gira")
		var n := g.caiu
		anda(Vector2(0, -0.4))
		await passa(1.5)
		solta()
		var g0: float = jogo.get_node("Camera")._giro
		await passa(1.5)
		ok(absf(angle_difference(g0, jogo.get_node("Camera")._giro)) < 0.15, nome + ": a câmera não gira junto")
		for i in 400:
			await physics_frame
			if g.caiu > n:
				break
		ok(g.caiu > n and g.to_local(d.global_position).distance_to(GiraGira.MACIO) < 8, nome + ": caiu no macio")
		if nome == "moto":
			await passa(0.1)
			await foto("m10_macio")
		await passa(2)
		ok(not d.explodido and d.rodopio == 0.0, nome + ": voltou a dirigir")

	# túnel: as três saídas
	usa("moto")
	var t: Tunel = jogo.get_node("Tunel")
	for k in 3:
		t.ultima = k - 1 if k > 0 else 2
		seed(1)
		while (t.ultima + 1 + randi() % 2) % 3 != k:
			pass
		await poe(t.to_global(Vector3(-16, 1.3, 0)), t.to_global(Vector3(0, 1.3, 0)))
		await passa(0.3)
		if k == 0:
			await foto("m11_tunel")
		anda(Vector2(0, -0.5))
		await passa(1.2)
		solta()
		for i in 700:
			await physics_frame
			if i == 70 and k == 2:
				await foto("m12_canhao")
			if not d.voando_longe and not d.explodido and i > 30:
				break
			if d.explodido and not d.voando_longe and i % 12 == 0:
				await foto("m13_presente")
		await passa(1)
		ok(not d.explodido and d.global_position.y > 9, "túnel: chegou em pé", d.global_position)
	ok(t.chegadas.size() >= 2, "túnel: lugares diferentes", t.chegadas.keys())
