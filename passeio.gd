extends Node
# Só para medir: visita cada brincadeira e corre as 4 corridas sozinho, no aparelho. Liga com o arquivo passeio.txt, que ferramentas/passeia.sh põe só na versão de medir.

const VOLTAS := [["Obra", "carro", -28, "aranha"], ["LavaRapido", "carro", -18, "hulk"], ["Surpresas", "moto", -30, "capitao"], ["Futebol", "carro", -10, "et"], ["Boliche", "carro", -26, "ferro"],
	["Salto", "moto", -30, "thor"], ["Lixo", "moto", -30, ""], ["Sorvete", "carro", -30, ""], ["Bichinhos", "moto", -30, ""], ["Guincho", "carro", -30, ""], ["Tunel", "moto", -16, "batman"], ["PegaRobo", "carro", -38, "thor"], ["Comilao", "moto", 34, "flash"], ["Bombeiro", "moto", -46, ""],
	["Demolicao", "carro", -26, ""], ["Trem", "moto", -34, ""], ["CamaElastica", "carro", -24, "pantera"], ["Lua", "moto", -12, ""],
	["CorridaDrone", "drone", -14, ""], ["CorridaCarro", "carro", -14, ""], ["CorridaMoto", "moto", -14, "thor"], ["CorridaMaluca", "carro", -14, ""]]


func _ready() -> void:
	var j := get_parent()
	var c: Controles = j.get_node("Tela/Controles")
	await get_tree().create_timer(2).timeout
	var so := FileAccess.get_file_as_string("res://passeio.txt").strip_edges().split(" ", false)
	for v in VOLTAS:
		if not so.is_empty() and v[0] not in so:
			continue
		while j.atual.explodido or j._brinquedos.any(func(x): return x is Corrida and x.estado != Corrida.PARADA):
			await get_tree().physics_frame
		c.direcao = Vector2.ZERO
		j.troca(v[1])
		j.heroi(v[3])
		var b: Node3D = j.get_node(v[0])
		if b is Corrida:
			c.aceitou = v[0]
		var d: Veiculo = j.atual
		d.set_physics_process(false)
		d.look_at_from_position(b.to_global(Vector3(v[2], 1.4, 0.01)), b.to_global(Vector3(v[2] + (9 if v[2] < 0 else -9), 1.4, 0)))
		j.get_node("Camera").encaixa()
		await get_tree().physics_frame
		while not j.get_node("Cidade").pronta():
			await get_tree().physics_frame
		d.set_physics_process(true)
		await get_tree().create_timer(0.5).timeout
		var pior := 0.0
		var lentos := 0
		var n := 0
		var fim := Time.get_ticks_msec() + int({"Salto": 9000, "Tunel": 6000, "Lua": 25000, "CamaElastica": 14000}.get(v[0], 5000))
		while (b.chegadas == 0 and Time.get_ticks_msec() < fim + 75000) if b is Corrida else Time.get_ticks_msec() < fim:
			c.direcao = Vector2(0, 1)
			if b is Corrida and b.estado == Corrida.CORRENDO:
				c.direcao = Vector2(clampf(-b.falta() * 2.0, -1.0, 1.0), 1).normalized()
			await get_tree().process_frame
			var ms := get_process_delta_time() * 1000.0
			pior = maxf(pior, ms)
			lentos += int(ms > 17.5)
			c._tiro = v[3] != "" or v[0] in ["PegaRobo", "Bombeiro"]  # mede com tiro também
			n += 1
		print("MEDIDA %s: %d quadros, %d acima de 17,5 ms, pior %.1f ms, calculo %.1f ms%s" % [v[0], n, lentos, pior, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0, " chegou" if b is Corrida and b.chegadas else ""])
	c.direcao = Vector2.ZERO
	print("MEDIDA fim do passeio")
