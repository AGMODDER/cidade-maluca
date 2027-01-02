extends "res://ferramentas/testa_drone.gd"
# Etapa 4: carro, troca na hora e as 5 brincadeiras. Com janela, como o testa_drone.gd.
# PARTE=dirige, PARTE=preso ou PARTE=brinca no ambiente roda só uma parte.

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
	var parte := OS.get_environment("PARTE")
	if parte in ["", "dirige"]:
		await _dirige()
	for nome in ["carro", "moto", "drone"]:
		if parte in ["", "lado_" + nome]:
			await _para_o_lado(nome)
	if parte in ["", "preso"]:
		usa("carro")
		await _preso()
	if parte in ["", "brinca"]:
		usa("carro")
		await _brinca()


## Dedo para o lado: vai para aquele lado da tela e segue reto, sem rodar. Num chão liso no céu, longe de paredes.
func _para_o_lado(nome: String) -> void:
	var chao_ := StaticBody3D.new()
	var f := CollisionShape3D.new()
	f.shape = BoxShape3D.new()
	f.shape.size = Vector3(700, 2, 700)
	chao_.add_child(f)
	jogo.add_child(chao_)
	var meio := Vector3(0, 250, -100)
	chao_.global_position = meio
	usa(nome)
	# [dedo, ângulo esperado em graus para a direita]
	for q in [[Vector2(1, 0), 90], [Vector2(-1, 0), -90], [Vector2(0.8, 0.5), 122], [Vector2(-0.95, -0.35), -70]]:
		for embalo in [false, true]:
			solta()
			await poe(meio + Vector3.UP * 3.0, meio + Vector3(0, 3, -50))
			if embalo:
				anda(Vector2(0, -1))
			await passa(1.0)
			var de := d.global_position
			var r0 := d.rotation.y
			# dedo de criança: treme enquanto segura
			var rodou := 0.0
			var antes := r0
			var foi := 0.0
			var passou := 0.0  # metros que ainda andou para a frente antes de virar
			for i in 300:
				anda(q[0].rotated(sin(i * 0.9) * 0.12))
				await physics_frame
				rodou += absf(angle_difference(antes, d.rotation.y))
				antes = d.rotation.y
				passou = maxf(passou, -(d.global_position - de).z)
				if i == 90:
					foi = rad_to_deg(angle_difference(d.rotation.y, r0))
			var ficou := rad_to_deg(angle_difference(d.rotation.y, r0))
			var longe := d.global_position - de
			var para := Vector3.FORWARD.rotated(Vector3.UP, -deg_to_rad(q[1]))
			ok(absf(angle_difference(deg_to_rad(ficou), deg_to_rad(q[1]))) < 0.3 and absf(foi - q[1]) < 25 and rodou < deg_to_rad(absf(q[1])) + 0.6 and longe.normalized().dot(para) > 0.8 and longe.length() > 40.0,
				"%s: dedo a %d graus vai para lá e segue reto%s" % [nome, q[1], ", no embalo" if embalo else ""], [ficou, foi, rad_to_deg(rodou), longe.normalized().dot(para), longe.length()])
			print("PASSOU %s %d %s %.1f m" % [nome, q[1], embalo, passou])
	# para a frente com o dedo torto e tremendo: segue reto
	for torto in [0.2, -0.2]:
		solta()
		await poe(meio + Vector3.UP * 3.0, meio + Vector3(0, 3, -50))
		await passa(0.5)
		var r1 := d.rotation.y
		for i in 180:
			anda(Vector2(0, -1).rotated(torto + sin(i * 0.9) * 0.12))
			await physics_frame
		ok(absf(angle_difference(r1, d.rotation.y)) < 0.05, nome + ": dedo torto para a frente vai reto", rad_to_deg(angle_difference(r1, d.rotation.y)))
	# sem levantar o dedo, da direita para a esquerda: volta para o outro lado
	await poe(meio + Vector3.UP * 3.0, meio + Vector3(0, 3, -50))
	anda(Vector2(1, 0))
	await passa(2)
	var g := d.rotation.y
	anda(Vector2(-1, 0))
	await passa(2)
	ok(absf(angle_difference(g, d.rotation.y) - PI / 2) < 0.3, nome + ": do lado direito para o esquerdo", angle_difference(g, d.rotation.y))
	solta()
	await passa(1)
	anda(Vector2(0, 1))
	await passa(1.5)
	ok(d.velocity.dot(-d.global_basis.z) < -5.0, nome + ": para trás ainda é ré", d.velocity.dot(-d.global_basis.z))
	solta()
	chao_.queue_free()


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
	aperta("moto")
	await physics_frame
	await physics_frame
	aperta("drone")
	await physics_frame
	await physics_frame
	ok(jogo.atual == dr and dr.velocity.distance_to(antes) < 4, "virou drone na mesma velocidade", dr.velocity.length() * 3.6)
	d = dr
	solta()
	await passa(1)
	ok(dr.global_position.y > 11.8, "drone sobe sozinho até a altura mínima", dr.global_position.y)

	# 4. trava da troca numa disputa
	jogo.get_node("Obra").prende_troca = true
	await passa(0.1)
	ok(not c.botoes.has("carro"), "disputa: botões da troca somem")
	jogo.get_node("Obra").prende_troca = false
	await passa(0.1)
	ok(c.botoes.has("carro"), "acabou: voltam")
	for qual: String in Controles.VEICULOS:
		usa(qual)
		ok(Controles.VEICULOS.all(func(v): return c.botoes.has(v) == (v != qual)), qual + ": botões só dos outros dois")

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


func _preso() -> void:
	var av := Vector3(-472.7, 11.2, -180.9)
	# nunca fica preso: 16 direções a fundo, mudando o volante, com a cidade toda em volta
	var presos := 0
	var fundo := 1e9
	for k in (range(0, 16, 2) if OS.get_environment("SO") == "pares" else range(1, 16, 2) if OS.get_environment("SO") == "impares" else range(16)):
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
	var o: Obra = jogo.get_node("Obra")
	for vez in 3:
		usa(["carro", "moto", "drone"][vez])
		await perto_de(o, Vector3(-28, 1.5, 0))
		if vez == 0:
			await foto("c5_obra")
		# em zigue-zague, encostando em cada carga
		for i in Obra.PECAS:
			await poe(o.to_global(o._lugar(i) + Vector3(-3, 1.5, 0)), o.to_global(o._lugar(i) + Vector3(0, 1.5, 0)))
			anda(Vector2(0, -0.3))
			await passa(0.5)
			solta()
		ok(o.levando.size() == Obra.PECAS, "obra: pegou as cargas de " + d.name, o.levando.size())
		await foto("c5_carga%d" % vez)
		await poe(o.to_global(Vector3(6, 1.5, 0)), o.to_global(Vector3(16, 1.5, 0)))
		await passa(4.5)
		ok(o.construiu == vez + 1, "obra: ficou pronta: " + Obra.FORMATOS[vez], o.construiu)
		await poe(o.to_global(Vector3(2, 1.5, -1)), o.to_global(Vector3(16, 4, 0)))
		await passa(0.3)
		await foto("c5_" + Obra.FORMATOS[vez])
		for i in 1200:
			await physics_frame
			if o.postas == 0:
				break
		ok(o.postas == 0 and o._cargas.all(func(m): return m.visible), "obra: as cargas voltaram")
	usa("carro")

	var l: LavaRapido = jogo.get_node("LavaRapido")
	var vistas := {}
	for i in 5:
		await perto_de(l, Vector3(-26, 1.5, 0))
		if i == 0:
			await foto("c6_lava")
		var u := l.ultima
		anda(Vector2(0, -0.5))
		await passa(0.9)
		if i == 0:
			await foto("c6_lama")
			ok(l._sujo, "lava-rápido: sujou na lama")
		for k in 300:
			await physics_frame
			if l.onde().x > 9.5:
				break
		solta()
		await passa(0.5)
		ok(l.ultima != u, "lava-rápido mudou: " + l.ultima)
		if not vistas.has(l.ultima):
			vistas[l.ultima] = true
			await foto("c6_" + l.ultima)
		await passa(0.2)

	ok(l.lavou == 5, "lava-rápido: entrou sujo e saiu limpo", l.lavou)
	var t: Tinta = l.tinta
	v.tira_fantasia()
	await poe(t.to_global(Vector3(-3, 1.5, -2.3)), t.to_global(Vector3(0, 1.5, -2.3)))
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

	var q: Surpresas = jogo.get_node("Surpresas")
	for i in Surpresas.CAIXAS:
		var k := q._caixas[i].position
		await poe(q.to_global(k + Vector3(-5, 1.5, 0)), q.to_global(k + Vector3(0, 1.5, 0)))
		if i == 0:
			await foto("c7_surpresas")
		anda(Vector2(0, -0.35))
		for n in 90:
			await physics_frame
			if q.abriu > i:
				break
		solta()
		await passa(0.7)
		await foto("c7_" + Surpresas.BICHOS.keys()[i])
	ok(q.abriu == 6 and q.vistos.size() == 6, "surpresas: os 6 bichos", q.vistos.keys())
	await poe(q.to_global(Vector3(-30, 1.5, 0)), q.to_global(Vector3(0, 1.5, 0)))
	await passa(8)
	ok(q._caixas.all(func(x): return x.get_meta("t") <= 0.0), "surpresas: as caixas fecharam")

	var f: Futebol = jogo.get_node("Futebol")
	await perto_de(f, Vector3(-10, 1.5, 0))
	await foto("c8_futebol")
	for g in f._goleiros:
		g.set_meta("tonto", 30.0)  # com ele tonto, entra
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

	# [onde está o goleiro, para onde vai a bola, entra?]
	await poe(f.to_global(Vector3(-6, 1.5, 6)), f.to_global(Vector3(16, 1.5, 0)))
	for caso in [[0.0, 0.0, false], [-2.5, 3.0, true], [3.4, -2.0, true], [-3.0, -3.0, false]]:
		while f._esperando:
			await physics_frame
		f.gols = 0
		f.defesas = 0
		f.bola.acorda()
		f.bola.global_position = f.to_global(Vector3(4, f.bola.raio + 0.1, caso[1]))
		f._goleiros[0].position.z = caso[0]
		f._goleiros[0].set_meta("tonto", 0.0)
		f._tempo = asin(caso[0] / 3.6) / 0.9
		f.bola.linear_velocity = f.global_basis * Vector3(17, 1, 0)
		for i in 90:
			await physics_frame
			if f.defesas + f.gols > 0:
				break
		await passa(0.15)
		await foto("c9_goleiro%d" % (caso[1] + 5))
		ok((f.gols > 0) == caso[2] and (f.defesas > 0) != caso[2], "futebol: goleiro em %.0f, bola em %.0f" % [caso[0], caso[1]], "gols %d, defesas %d, bola em %s" % [f.gols, f.defesas, f.bola.position])
		if not caso[2]:
			# logo depois ele está tonto
			f.bola.global_position = f.to_global(Vector3(8, f.bola.raio + 0.1, caso[1]))
			f.bola.linear_velocity = f.global_basis * Vector3(17, 1, 0)
			await passa(1.2)
			ok(f.gols == 1, "futebol: tonto, a próxima entra")
		await passa(2.5)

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
	var de_pe := func(): return range(10).all(func(i): return b.pinos[i].transform.is_equal_approx(b._casa[i]))
	for i in 600:
		await physics_frame
		if de_pe.call():
			break
	ok(de_pe.call(), "boliche: montou de novo; distância do carro", b.onde().length())
