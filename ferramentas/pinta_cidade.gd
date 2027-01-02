extends SceneTree
# Pinta rua, calçada de tijolinho e grama, troca as árvores de papel por árvores redondas e põe nuvens. Os prédios ficam com a foto de verdade (pedido do usuário).
# Rodar uma vez, depois de ferramentas/converte_mapa.sh. Precisa de janela: com --headless as árvores saem sem posição.
#   Godot... --path . --script ferramentas/pinta_cidade.gd

const TIJOLO := ["d98a6a", "f0ab8c"]  # calçada de tijolinho
const GRAMA := ["5ecb52", "92e866"]
const FOLHAS := ["45c258", "ffac3c", "ff88b4"]

# números dos materiais em cidade/mat/, conferidos um a um na foto de cada
const M_RUA := [113, 121, 125, 120, 111, 123, 122, 124]
const M_ARVORE := [56, 58]
const M_TRONCO := 57  # o tronco vem na árvore nova

const CELULA := 160.0
const ATE := 650.0  # metros até onde as árvores aparecem


func _initialize() -> void:
	for i: int in M_RUA + [112, 82]:
		var arq := "res://cidade/mat/%d.res" % i
		var velho: Material = load(arq)
		var foto: Texture2D = velho.albedo_texture if velho is StandardMaterial3D else velho.get_shader_parameter("foto")
		if foto:
			_grava(_material(i, foto), arq)
	var cidade: Node = load("res://cidade/cidade.scn").instantiate()
	for forma: String in cidade.formas:
		var corpo := StaticBody3D.new()
		var no := CollisionShape3D.new()
		no.shape = load(forma)
		corpo.add_child(no)
		root.add_child(corpo)
	for i in 3:
		await physics_frame
	_arvores(cidade)
	_tira_soltas(cidade)
	cidade.free()
	quit()


func _grava(r: Resource, arq: String) -> void:
	var erro := ResourceSaver.save(r, arq, ResourceSaver.FLAG_COMPRESS)
	assert(erro == OK, arq)


func _material(i: int, foto: Texture2D) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.set_shader_parameter("foto", foto)
	if i in M_RUA:
		m.shader = load("res://visual/rua.gdshader")
		return m
	m.shader = load("res://visual/cidade.gdshader")
	var cores := TIJOLO
	var faixa := Vector2(0.3, 0.65)
	var borra := 1.0
	if i == 82:
		cores = GRAMA
		faixa = Vector2(0.2, 0.6)
		borra = 3.0
	m.set_shader_parameter("escuro", Color(cores[0]))
	m.set_shader_parameter("claro", Color(cores[1]))
	m.set_shader_parameter("faixa", faixa)
	m.set_shader_parameter("borra", borra)
	return m


## Acha cada árvore pelos pedaços de papel que formam a copa, tira o papel da malha e grava as novas em cidade/enfeites.scn.
func _arvores(cidade: Node) -> void:
	var troncos: Array[Vector3] = []
	var achadas := {}  # canto de 7 m -> [menor ponto, maior ponto, tipo]
	for no: MeshInstance3D in cidade.find_children("*", "MeshInstance3D", true, false):
		if not no.mesh is ArrayMesh:
			continue
		var malha: ArrayMesh = no.mesh
		var mudou := false
		for s in range(malha.get_surface_count() - 1, -1, -1):
			var numero := int(malha.surface_get_material(s).resource_path.get_file().get_basename())
			if numero == M_TRONCO:
				for p0 in malha.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]:
					troncos.append(no.transform * p0)
				malha.surface_remove(s)
				mudou = true
				continue
			var tipo := M_ARVORE.find(numero)
			if tipo < 0:
				continue
			for p0 in malha.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]:
				var p: Vector3 = no.transform * p0
				var qual: Variant = null
				for k: Vector2 in achadas:
					if k.distance_to(Vector2(p.x, p.z)) < 7.0:
						qual = k
						break
				if qual == null:
					achadas[Vector2(p.x, p.z)] = [p, p, tipo]
				else:
					achadas[qual] = [achadas[qual][0].min(p), achadas[qual][1].max(p), tipo]
			malha.surface_remove(s)
			mudou = true
		if mudou:
			assert(malha.resource_path.get_extension() == "res", malha.resource_path)
			_grava(malha, malha.resource_path)
	if achadas.is_empty():
		print("ARVORES já trocadas")
		return
	var celulas := {}
	for k: Vector2 in achadas:
		var a: Array = achadas[k]
		# o pé é o do tronco: a copa de papel começa metros acima do chão
		var pe: float = a[0].y
		for p in troncos:
			if Vector2(p.x, p.z).distance_to(k) < 7.0:
				pe = minf(pe, p.y)
		pe = _chao(a[0].lerp(a[1], 0.5), pe)
		var alta: float = a[1].y - pe
		if alta < 2.0:
			continue
		var meio: Vector3 = (a[0] + a[1]) / 2.0
		var cor: int = 2 if int(absf(meio.x) * 3.0) % 5 == 0 else a[2]
		var c := [int(floorf(meio.x / CELULA)), int(floorf(meio.z / CELULA)), cor]
		if not celulas.has(c):
			celulas[c] = []
		celulas[c].append(Transform3D(Basis(Vector3.UP, meio.x) * Basis.from_scale(Vector3.ONE * alta * 1.02), Vector3(meio.x, pe - 0.1, meio.z)))
	var raiz := Node3D.new()
	raiz.name = "Enfeites"
	var copas := FOLHAS.map(func(f): return Forma.new().molde("arvore", [Color(f), Color.WHITE, Color.WHITE]).malha())
	for c: Array in celulas:
		var centro := Vector3((c[0] + 0.5) * CELULA, 10.0, (c[1] + 0.5) * CELULA)
		var n := _varias(copas[c[2]], celulas[c].map(func(t: Transform3D): return t.translated(-centro)))
		n.position = centro
		n.visibility_range_end = ATE
		raiz.add_child(n)
		n.owner = raiz
	var nuvens := _nuvens()
	raiz.add_child(nuvens)
	nuvens.owner = raiz
	var pacote := PackedScene.new()
	pacote.pack(raiz)
	_grava(pacote, "res://cidade/enfeites.scn")
	print("ARVORES ", achadas.size(), " em ", celulas.size(), " grupos")
	raiz.free()


## Tira as caixinhas de botão que o mapa deixou no ar, ao lado dos postes sem encostar.
func _tira_soltas(cidade: Node) -> void:
	var tiradas := 0
	for no: MeshInstance3D in cidade.find_children("props_*", "MeshInstance3D", true, false):
		var malha: ArrayMesh = no.mesh
		for s in range(malha.get_surface_count() - 1, -1, -1):
			if malha.surface_get_material(s).resource_path.get_file() != "0.res":
				continue
			var dados := malha.surface_get_arrays(s)
			var ilhas := _ilhas(dados)
			var fica := PackedInt32Array()
			var antes := tiradas
			for a in ilhas:
				var caixa: AABB = a[0]
				var sozinha: bool = caixa.size[caixa.get_longest_axis_index()] < 0.6 and not ilhas.any(func(b): return b != a and caixa.grow(0.12).intersects(b[0]))
				if sozinha:
					tiradas += 1
				else:
					fica.append_array(a[1])
			if tiradas == antes:
				continue
			var material := malha.surface_get_material(s)
			malha.surface_remove(s)
			if not fica.is_empty():
				dados[Mesh.ARRAY_INDEX] = fica
				malha.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, dados)
				malha.surface_set_material(malha.get_surface_count() - 1, material)
			_grava(malha, malha.resource_path)
	print("SOLTAS ", tiradas)


## Pedaços da malha que não se ligam: [[caixa, índices], ...].
func _ilhas(dados: Array) -> Array:
	var v: PackedVector3Array = dados[Mesh.ARRAY_VERTEX]
	var ix: PackedInt32Array = dados[Mesh.ARRAY_INDEX]
	var dono := {}  # canto -> ilha
	var ilhas := {}
	for t in range(0, ix.size(), 3):
		var cantos := [v[ix[t]].snappedf(0.001), v[ix[t + 1]].snappedf(0.001), v[ix[t + 2]].snappedf(0.001)]
		var junta := {}
		for c in cantos:
			if dono.has(c):
				junta[dono[c]] = true
		var nova := [cantos.duplicate(), PackedInt32Array([ix[t], ix[t + 1], ix[t + 2]])]
		for k in junta:
			nova[0].append_array(ilhas[k][0])
			nova[1].append_array(ilhas[k][1])
			ilhas.erase(k)
		ilhas[t] = nova
		for c in nova[0]:
			dono[c] = t
	return ilhas.values().map(func(i):
		var caixa := AABB(i[0][0], Vector3.ZERO)
		for c in i[0]:
			caixa = caixa.expand(c)
		return [caixa, i[1]])


## Altura do chão em volta do tronco (o próprio tronco também é sólido, por isso a volta e não o meio).
func _chao(meio: Vector3, pe: float) -> float:
	var achou := []
	for i in 8:
		var p := Vector3(meio.x + cos(i * TAU / 8) * 1.3, pe + 2.5, meio.z + sin(i * TAU / 8) * 1.3)
		var r := root.world_3d.direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p, p + Vector3.DOWN * 8.0))
		if not r.is_empty():
			achou.append(r.position.y)
	if achou.is_empty():
		print("SEM CHÃO ", meio)
		return pe
	achou.sort()
	return achou[achou.size() / 2]


## Bem acima do teto do drone, para ele nunca atravessar uma.
func _nuvens() -> MultiMeshInstance3D:
	var sorte := RandomNumberGenerator.new()
	sorte.seed = 5
	var onde := []
	for i in 56:
		var a := i * 2.4
		var d := 250.0 + 2100.0 * i / 56.0
		var t := sorte.randf_range(90, 210)
		onde.append(Transform3D(Basis(Vector3.UP, PI / 2 - a) * Basis.from_scale(Vector3(t, t * 0.75, t)), Vector3(cos(a) * d, sorte.randf_range(400, 640), sin(a) * d)))
	var malha := Forma.new().molde("nuvem", [Color.WHITE, Color.WHITE, Color.WHITE]).malha()
	var algodao := StandardMaterial3D.new()
	algodao.roughness = 1.0
	algodao.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	algodao.disable_fog = true
	malha.surface_set_material(0, algodao)
	var n := _varias(malha, onde)
	n.name = "Nuvens"
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return n


func _varias(malha: Mesh, onde: Array) -> MultiMeshInstance3D:
	var m := MultiMesh.new()
	m.transform_format = MultiMesh.TRANSFORM_3D
	m.mesh = malha
	m.instance_count = onde.size()
	for i in onde.size():
		m.set_instance_transform(i, onde[i])
	assert(m.buffer.size() > 0, "rodar com janela")
	var n := MultiMeshInstance3D.new()
	n.multimesh = m
	return n
