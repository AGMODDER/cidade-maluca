extends SceneTree
# Passa ferramentas/modelos/*.glb (feitos por ferramentas/modela.py) para objetos/modelos/*.res, uma superfície por parte.
#   Godot... --headless --path . --script ferramentas/converte_modelos.gd

const CARROS := [["sedan", "ffc928", "2a2f45"], ["van", "ff7fb0", "fffaf0"], ["sedan", "3f8fe8", "fffaf0"], ["picape", "4cc870", "fffaf0"], ["van", "ff8a1f", "fffaf0"], ["sedan", "9a6bea", "ffc928"], ["picape", "ff5a4a", "ffc928"], ["van", "35bdc8", "ffe27a"]]


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute("res://objetos/modelos")
	var pasta := ProjectSettings.globalize_path("res://ferramentas/modelos/")
	for arq in DirAccess.get_files_at(pasta):
		if arq.get_extension() != "glb":
			continue
		var doc := GLTFDocument.new()
		var estado := GLTFState.new()
		assert(doc.append_from_file(pasta + arq, estado) == OK, arq)
		var cena := doc.generate_scene(estado)
		var velha: Mesh = cena.find_children("*", "MeshInstance3D", true, false)[0].mesh
		var nova := ArrayMesh.new()
		for s in velha.get_surface_count():
			var de := velha.surface_get_arrays(s)
			var a := []
			a.resize(Mesh.ARRAY_MAX)
			for k in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_INDEX]:
				a[k] = de[k]
			var sombra := PackedVector2Array()
			for c: Color in de[Mesh.ARRAY_COLOR]:
				sombra.append(Vector2(1.0 - clampf(c.r * 1.15, 0.0, 1.0), 0))
			a[Mesh.ARRAY_TEX_UV2] = sombra
			nova.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
			nova.surface_set_name(s, velha.surface_get_material(s).resource_name)
		var erro := ResourceSaver.save(nova, "res://objetos/modelos/%s.res" % arq.get_basename(), ResourceSaver.FLAG_COMPRESS)
		print("MODELO ", arq, " partes ", nova.get_surface_count(), " erro ", erro)
		cena.free()
	# os oito carros do trânsito: forma e cores
	var farol := Color("fff2b0")
	for i in CARROS.size():
		var c: Array = CARROS[i]
		var carro := Forma.new().molde(c[0], [Color(c[1]), Color(c[2]), farol if c[0] != "picape" else Color("ff8a1f")]).malha()
		ResourceSaver.save(carro, "res://objetos/carros/%d.res" % i, ResourceSaver.FLAG_COMPRESS)
	quit()
