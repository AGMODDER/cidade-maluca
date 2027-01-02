extends "res://ferramentas/testa_carro.gd"
# Etapa 7. PARTE=corridas (as quatro, virando para onde a seta aponta) ou PARTE=viva (trânsito, passageiro, trem, cama elástica e Lua).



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
			print("    piscou em ", v.global_position)
	elif _dobrada and not agora and seta.visible and not v.explodido:
		_soltou = t
		_lado = seta.get_meta("lado")
		var falta := (-v.global_basis.z * Vector3(1, 0, 1)).angle_to(rua) if rua else 0.0
		if falta > 0.6:
			cedo += 1
			print("    desdobrou cedo em ", v.global_position, " faltava ", falta)
	_dobrada = agora


func _voo() -> void:
	await passa(1)
	if OS.get_environment("PARTE") == "corridas":
		for nome: String in jogo.CORRIDAS if OS.get_environment("SO") == "" else OS.get_environment("SO").split(" "):
			await _corrida(nome)
	elif OS.get_environment("PARTE") == "leva":
		await _leva()
	elif OS.get_environment("PARTE") == "fujao":
		await _fujao()
	elif OS.get_environment("PARTE") == "lua":
		await _lua()
	else:
		await _viva()


func _corrida(nome: String) -> void:
	var k: Corrida = jogo.get_node(nome)
	usa("carro" if nome == "CorridaMoto" else "drone" if nome == "CorridaDrone" else "moto")
	await poe(k.to_global(Vector3(-16, 1.2, 0)), k.to_global(Vector3(0, 1.2, 0)))
	await passa(0.4)
	await foto("r_%s_0" % nome)
	anda(Vector2(0, -0.4))
	var arco := c.convite == nome
	for i in 240:
		await physics_frame
		arco = arco or c.convite == nome
		if k.onde().x > 6.0:
			break
	solta()
	ok(k.estado == Corrida.PARADA and arco, nome + ": passar pelo arco só convida, não começa")
	await passa(0.3)
	await foto("r_%s_convite" % nome)
	aperta("aceita")
	for i in 5:
		await physics_frame
	ok(k.estado == Corrida.LARGADA and jogo.veiculos[k.tipo] == jogo.atual, nome + ": o arco larga no veículo certo")
	d = jogo.atual
	await physics_frame
	await physics_frame
	ok(not c.botoes.has("carro"), nome + ": troca travada")
	anda(Vector2(0, -1))
	var t := 0
	var bateu := 0
	var antes := false
	var longe := 0.0
	var fotos := 0
	var livre := -1
	var era := d
	var torto := 0.0
	var trocas := []
	var aperta_altura := ""
	var ponta := Vector3.ZERO
	var pulo := 0.0
	var alta := 0.0
	var menor := INF
	var quebrou := []
	var reta := 0
	var avisos := 0
	while k.estado in [Corrida.LARGADA, Corrida.CORRENDO] and t < 60 * 150:
		await physics_frame
		t += 1
		d = jogo.atual
		if d != era:
			trocas.append(c.veiculo)
			era = d
		if k.estado == Corrida.CORRENDO:
			if livre < 0:
				# torto de propósito: o jogo não pode endireitar por ele
				livre = 0
				d.rotation.y += 0.3
				torto = d.rotation.y
			livre += 1
			var nova: Vector3 = -k._seta.transform.basis.z.normalized()
			if livre > 30 and not d.explodido:
				pulo = maxf(pulo, ponta.angle_to(nova))
				if k._seta.mesh == Corrida._desenho_seta():
					reta = reta + 1  # acabou de trocar de desenho: ainda está deitando
					if reta > 30:
						alta = maxf(alta, nova.y)
				else:
					reta = 0
			avisos += int(k._seta.mesh == Corrida._desenho_curva(1.0) or k._seta.mesh == Corrida._desenho_curva(-1.0))
			ponta = nova
			for s: float in k.obstaculos:
				# contra a parede ele segue em frente, sem ficar batendo e voltando
				if absf(s + 10.0 - k.andou) < 9.0 and k.obstaculos[s] != "moto" and k.obstaculos[s] not in quebrou:
					if k._pista.get_children().any(func(o): return o is Objeto and o.mexido > 0.0 and o.global_position.distance_to(k.ponto(s)) < 45.0):
						quebrou.append(k.obstaculos[s])
				if k.obstaculos[s] != "moto" and absf(s - k.andou) < 15.0 and not d.explodido:
					menor = minf(menor, d.velocity.dot(k.rumo(k.andou)))
			olha_seta(k._seta, d, k.rumo(k.andou + 15.0))
			if livre == 12:
				ok(absf(angle_difference(torto, d.rotation.y)) < 0.02, nome + ": não vira sozinho")
				ok(k._seta.visible and k.falta() < -0.1, nome + ": a seta manda voltar para a direita", k.falta())
			if livre == 90 and nome == "CorridaDrone":
				toque(3, Vector2.ZERO, false)
				aperta_altura = ""
				await passa(0.5)  # nenhum dedo nos botões de subir e descer
				var y0 := d.global_position.y
				await passa(1)
				ok(d.global_position.y - y0 > 3.0, nome + ": a altura é com o jogo", d.global_position.y - y0)
			if livre > 12 and c.pisca != aperta_altura:
				aperta_altura = c.pisca
				toque(3, c.botoes[aperta_altura].get_center() if aperta_altura else Vector2.ZERO, aperta_altura != "")
			if livre > 12:
				anda(Vector2(clampf(-k.falta() * 2.0, -1.0, 1.0), -1))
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
	ok(pulo < 0.2, nome + ": a seta não pula", pulo)
	ok(cedo == 0 and dobras <= (k._cantos.size() + 1) * k.voltas, nome + ": a seta só desdobra depois da curva", [dobras, cedo, k._cantos.size()])
	dobras = 0
	cedo = 0
	_dobrada = false
	ok(avisos > 60, nome + ": a seta dobrada avisa as curvas", avisos)
	if nome == "CorridaDrone":
		ok(alta < 0.85, nome + ": a seta não aponta para o céu", alta)
	if not k.obstaculos.is_empty():
		ok(menor > 5.0, nome + ": drone e carro atravessam a parede sem voltar", menor)
		ok(quebrou == ["drone", "carro"], nome + ": drone e carro quebram a parede", quebrou)
		ok(trocas == ["drone", "carro", "moto"], nome + ": trocou sozinho nos obstáculos", trocas)
	ok(longe < 60, nome + ": rivais sempre por perto", longe)
	if k.chegadas == 0:
		print("    parou em ", k.andou, " ", d.global_position)
	solta()
	await passa(1.5)
	await foto("r_%s_fim" % nome)
	ok(c.premio.mostrou.get(nome, 0) == k.chegadas, nome + ": troféu na chegada")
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

	var todas := Fabrica.cria("caixas", RandomNumberGenerator.new())
	var caixa: Objeto = todas.pop_front()
	caixa.pilha = []
	for o: Node in todas:
		o.free()
	jogo.add_child(caixa)
	caixa.global_position = d.global_position + Vector3(0, 0, 6)
	await passa(0.1)
	for vez in 2:
		var antes_ := caixa.mexido
		Objeto.atropela(d, caixa.global_position, Vector3(0, 0, 11))
		ok(caixa.mexido > antes_, "trânsito e rivais derrubam a caixa, vez %d" % (vez + 1))
		caixa.mexido -= 2.0
		await passa(0.1)
	caixa.queue_free()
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
	anda(Vector2(0.8, -0.6))  # rodar sem parar é só com o dedo na diagonal
	await passa(4)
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
		for i in 400:
			await physics_frame
			if q.onde().x > 23.0:
				break
		solta()
	await foto("v5_trem")
	ok(q.fila.size() >= 10, "engatou a fila", q.fila.size())
	solta()
	d.explode()
	await passa(0.5)
	ok(q.fila.is_empty() and q.espalhou == 1, "bateu, espalhou")
	await foto("v6_espalha")
	await passa(4)
	ok(q._voando.is_empty(), "as coisas voltaram ao lugar")
	while d.explodido:
		await physics_frame
	await poe(q.to_global(Vector3(-34, 1.2, 4.2)), q.to_global(Vector3(0, 1.2, 4.2)))
	anda(Vector2(0, -0.3))
	await passa(3)
	solta()
	ok(q.fila.size() > 0 and c.botoes.has("solta"), "com carrinhos atrás, o botão de soltar aparece", q.fila.size())
	await foto("v6_botao")
	aperta("solta")
	await passa(0.2)
	ok(q.fila.is_empty() and not c.botoes.has("solta"), "o botão solta os carrinhos")
	await passa(4)

	# a estação: os carrinhos descem, dançam e voltam
	await poe(q.to_global(Vector3(-34, 1.2, 4.2)), q.to_global(Vector3(0, 1.2, 4.2)))
	anda(Vector2(0, -0.4))
	for i in 600:
		await physics_frame
		if q.onde().x > 23.0:
			break
	solta()
	await poe(q.to_global(Vector3(22, 1.2, 0)), q.to_global(Vector3(34, 1.2, 0)))
	await foto("v6_estacao")
	anda(Vector2(0, -0.3))
	for i in 300:
		await physics_frame
		if q.desceram:
			break
	solta()
	ok(q.desceram >= 4 and q.fila.is_empty(), "trem: desceram na estação", q.desceram)
	await passa(2)
	await foto("v6_danca")
	await passa(11)
	ok(q._na_estacao.is_empty() and q._coisas[1].global_position.distance_to(q.to_global(q._casa(1))) < 0.5, "trem: e voltaram para o lugar")

	var s: CamaElastica = jogo.get_node("CamaElastica")
	for quem in ["carro", "moto", "drone"]:
		usa(quem)
		var n_ := s.voou
		await passa(3.2)
		await poe(s.to_global(Vector3(-14, 1.2, 0)), s.to_global(Vector3(0, 1.2, 0)))
		if quem == "carro":
			await foto("v7_cama")
		anda(Vector2(0, -0.4))
		for i in 200:
			await physics_frame
			if s._pulo >= 0:
				break
		solta()
		var topo := 0.0
		for i in 1100:
			await physics_frame
			topo = maxf(topo, s.onde().y)
			if i == 500 and quem != "drone":
				await foto("v8_cama_" + quem)
			if s.voou > n_ and not d.explodido:
				break
		ok(s.voou == n_ + 1 and topo > 27.0 and s.onde().x > 18.0, "cama elástica: pulou alto e saiu longe, " + quem, [topo, s.onde()])


func _lua() -> void:
	var l: Lua = jogo.get_node("Lua")
	for quem in ["moto", "carro", "drone"]:
		usa(quem)
		var n_ := l.viagens
		var v_ := l.voltou
		await passa(5)
		ok(l.viagens == n_, "Lua: parado na plataforma depois de descer, não sobe de novo")
		await poe(l.to_global(Vector3(-12, 1.2, 0)), l.to_global(Vector3(0, 1.2, 0)))
		await passa(4.2)
		await poe(l.to_global(Vector3(-12, 1.2, 0)), l.to_global(Vector3(0, 1.2, 0)))
		if quem == "moto":
			await foto("v10_base")
		anda(Vector2(0, -0.35))
		for i in 150:
			await physics_frame
			if l.viagens > n_:
				break
		solta()
		if quem == "moto":
			await passa(5)
			await foto("v11_sobe")
		for i in 1200:
			await physics_frame
			if l.na_lua:
				break
		await passa(0.6)
		ok(l.na_lua and not d.explodido and d.leve < 1.0, "Lua: pousou e está solto, " + quem, [l.na_lua, d.explodido, d.leve, l.viagens, d.global_position, l.onde()])
		await foto("v12_lua_" + quem)
		var cratera: Vector3 = Lua.CHAO + Lua.CRATERAS[2]
		var m_ := l.pulos
		await poe(l.to_global(cratera + Vector3(0, 1.5, 9)), l.to_global(cratera + Vector3(0, 1.5, 0)))
		anda(Vector2(0, -0.35))
		for i in 200:
			await physics_frame
			if l.pulos > m_:
				break
		solta()
		var alto_ := 0.0
		for i in 150:
			await physics_frame
			alto_ = maxf(alto_, l.to_local(d.global_position).y - Lua.ALTO)
			if i == 80:
				await foto("v13_pulo_" + quem)
		ok(l.pulos > m_ and (quem == "drone" or alto_ > 12.0), "Lua: a cratera joga para cima, " + quem, alto_)
		# sempre em frente: a beirada vira ele sozinha
		if quem == "moto":
			anda(Vector2(0, -1))
			var longe_ := 0.0
			for i in 900:
				await physics_frame
				var h := l.to_local(d.global_position) - Lua.CHAO
				longe_ = maxf(longe_, Vector2(h.x, h.z).length())
			solta()
			ok(l.na_lua and longe_ < Lua.LARGO + 9.0, "Lua: 15 s acelerando sem cair", longe_)
		ok(not l._motor.playing, "Lua: o motor calou na chegada")
		if quem == "moto":
			for e in l._estrelas:
				if e not in l.juntas:
					await poe(e.global_position + Vector3.DOWN * 0.5, l._lua.global_position)
					await passa(0.15)
			ok(l.festas == 1, "Lua: juntou as 8 estrelas e teve festa", l.juntas.size())
			await passa(1.2)
			await foto("v13_festa")
			await passa(6)
			ok(l.juntas.size() < 3, "Lua: as estrelas voltaram", l.juntas.size())
			await foto("v13_estrelas")
		if l.na_lua:
			var saida: Vector3 = Lua.CHAO + Lua.SAIDA
			await poe(l.to_global(saida + Vector3(0, 1.5, -12)), l.to_global(saida + Vector3(0, 1.5, 0)))
			if quem == "moto":
				await foto("v13_saida")
			anda(Vector2(0, -0.35))
			for i in 200:
				await physics_frame
				if not l.na_lua:
					break
			solta()
		await passa(4)
		if quem == "moto":
			await foto("v14_desce")
		for i in 900:
			await physics_frame
			if not d.explodido:
				break
		ok(l.voltou == v_ + 1 and not d.explodido and d.global_position.y < 14 and d.leve == 1.0, "voltou da Lua, " + quem, d.global_position.y)


## Lixo, sorvete, bichinhos e guincho, com os três veículos, dirigindo de verdade por cima de cada coisa.
func _leva() -> void:
	for quem in ["carro", "moto", "drone"]:
		usa(quem)
		var x: Lixo = jogo.get_node("Lixo")
		await passa_por(x, range(Lixo.QUANTOS).map(func(i): return x._lugar(i)))
		ok(x.levando.size() == Lixo.QUANTOS or x.engoliu > 0, "lixo: juntou, " + quem, x.levando.size())
		await foto("n1_lixo_" + quem)
		await poe(x.to_global(Vector3(9, 1.5, 2.5)), x.to_global(Vector3(18, 1.5, 1)))
		await ate(func(): return x.limpou > 0, 500)
		ok(x.limpou == 1, "lixo: o caminhão engoliu tudo, " + quem, x.engoliu)
		await passa(0.4)
		await foto("n2_limpo_" + quem)
		await poe(x.to_global(Vector3(-32, 1.5, 0)), x.to_global(Vector3(0, 1.5, 0)))
		await ate(func(): return x.engoliu == 0, 700)
		ok(x.engoliu == 0 and x._cargas.all(func(c): return c.visible), "lixo: sujou de novo")
		x.limpou = 0

		var s: Sorvete = jogo.get_node("Sorvete")
		await poe(s.to_global(Vector3(-30, 1.5, 0)), s.to_global(Vector3(0, 1.5, 0)))
		await foto("n3_sorvete_" + quem)
		anda(Vector2(0, -0.3))
		await ate(func(): return s.onde().x > -8.0, 400)
		await foto("n4_pilha_" + quem)
		ok(s.levando.size() >= 4, "sorvete: pegou na barraca, " + quem, s.levando.size())
		await ate(func(): return s.onde().x > 30.0, 600)
		solta()
		await passa(0.8)
		ok(s.serviu == 1, "sorvete: todos ganharam passando reto, " + quem, s.servidos)
		await poe(s.to_global(Vector3(-16, 1.5, 0)), s.to_global(Vector3(0, 1.5, 0)))
		await foto("n5_felizes_" + quem)
		await ate(func(): return s.servidos == 0, 700)
		ok(s.servidos == 0, "sorvete: recomeçou")
		s.serviu = 0

		var b: Bichinhos = jogo.get_node("Bichinhos")
		await passa_por(b, range(Bichinhos.QUANTOS).map(func(i): return b._lugar(i)))
		ok(b.levando.size() == 3, "bichinhos: os três subiram, " + quem, b.levando.size())
		await foto("n6_bichos_" + quem)
		await poe(b.to_global(Vector3(-4, 1.5, 0)), b.to_global(Vector3(20, 1.5, 0)))
		anda(Vector2(0, -0.3))
		await ate(func(): return b.onde().x > 32.0, 600)
		solta()
		await passa(0.8)
		ok(b.em_casa == 1, "bichinhos: todos em casa, " + quem, b.em_casa_agora())
		await poe(b.to_global(Vector3(-15, 1.5, 0)), b.to_global(Vector3(20, 1.5, 0)))
		await foto("n7_casa_" + quem)
		await ate(func(): return b.em_casa_agora() == 0, 700)
		ok(b.em_casa_agora() == 0, "bichinhos: outros três se perderam", b._quem(0))
		b.em_casa = 0

		var g: Guincho = jogo.get_node("Guincho")
		await poe(g.to_global(Vector3(-32, 1.5, 1)), g.to_global(Vector3(0, 1.5, 1)))
		await ate(func(): return not g._ocupado, 600)
		await foto("n8_quebrado_" + quem)
		anda(Vector2(0, -0.3))
		await ate(func(): return g.puxando, 400)
		ok(g.puxando, "guincho: engatou, " + quem)
		await ate(func(): return g.onde().x > 2.0, 400)
		await foto("n9_puxa_" + quem)
		ok(g._carro.position.distance_to(g.onde()) < 9.0, "guincho: o carro vem atrás", g._carro.position.distance_to(g.onde()))
		await ate(func(): return g._ocupado, 500)
		solta()
		await passa(1.0)
		await foto("n9_oficina_" + quem)
		await ate(func(): return g.consertou > 0, 300)
		ok(g.consertou == 1, "guincho: consertou, " + quem)
		g.consertou = 0


func ate(pronto: Callable, quadros: int) -> void:
	for i in quadros:
		await physics_frame
		if pronto.call():
			return


func passa_por(b: Brincadeira, pontos: Array) -> void:
	for p: Vector3 in pontos:
		await poe(b.to_global(p + Vector3(-5, 1.5, 0)), b.to_global(p + Vector3(0, 1.5, 0)))
		anda(Vector2(0, -0.3))
		await passa(0.6)
		solta()


## O bicho aparece do nada à frente, foge pelas ruas e é alcançado dirigindo atrás dele, com os três veículos.
func _fujao() -> void:
	var f: Fujao = jogo.get_node("Fujao")
	var g: Guia = jogo.get_node("Guia")
	var so := OS.get_environment("SO")
	for quem: String in [so, so]:
		usa(quem)
		var alto := 11.5 if quem != "drone" else 20.0
		await poe(Vector3(-300, alto, -330), Vector3(-340, alto, -290))
		# uma rua qualquer, longe de todas as brincadeiras
		var tr: Transito = jogo.get_node("Transito")
		for via in tr._vias:
			var m := via[0]
			if via[0].distance_to(via[-1]) > 80.0 and not tr.ruins.has(Transito.chave(via)) and jogo.RUAS.values().all(func(r): return Vector2(r[0].x, r[0].z).distance_to(m) > 100.0) and not tr.saidas(via).is_empty():
				await poe(Vector3(m.x, alto, m.y), Vector3(via[1].x, alto, via[1].y))
				break
		await passa(1)
		ok(g._aqui == "", "fujão: lugar sem brincadeira", g._aqui)
		var era := f.pegou
		f.espera = 0.0
		await ate(func(): return f.vivo, 200)
		ok(f.vivo, "fujão: apareceu, " + quem, f.tipo)
		ok((quem == "drone") == (f.tipo == "drone"), "fujão: dá para alcançar", f.tipo)
		var nasce := f.global_position
		await passa(0.5)
		await foto("f1_aparece_" + quem)
		var perto := INF
		var segundos := 0.0
		while f.vivo and segundos < 50.0:
			var d := f.global_position - alvo().global_position
			var giro := wrapf(atan2(-d.x, -d.z) - alvo().global_rotation.y, -PI, PI)
			anda(Vector2(clampf(-giro * 1.5, -1, 1), -1.0 if absf(giro) < 0.9 else -0.4))
			await physics_frame
			segundos += 1.0 / 60.0
			perto = minf(perto, d.length())
			if absf(segundos - 2.5) < 0.005:
				await foto("f2_foge_" + quem)
		solta()
		ok(f.pegou == era + 1 and segundos > 9.0, "fujão: alcançou, mas deu trabalho, " + quem, "%.1f s, %.0f m de onde apareceu" % [segundos, nasce.distance_to(f.global_position)])
		await passa(1.2)
		await foto("f3_pegou_" + quem)
		await passa(4)
		ok(not f.visible and f.espera > 20.0, "fujão: foi embora e volta depois", f.espera)
		f.espera = INF
	if so != "carro":
		return
	# parado, sem ir atrás: some sozinho; com um lugar marcado, não aparece
	f.espera = 0.0
	await ate(func(): return f.vivo, 200)
	await ate(func(): return not f.vivo, 60 * 95)
	ok(not f.vivo and not f.visible, "fujão: quem não quer ir não precisa")
	g.vai("Obra")
	f.espera = 0.0
	await passa(3)
	ok(not f.vivo, "fujão: não atrapalha quem vai a um lugar")


func alvo() -> Veiculo:
	return d
