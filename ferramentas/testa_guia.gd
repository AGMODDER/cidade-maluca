extends "res://ferramentas/testa_carro.gd"
# Trânsito que não atravessa o cenário e guia das brincadeiras. PARTE=transito, PARTE=seta ou PARTE=placas.


func _voo() -> void:
	await passa(1)
	match OS.get_environment("PARTE"):
		"transito": await _transito()
		"seta": await _segue_seta()
		"toque": await _toque_leva()
		_:
			await _seta_do_drone()
			await _marca_some()
			await _placas()


func _transito() -> void:
	var tr: Transito = jogo.get_node("Transito")
	var lava: Node3D = jogo.get_node("LavaRapido")
	tr._tempo = 50.0
	usa("carro")
	await poe(lava.to_global(Vector3(20, 1.3, -6)), lava.to_global(Vector3(60, 1.3, -2)))
	var n: Transito.Npc = tr.npcs[0]
	var reta := PackedVector2Array()
	for x in [14.0, 20.0, 30.0, 45.0, 60.0, 80.0]:
		var p := lava.to_global(Vector3(x, 0, 2))
		reta.append(Vector2(p.x, p.z))
	# rampa: sobe, voa e cai de volta
	var r := Fabrica.Rampa.new()
	jogo.add_child(r)
	r.look_at_from_position(lava.to_global(Vector3(34, 0.02, 2)), lava.to_global(Vector3(60, 0.02, 2)))
	await physics_frame
	n.comeca(reta, 10.25)
	var alto := 0.0
	for i in 260:
		await physics_frame
		alto = maxf(alto, n._y - 10.25)
		if alto > 1.7 and alto < 9.0 and i % 200 > 0 and n._vy > 0.0 and r.visible:
			r.visible = true
			await foto("g1_rampa")
			break
	for i in 120:
		await physics_frame
		alto = maxf(alto, n._y - 10.25)
	ok(alto > 2.4 and alto < 5.0, "o carro do trânsito pula a rampa, altura", alto)
	ok(absf(n._y - 10.25) < 0.4, "e volta para a rua", n._y)
	r.queue_free()
	var vento := Fabrica.Vento.new()
	jogo.add_child(vento)
	vento.global_position = lava.to_global(Vector3(34, 0, 2))
	await physics_frame
	n.comeca(reta, 10.25)
	alto = 0.0
	for i in 240:
		await physics_frame
		alto = maxf(alto, n._y - 10.25)
	ok(alto > 4.0, "o vento joga o carro para cima", alto)
	vento.queue_free()
	# 50 s em três bairros: ninguém por dentro de nada sólido
	var q := PhysicsShapeQueryParameters3D.new()
	var caixa := BoxShape3D.new()
	caixa.size = Vector3(1.6, 0.8, 3.0)
	q.shape = caixa
	q.collision_mask = 1
	var dentro := {}
	var vistos := 0
	for onde in [Vector3(-472.7, 11.2, -180.9), Vector3(-230, 11.2, 100), Vector3(-640, 11.2, 60)]:
		await poe(onde, onde + Vector3(20, 0, 20))
		for s in 90:
			await passa(0.18)
			for c_: Transito.Npc in tr.npcs:
				if c_.visible and c_.freeze and c_.tipo != "drone" and c_.global_position.distance_to(onde) < 110.0:
					vistos += 1
					q.transform = Transform3D(c_.global_basis, c_.global_position + Vector3.UP * 0.5)
					if not d.get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty():
						dentro[c_.numero] = dentro.get(c_.numero, 0) + 1
	ok(vistos > 500, "carros conferidos", vistos)
	ok(dentro.is_empty(), "nenhum por dentro de parede, rampa ou brinquedo", dentro)


## Tocou no desenho, já está lá: solto, no chão, de frente, fora de parede; e a corrida já convida.
func _toque_leva() -> void:
	var g: Guia = jogo.get_node("Guia")
	var i := 0
	for nome: String in Guia.LUGARES:
		usa(["carro", "moto", "drone"][i % 3])
		i += 1
		while d.explodido or not c.pode_trocar or not c.botoes.has("lista"):
			await passa(0.1)
		aperta("lista")
		await passa(0.1)
		aperta("l_" + nome)
		var t := Engine.get_physics_frames()
		await physics_frame
		await physics_frame
		while jogo._levando:
			await physics_frame
		t = Engine.get_physics_frames() - t
		await passa(0.8)
		d = jogo.atual
		var e := g._entrada(nome)
		var longe := Vector2(d.global_position.x - e.x, d.global_position.z - e.z).length()
		var b := g._lugar(nome)
		var l: Array = Guia.LUGARES[nome]
		var frente := (-d.global_basis.z).dot((b.to_global(Vector3(l[1], 0, l[2])) - e).normalized())
		ok(longe < 8.0 and absf(d.global_position.y - (10.0 if nome == "CorridaDrone" and c.veiculo != "drone" else e.y)) < 5.0 and frente > 0.7 and not d.explodido and not c.lista, "já está em %s, de %s" % [nome, c.veiculo], [longe, d.global_position.y - e.y, frente, t])
		if b is Corrida:
			ok(c.convite == nome, nome + ": o botão de correr aparece")
		if i % 4 == 1 or nome in ["CorridaDrone", "CorridaCarro", "Lua"]:
			await foto("g7_" + nome)
	# a corrida do drone, de drone, começa na altura do arco
	usa("drone")
	jogo.leva("CorridaDrone")
	while jogo._levando:
		await physics_frame
	await passa(0.5)
	ok(absf(jogo.atual.global_position.y - g._entrada("CorridaDrone").y) < 3.0, "de drone, chega na altura do arco", jogo.atual.global_position.y)
	# no meio da Lua, tocar na lista tira de lá e a gravidade volta
	var lua: Lua = jogo.get_node("Lua")
	usa("carro")
	d = jogo.atual
	await poe(lua.to_global(Lua.CHAO + Vector3(0, 1.5, 10)), lua.to_global(Lua.CHAO))
	lua.na_lua = true
	await passa(0.3)
	ok(d.leve < 1.0, "está leve na Lua")
	jogo.leva("Boliche")
	while jogo._levando:
		await physics_frame
	await passa(0.5)
	ok(not lua.na_lua and d.leve == 1.0 and d.global_position.distance_to(g._entrada("Boliche")) < 8.0, "saiu da Lua pela lista", d.leve)
	# quem explode depois não volta para o bairro de antes
	usa("carro")
	jogo.leva("Futebol")
	while jogo._levando:
		await physics_frame
	var perto := d.global_position
	d.explode()
	while d.explodido:
		await passa(0.1)
	ok(d.global_position.distance_to(perto) < 80.0, "explodiu e voltou por ali", d.global_position.distance_to(perto))


## Marca a rota e dirige só olhando a seta: tem de chegar.
func _segue_seta() -> void:
	var g: Guia = jogo.get_node("Guia")
	ok(g.destino == "" and not g._seta.visible, "começa sem destino")
	usa("carro")
	await poe(Vector3(-472.7, 11.2, -180.9), Vector3(-430, 11.2, -140))
	await passa(0.5)
	aperta("lista")
	await passa(0.2)
	ok(c.lista and c.botoes.size() == Guia.LUGARES.size(), "a lista mostra todos", c.botoes.size())
	await foto("g1_lista")
	toque(5, Vector2(5, 5), true)
	toque(5, Vector2.ZERO, false)
	ok(not c.lista and g.destino == "", "tocar fora fecha")
	var quais: Array = {"1": ["Salto", "PegaRobo"], "2": ["Boliche", "Futebol", "Comilao"], "3": ["CorridaMaluca", "Lua", "Tunel"]}[OS.get_environment("SO")]
	g.vai("Comilao")
	await poe(g._lugar("CorridaCarro").global_position + Vector3.UP, g._lugar("CorridaCarro").to_global(Vector3(20, 1, 0)))
	await passa(0.3)
	ok(g._corrida() == null, "de passagem, o arco não começa a corrida")
	g.vai("Comilao")
	await poe(Vector3(-472.7, 11.2, -180.9), Vector3(-430, 11.2, -140))
	for nome: String in quais:
		while d.explodido or g._corrida():
			if g._corrida() and g._corrida().estado == Corrida.CORRENDO:
				g._corrida()._acaba()
			await passa(0.1)
		await passa(0.1)  # o botão volta um quadro depois da corrida
		solta()
		# sai de uma rua a uns 250 m
		var e := g._entrada(nome)
		var melhor := Vector2.INF
		for p in Veiculo.ruas:
			if melhor == Vector2.INF or absf(p.distance_to(Vector2(e.x, e.z)) - 250.0) < absf(melhor.distance_to(Vector2(e.x, e.z)) - 250.0):
				melhor = p
		await poe(Vector3(melhor.x, 11.4, melhor.y), Vector3(e.x, 11.4, e.z))
		g.vai(nome)
		await passa(0.7)
		ok(g.destino == nome and g.rota().size() > 1, "escolheu " + nome)
		var chegou := await _vai(g, nome)
		ok(chegou, "chegou e a marca sumiu: " + nome, d.global_position)
	ok(dobras > 1 and cedo == 0, "a seta só desdobra depois da curva", [dobras, cedo])
	solta()


## Conta quantas vezes a seta dobrou e quantas falhou: desdobrou com a curva por fazer, ou dobrou de novo logo depois.
var _dobrada := false
var _soltou := -999
var _lado := 0.0
var dobras := 0
var cedo := 0
func olha_seta(seta: MeshInstance3D, v: Veiculo, rua: Vector3) -> void:
	var agora: bool = seta.visible and seta.mesh != Corrida._desenho_seta()
	var t := Engine.get_physics_frames()
	if agora and not _dobrada:
		dobras += 1
		if t - _soltou < 45 and seta.get_meta("lado") == _lado:
			cedo += 1
			print("    piscou em ", v.global_position, " quadros ", t - _soltou, " virar ", seta.get_meta("vira"), " frente ", -v.global_basis.z, " rua ", rua)
	elif _dobrada and not agora and seta.visible and not v.explodido:
		_soltou = t
		_lado = seta.get_meta("lado")
		var falta := (-v.global_basis.z * Vector3(1, 0, 1)).angle_to(rua) if rua else 0.0
		if falta > 0.6:
			cedo += 1
			print("    desdobrou cedo em ", v.global_position, " faltava ", falta)
	_dobrada = agora


func _vai(g: Guia, nome: String) -> bool:
	var atira := false
	var tirou := 0
	for i in 60 * 50:
		await physics_frame
		d = jogo.atual
		if d.explodido:
			continue
		for b in jogo._brinquedos:
			if b is Corrida and b.estado == Corrida.CORRENDO:
				b._acaba()  # só interessa chegar
		if g.destino != nome:
			toque(5, Vector2.ZERO, false)
			return true
		olha_seta(g._seta, d, g._rumo_em(15.0))
		var alvo_ := g.rumo()
		if i % 200 == 80 and tirou < 2:
			tirou += 1
			await foto("g2_%s%d" % [nome, tirou])
		if (c.pisca == "tiro") != atira:
			atira = not atira
			toque(5, c.botoes.tiro.get_center(), atira)
		var ate := angle_difference(d.rotation.y, atan2(-(alvo_ - d.global_position).x, -(alvo_ - d.global_position).z))
		anda(Vector2(clampf(-ate * 2.0, -1, 1), -0.75 if absf(ate) < 0.8 else -0.3))
	return false


## A ponta da seta na tela: x direita, y cima.
func _ponta(g: Guia) -> Vector3:
	return -g._seta.transform.basis.z.normalized()


func _seta_do_drone() -> void:
	var g: Guia = jogo.get_node("Guia")
	usa("drone")
	g.destino = ""
	g.vai("Futebol")
	var e := g._entrada("Futebol")
	# longe, no alto e de frente; quase em cima; de costas
	for q in [["frente", Vector3(0, 30, 220), 0.0], ["baixo", Vector3(0, 60, 50), 0.0], ["costas", Vector3(0, 30, 220), PI - 0.4]]:
		await poe(e + q[1], e + q[1] + Vector3(0, 0, -50).rotated(Vector3.UP, q[2]))
		await passa(1.0)
		var p := _ponta(g)
		match q[0]:
			"frente": ok(absf(p.x) < 0.3 and p.y > -0.3 and p.y < 0.5, "drone: em frente fica deitada", p)
			"baixo": ok(p.y < -0.5 and c.pisca == "descer", "drone: lugar embaixo, seta para baixo e botão pisca", p)
			"costas": ok(absf(p.x) > 0.7, "drone: lugar atrás, manda virar", p)
		await foto("g6_" + q[0])
	usa("carro")
	await poe(Vector3(-472.7, 11.2, -180.9), Vector3(-628, 11.2, -124))
	g.set_physics_process(false)
	for i in 60:
		await physics_frame
		Corrida.aponta(g._seta, jogo.atual, 0.0, 0.0, 0.75, 1.0 / 60)
	var reta := _ponta(g)
	ok(absf(reta.x) < 0.1 and reta.y < 0.7 and -reta.z > reta.y, "carro: em frente fica deitada, não aponta para o céu", reta)
	await foto("g6_carro")
	g.set_physics_process(true)


## A marca do mapa some quando ele chega; na corrida, quando ela larga ou quando ele vai embora sem correr.
func _marca_some() -> void:
	var g: Guia = jogo.get_node("Guia")
	usa("drone")
	for nome: String in Guia.LUGARES:
		while d.explodido:
			await passa(0.1)
		g.destino = ""
		var e := g._entrada(nome)
		await poe(e + Vector3(0, 60, 0), e + Vector3(0, 60, -50))
		g.vai(nome)
		await passa(0.7)
		ok(g.destino == nome, nome + ": marcado, ainda no alto")
		await poe(e + Vector3(0, 14, 0), e + Vector3(0, 14, -50))
		await passa(0.7)
		if g._lugar(nome) is Corrida:
			ok(g.destino == nome, nome + ": perto do arco a marca fica")
			await poe(e + Vector3(90, 60, 60), e + Vector3(200, 60, 60))
			await passa(0.7)
		ok(g.destino == "" and c.destino == "" and g.rota().is_empty() and not g._seta.visible, nome + ": a marca some")


func _placas() -> void:
	var g: Guia = jogo.get_node("Guia")
	jogo.get_node("Tela").visible = false
	var cam := Camera3D.new()
	jogo.add_child(cam)
	cam.current = true
	g.set_physics_process(false)
	var i := 0
	var folha := Node3D.new()
	jogo.add_child(folha)
	for nome: String in Guia.LUGARES:
		var m := MeshInstance3D.new()
		m.mesh = Guia.placa(nome)
		folha.add_child(m)
		m.position = Vector3((i % 7 - 3) * 7.5, 330 - (i / 7) * 8.5, 0)
		m.rotation.y = 0.35
		i += 1
	cam.look_at_from_position(Vector3(0, 321.5, 30), Vector3(0, 321.5, 0))
	await foto("g4_placas")
	# de longe, na rua e do alto
	folha.queue_free()
	cam.look_at_from_position(Vector3(-472, 60, -215), Vector3(-484, 14, -119))
	g.set_physics_process(true)
	await passa(0.3)
	g._seta.visible = false
	await foto("g5_alto")
	ok(g._placas.size() == 18, "uma placa por lugar", g._placas.size())
