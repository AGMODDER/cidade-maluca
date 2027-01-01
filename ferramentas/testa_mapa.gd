extends SceneTree
# Confere a cidade convertida com o sf.json: triângulos por grupo, limites e colisão. Sai com 1 se algo diferir.

func _init() -> void:
	var mapa: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("/home/amintas/Projetos/Jogos/feelfpv/sf/out/sf.json"))
	var espera := {}
	for b in mapa.blocos:
		espera[b.g] = espera.get(b.g, 0) + int(b.ni) / 3
	var tem := {"col": 0}
	var chao: AABB
	var raiz: Node = load("res://cidade/cidade.scn").instantiate()
	for m: MeshInstance3D in raiz.find_children("*_*", "MeshInstance3D"):
		var g := String(m.name).get_slice("_", 0)
		for s in m.mesh.get_surface_count():
			tem[g] = tem.get(g, 0) + m.mesh.surface_get_array_index_len(s) / 3
		if g == "base":
			chao = m.mesh.get_aabb() if chao.size == Vector3.ZERO else chao.merge(m.mesh.get_aabb())
	for cam in raiz.formas:
		tem["col"] += load(cam).get_faces().size() / 3
	var erros := 0
	# a versão de longe tem de existir, pesar menos e ocupar o mesmo lugar
	for m: MeshInstance3D in raiz.find_children("perto_*", "MeshInstance3D"):
		var l: MeshInstance3D = raiz.get_node(String(m.name).replace("perto", "longe"))
		var a := m.mesh.get_aabb()
		var b := l.mesh.get_aabb()
		if a.position.distance_to(b.position) > 2.0 or a.end.distance_to(b.end) > 2.0:
			print("LONGE fora do lugar: ", l.name, " ", a, " ", b)
			erros += 1
	print("longe: ", tem.longe, " de ", tem.perto)
	erros += int(tem.longe > tem.perto * 0.6)
	for g in espera:
		print(g, ": ", tem.get(g), " de ", espera[g])
		erros += int(tem.get(g) != espera[g])
	# sf.json: [x mín, z mín, x máx, z máx]; aqui o z é invertido. Árvore pode passar poucos metros da borda.
	var r: Array = mapa.borda
	var achado := [chao.position.x, -chao.end.z, chao.end.x, -chao.position.z]
	print("borda: ", achado, " de ", r)
	for i in 4:
		erros += int(absf(achado[i] - r[i]) > 6.0)
	print("MAPA OK" if erros == 0 else "MAPA COM %d ERROS" % erros)
	raiz.free()
	quit(mini(erros, 1))
