extends "res://ferramentas/testa_drone.gd"
# Etapa 4: carro, troca na hora e as 5 brincadeiras. Com janela, como o testa_drone.gd.
# PARTE=dirige ou PARTE=brinca no ambiente roda só metade.

var v: Carro
var dr: Drone


func aperta(b: String) -> void:
	toque(5, c.botoes[b].get_center(), true)
	toque(5, Vector2.ZERO, false)


## Controla quem estiver em uso: poe() e o resto da base usam `d`.
func usa(nome: String) -> void:
	jogo.troca(nome)
	d = jogo.atual


func anda(p: Vector2) -> void:
	toque(0, c.centro + p * c.raio, true)


func solta() -> void:
	toque(0, Vector2.ZERO, false)


func _voo() -> void:
	dr = d
	v = jogo.get_node("Carro")
	await passa(1)
	if OS.get_environment("PARTE") != "brinca":
		await _dirige()
	if OS.get_environment("PARTE") != "dirige":
		usa("carro")
		await _brinca()


func _dirige() -> void:
	var av := Vector3(-472.7, 11.2, -180.9)
	var ca := Vector3(-628, 11.2, -124)
	# 1. troca no ar: mesma posição e velocidade, e mergulho rápido
	await poe(Vector3(-472.7, 290, -180.9), Vector3(-472.7, 290, -400))
	anda(Vector2(0, -1))
	aperta("turbo")
	await passa(1.2)
	var antes := d.velocity
	var onde := d.global_position
	aperta("carro")
	await physics_frame
	await physics_frame
	ok(jogo.atual == v and v.visible and not dr.visible, "trocou na hora, no ar")
	ok(v.velocity.slide(Vector3.UP).distance_to(antes) < 3.0, "manteve a velocidade do foguete", v.velocity.length() * 3.6)
	ok(v.global_position.distance_to(onde) < 2.5 and v.turbo > 1.0, "manteve o lugar e o foguete ligado", v.turbo)
	solta()
	d = v
	var n := 0
	var pior := 0.0
	while not v.is_on_floor() and n < 900:
		await physics_frame
		n += 1
		pior = minf(pior, v.velocity.y)
		if n == 150:
			await foto("c1_mergulho")
	ok(pior < -45, "mergulho rápido, km/h", pior * 3.6)
	ok(n < 480, "chegou embaixo em segundos", n / 60.0)
	await passa(1.5)
	ok(not v.explodido and v.global_position.y > 9, "pousou inteiro, altura", v.global_position.y)
	await foto("c2_pousou")

	# 2. dirigir
	await poe(av, ca)
	await passa(0.5)
	await foto("c3_parado")
	# rua sem rampa de vento no caminho, que jogaria o carro para cima
	var lava: Node3D = jogo.get_node("LavaRapido")
	await poe(lava.to_global(Vector3(10, 1.2, 0)), lava.to_global(Vector3(60, 1.2, 0)))
	anda(Vector2(0, -1))
	await passa(1.9)
	ok(absf(v.velocity.length() * 3.6 - 80) < 6, "80 km/h", v.velocity.length() * 3.6)
	await foto("c4_andando")
	solta()
	await passa(1.9)
	ok(v.velocity.length() < 0.5, "soltou, para", v.velocity)
	await poe(av, ca)
	var r0 := v.rotation.y
	anda(Vector2(1, 0))
	await passa(1)
	ok(v.velocity.length() > 5 and angle_difference(r0, v.rotation.y) < -0.4, "só para o lado anda e vira à direita", angle_difference(r0, v.rotation.y))
	solta()
	await poe(av, ca)
	anda(Vector2(0, 0.6))
	await passa(1)
	ok(v.velocity.dot(-v.global_basis.z) < -7, "ré", v.velocity.length() * 3.6)
	solta()
	aperta("buzina")
	await passa(0.1)
	ok(Som._eu._vozes.any(func(x): return x.stream == Som._eu._sons.buzina[0]), "buzina toca")

	# 3. do carro para o drone, andando
	await poe(av, ca)
	anda(Vector2(0, -1))
	await passa(1.3)
	antes = v.velocity
	aperta("drone")
	await physics_frame
	await physics_frame
	ok(jogo.atual == dr and dr.velocity.distance_to(antes) < 4, "virou drone na mesma velocidade", dr.velocity.length() * 3.6)
	d = dr
	solta()
	await passa(1)
	ok(dr.global_position.y > 11.8, "drone sobe sozinho até a altura mínima", dr.global_position.y)

	# 4. trava da troca numa disputa
	jogo.get_node("Piano").prende_troca = true
	await passa(0.1)
	ok(not c.botoes.has("carro"), "disputa: botões da troca somem")
	jogo.get_node("Piano").prende_troca = false
	await passa(0.1)
	ok(c.botoes.has("carro"), "acabou: voltam")

	# 5. mar: volta para a rua
	usa("carro")
	await poe(Vector3(-472.7, 30, -1040), Vector3(-472.7, 30, -2000))
	v._rastro.clear()
	v.global_position = Vector3(-300, 6, -1180)
	await passa(0.1)
	n = 0
	while v.explodido and n < 400:
		await physics_frame
		n += 1
	await passa(1.5)
	ok(v.global_position.y > 9 and v.is_on_floor(), "caiu no mar, voltou para a rua", v.global_position)

	# 6. nunca fica preso: 16 direções a fundo, mudando o volante, com a cidade toda em volta
	var presos := 0
	var fundo := 1e9
	for k in 16:
		await poe(av, av + Vector3.FORWARD.rotated(Vector3.UP, k * TAU / 16))
		var marco := v.global_position
		var parado := 0
		for i in 480:
			anda(Vector2(sin(k + i * 0.01) * 0.5, -1))
			await physics_frame
			fundo = minf(fundo, v.global_position.y)
			if v.global_position.distance_to(marco) > 2.5:
				marco = v.global_position
				parado = 0
			parado += 1
			presos = maxi(presos, parado)
		solta()
	ok(presos < 200, "nunca preso; maior tempo parado, s", presos / 60.0)
	ok(fundo > 8.5, "nunca afunda", fundo)


func perto_de(b: Brincadeira, local: Vector3) -> void:
	await poe(b.to_global(local), b.to_global(Vector3(0, local.y, local.z)))
	await passa(0.4)


func _brinca() -> void:
	var p: Piano = jogo.get_node("Piano")
	await perto_de(p, Vector3(-24, 1.5, 0))
	await foto("c5_piano")
	anda(Vector2(0, -0.35))
	var notas := {}
	for i in 240:
		await physics_frame
		if p.tocada >= 0:
			notas[p.tocada] = true
	solta()
	ok(notas.size() == 10, "piano: as 10 teclas", notas.size())

	var l: LavaRapido = jogo.get_node("LavaRapido")
	var vistas := {}
	for i in 5:
		await perto_de(l, Vector3(-17, 1.5, 0))
		if i == 0:
			await foto("c6_lava")
		var u := l.ultima
		anda(Vector2(0, -0.5))
		await passa(2.6)
		solta()
		await passa(0.5)
		ok(l.ultima != u, "lava-rápido mudou: " + l.ultima)
		if not vistas.has(l.ultima):
			vistas[l.ultima] = true
			await foto("c6_" + l.ultima)
		await passa(0.2)

	var t: Tinta = jogo.get_node("Tinta")
	v.tira_fantasia()
	await perto_de(t, Vector3(-32, 1.5, -2.8))
	anda(Vector2(0, -0.4))
	await passa(3)
	solta()
	ok(t.pintadas > 20, "tinta: marcas na rua", t.pintadas)
	await passa(0.5)
	v.look_at_from_position(v.global_position, t.global_position + Vector3(0, v.global_position.y - t.global_position.y, 0))
	await passa(1)
	await foto("c7_tinta")
	usa("drone")
	var m := t.pintadas
	anda(Vector2(0, -1))
	await passa(1.2)
	solta()
	ok(t.pintadas > m, "tinta: o drone pinga", t.pintadas - m)
	usa("carro")

	var f: Futebol = jogo.get_node("Futebol")
	await perto_de(f, Vector3(-10, 1.5, 0))
	await foto("c8_futebol")
	anda(Vector2(0, -1))
	await passa(1.0)
	solta()
	for i in 180:
		await physics_frame
		if f.gols > 0:
			break
	ok(f.gols == 1, "futebol: gol", f.gols)
	await passa(0.2)
	await foto("c9_gol")
	await passa(3)
	ok(is_instance_valid(f.bola) and f.bola.position.length() < 5, "futebol: a bola volta diferente", f._tipo)

	var b: Boliche = jogo.get_node("Boliche")
	await perto_de(b, Vector3(-26, 1.5, 0))
	await foto("c10_boliche")
	anda(Vector2(0, -1))
	await passa(1.9)
	await foto("c11_strike")
	await passa(1.5)
	solta()
	await passa(6)
	ok(b.derrubou >= 6, "boliche: derrubou", b.derrubou)
	await passa(1.5)
	ok(range(10).all(func(i): return b.pinos[i].transform.is_equal_approx(b._casa[i])), "boliche: montou de novo")
