extends "res://ferramentas/testa_drone.gd"
# Etapa 3: explosão, volta, os 10 objetos, balões do céu e chuva. Roda como o testa_drone.gd, com janela.

const RUA := Vector3(-472.7, 12.3, -180.9)


func _voo() -> void:
	# 1. limite de clarões e tipos sem repetir
	var t := 1000.0
	var vistos: Array[float] = []
	for i in 400:
		t += 0.05
		if Efeitos.cabe_clarao(t):
			vistos.append(t)
	var pior := 0
	for a in vistos:
		pior = maxi(pior, vistos.filter(func(b): return b >= a and b < a + 0.999).size())
	ok(pior == 3, "no máximo 3 clarões por segundo", pior)
	Efeitos._claroes.clear()
	var repetiu := 0
	var tipos := {}
	for i in 40:
		var antes := Efeitos.ultimo
		Efeitos.explode(Vector3(0, -500, 0))
		repetiu += int(antes == Efeitos.ultimo)
		tipos[Efeitos.ultimo] = true
	ok(repetiu == 0 and tipos.size() == 4, "4 explosões, nunca a mesma seguida", tipos.size())

	await passa(1.5)
	await foto("b1_inicio")
	Efeitos._claroes.clear()
	Efeitos.ultimo = Efeitos.CONFETE
	while true:
		Efeitos.ultimo = Efeitos.CONFETE
		Efeitos._claroes.clear()
		seed(3 + Engine.get_physics_frames())
		var onde := RUA + Vector3(-14, 3, 3)
		Efeitos.explode(onde)
		if Efeitos.ultimo == Efeitos.FOGO:
			break
		await passa(2.5)
	await passa(0.25)
	await foto("b0_fogo1")
	await passa(0.35)
	await foto("b0_fogo2")

	# 2. cada objeto é criado, encaixa no chão e reage
	var lug: Lugares = jogo.get_node("Lugares")
	var nomes := {}
	for l in lug.lugares.slice(0, 10):
		if l.nos.is_empty():
			print("  não coube: ", l.tipo)
			continue
		nomes[l.tipo] = true
		var o: Objeto = l.nos[0]
		ok(o.mexido == 0.0, l.tipo + " parado até alguém mexer")
		var p0 := o.global_position
		o.bate(Vector3(-15, 0, 4), d)
		if l.tipo in ["cones", "caixas", "latas", "carro"]:
			await passa(0.4)
			ok(o.global_position.distance_to(p0) > 1.0, l.tipo + " voou", o.global_position.distance_to(p0))
		ok(o.mexido > 0.0, l.tipo + " reagiu")
		if l.tipo == "vento":
			ok(d.velocity.y > 20, "vento joga para cima", d.velocity.y)
			d.velocity = Vector3.ZERO
	await foto("b2_objetos")
	ok(nomes.size() == 10, "os 10 objetos cabem na frente do início", nomes.keys())
	ok(lug.lugares.size() > 200, "lugares na cidade", lug.lugares.size())

	# 3. sem foguete ele nunca explode e sai sozinho da parede
	var explodiu := 0
	var preso := 0
	for k in 12:
		await poe(RUA + Vector3.UP * 20, RUA + Vector3.UP * 20 + Vector3.FORWARD.rotated(Vector3.UP, k * TAU / 12))
		d.protegido = 0.0
		toque(0, c.centro - Vector2(0, c.raio), true)
		var marco := d.global_position
		var parado := 0
		for i in 420:
			await physics_frame
			explodiu += int(d.explodido)
			parado += 1
			if d.global_position.distance_to(marco) > 6.0:
				marco = d.global_position
				parado = 0
			preso = maxi(preso, parado)
		toque(0, Vector2.ZERO, false)
	ok(explodiu == 0, "sem foguete não explode", explodiu)
	ok(preso < 150, "sai sozinho da parede; maior tempo parado, s", preso / 60.0)

	# com foguete, batida forte explode, volta em 1 s, longe da parede e virado para espaço aberto
	var tempos: Array[float] = []
	var ruins := 0
	var seguidas := 0
	for k in 12:
		await poe(RUA + Vector3.UP * 20, RUA + Vector3.UP * 20 + Vector3.FORWARD.rotated(Vector3.UP, k * TAU / 12))
		d.protegido = 0.0
		d.recarga = 0.0
		toque(0, c.centro - Vector2(0, c.raio), true)
		toque(1, c.botoes.turbo.get_center(), true)
		toque(1, Vector2.ZERO, false)
		var n := 0
		while not d.explodido and n < 300:
			await physics_frame
			n += 1
		toque(0, Vector2.ZERO, false)
		if not d.explodido:
			continue
		if k < 4:
			await passa(0.12)
			await foto("b3_explode%d" % k)
		var q := 0
		while d.explodido:
			await physics_frame
			q += 1
		tempos.append(q / 60.0)
		var livre: float = d._procura(d.global_position, 2.0, 1, 1).size()
		var f := -d.global_basis.z
		if livre > 0 or _tem_parede(d.global_position, d.global_position + f * 20.0):
			ruins += 1
		if k == 0:
			await passa(0.3)
			await foto("b4_voltou")
		d.turbo = 1.0
		d.bateu(f * 40.0, -f)
		d.turbo = 0.0
		seguidas += int(d.explodido)
	ok(tempos.size() >= 5, "batida forte explode", tempos.size())
	ok(tempos.all(func(x): return x < 1.15), "volta em 1 segundo", tempos.max())
	ok(ruins == 0, "volta em lugar livre, virado para espaço aberto", ruins)
	ok(seguidas == 0, "protegido logo que volta", seguidas)
	d.protegido = 0.0
	d.bateu(Vector3(0, 0, -8), Vector3(0, 0, 1))
	ok(not d.explodido and d.velocity.z > 0, "batida fraca só quica", d.velocity)

	# 4. bagunça se arruma quando ninguém olha
	await poe(RUA + Vector3(45, 60, -10), RUA + Vector3(300, 60, -100))
	jogo.get_node("Transito").set_physics_process(false)  # ele derruba coisas de novo
	for l in lug.lugares.slice(0, 10):
		for o in l.nos:
			o.mexido = 0.001
	await passa(3)
	jogo.get_node("Transito").set_physics_process(true)
	var velhos := 0
	for l in lug.lugares.slice(0, 10):
		for o in l.nos:
			velhos += int(o.mexido > 0.0)
	ok(velhos == 0, "arruma sozinho fora da vista", velhos)

	# 5. balões do céu
	var bal: BaloesDoCeu = jogo.get_node("Baloes")
	for i in 4:
		var b: MeshInstance3D = bal.get_child(i)
		await poe(b.position - Vector3(0, 0, 14), b.position)
		bal._antes = d.global_position
		if i == 0:
			await foto("b5_balao")
		toque(0, c.centro - Vector2(0, c.raio), true)
		await passa(0.8)
		toque(0, Vector2.ZERO, false)
		ok(not b.visible, "balão %d estourou" % i)
		await foto("b6_estouro%d" % i)
	var dentro := 0
	for b in bal.get_children():
		var bola := b.global_position as Vector3
		dentro += int(not d._procura(bola, 4.5, 1, 1).is_empty())
	ok(dentro == 0, "nenhum balão dentro de prédio (perto)", dentro)

	# 6. chuva: o botão está assentado no telhado e cada vez cai uma coisa
	var chuva: ChuvaMaluca = jogo.get_node("Chuva")
	await poe(chuva.position + Vector3(22, 9, -8), chuva.position)
	await passa(0.5)
	await foto("b7_botao")
	var r := d.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(chuva.position + Vector3.UP * 30, chuva.position - Vector3.UP * 30, 1))
	ok(r and absf(r.position.y - chuva.position.y) < 0.3, "botão em cima do telhado", r.position.y if r else "sem telhado")
	var antes := -1
	for i in 3:
		await poe(chuva.position + Vector3.UP * 3, chuva.position + Vector3(50, 3, -20))
		await passa(2.5)
		ok(chuva.chovendo > 0 and chuva.coisa != antes, "encostou, choveu " + ChuvaMaluca.COISAS[chuva.coisa])
		antes = chuva.coisa
		await foto("b8_chuva%d" % i)
		var cai := chuva.get_children().filter(func(x): return x is Objeto).size()
		ok(cai > 5 and cai < 90, "coisas caindo", cai)
		await poe(chuva.position + Vector3(40, 20, 0), chuva.position)
		chuva.chovendo = 0.0
