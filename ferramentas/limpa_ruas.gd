extends SceneTree
# Confere, com a cidade toda sólida, por onde o trânsito passa sem atravessar nada, e guarda em cidade/vias_ruins.json.
# Rodar de novo se mudar o mapa ou o lugar de uma brincadeira:
#   Godot... --path . --resolution 640x360 --script ferramentas/limpa_ruas.gd
var espaco: PhysicsDirectSpaceState3D
var q := PhysicsShapeQueryParameters3D.new()


func _initialize() -> void:
	var jogo: Node3D = load("res://principal.tscn").instantiate()
	root.add_child(jogo)
	RenderingServer.render_loop_enabled = false
	var cidade := jogo.get_node("Cidade")
	while not cidade.pronta():
		await physics_frame
	for i in 120:
		await physics_frame
	cidade.set_physics_process(false)
	for cam: String in cidade.formas:
		if not cidade._corpos.has(cam):
			var no := CollisionShape3D.new()
			no.shape = load(cam)
			var corpo := StaticBody3D.new()
			corpo.add_child(no)
			cidade.add_child(corpo)
	# as brincadeiras de longe também assentam no chão
	for b in jogo._brinquedos:
		if b is Brincadeira and b is not Corrida:
			var v: Vector3 = b.global_position
			b.global_position.y = 10.2 if v.y < 15 else v.y
	await physics_frame
	await physics_frame
	espaco = root.get_world_3d().direct_space_state
	var caixa := BoxShape3D.new()
	caixa.size = Vector3(1.9, 1.5, 3.6)
	q.shape = caixa
	q.collision_mask = 1
	# o que é só desenho também conta, na altura de um carro
	for m: MeshInstance3D in cidade.find_children("*", "MeshInstance3D", true, false):
		if not ["base", "perto", "longe"].any(func(n): return String(m.name).begins_with(n)):
			marca(m, "cidade")
	for b in jogo._brinquedos:
		if b is Brincadeira:
			for m: MeshInstance3D in b.find_children("*", "MeshInstance3D", true, false):
				if m.mesh:
					marca(m, b.name)
	var t: Transito = jogo.get_node("Transito")
	t.ruins.clear()
	var ruins := {}
	for via in t._vias:
		if bate(via) >= 0 or toca(via):
			ruins[Transito.chave(via)] = true
	var curvas := 0
	for via in t._vias:
		for outra in t.saidas(via):
			curvas += 1
			var c := Transito.curva(via, outra)
			if bate(c) >= 0 or toca(c):
				ruins[Transito.chave(via, outra)] = true
	print("ruas ", t._vias.size(), ", esquinas ", curvas, ", ruins ", ruins.size())
	FileAccess.open("res://cidade/vias_ruins.json", FileAccess.WRITE).store_string(JSON.stringify(ruins.keys()))
	quit()


var celulas := {}


func marca(m: MeshInstance3D, nome: String) -> void:
	var f := m.mesh.get_faces()
	var g := m.global_transform
	for i in range(0, f.size(), 3):
		var a := g * f[i]
		var b := g * f[i + 1]
		var c := g * f[i + 2]
		if maxf(a.y, maxf(b.y, c.y)) < 10.9 or minf(a.y, minf(b.y, c.y)) > 12.2:
			continue
		for par in [[a, b], [b, c], [c, a]]:
			var n := maxi(1, ceili(par[0].distance_to(par[1]) / 0.4))
			for k in n + 1:
				var p: Vector3 = par[0].lerp(par[1], float(k) / n)
				if p.y > 10.9 and p.y < 12.2:
					celulas[Vector2i(roundi(p.x * 2), roundi(p.z * 2))] = nome


func toca(via: PackedVector2Array) -> Dictionary:
	var r := {}
	for i in via.size() - 1:
		var n := maxi(1, ceili(via[i].distance_to(via[i + 1]) / 0.5))
		for k in n:
			var p := via[i].lerp(via[i + 1], float(k) / n)
			for x in range(-2, 3):
				for z in range(-2, 3):
					var quem: String = celulas.get(Vector2i(roundi(p.x * 2) + x, roundi(p.y * 2) + z), "")
					if quem:
						r[quem] = true
	return r


## Índice do primeiro trecho em que um carro encosta em algo; -1 = livre.
func bate(via: PackedVector2Array) -> int:
	for i in via.size() - 1:
		var d := via[i + 1] - via[i]
		var n := maxi(1, ceili(d.length() / 1.5))
		for k in n:
			var p := via[i] + d * k / n
			q.transform = Transform3D(Basis(Vector3.UP, atan2(-d.x, -d.y)), Vector3(p.x, 11.75, p.y))
			if not espaco.intersect_shape(q, 1).is_empty():
				return i
	return -1
