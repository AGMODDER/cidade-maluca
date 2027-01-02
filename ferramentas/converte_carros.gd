extends SceneTree
# NÃO USAR: os carros agora vêm de ferramentas/converte_modelos.gd. Fica só para voltar aos antigos.
# Carros CC0 do mod (sf.json, extra.modelos) -> objetos/carros/N.res, com o centro embaixo, no chão.
const FONTE := "/home/amintas/Projetos/Jogos/feelfpv/sf/out/"
const QUAIS := [0, 1, 2, 3, 5, 8, 10, 14]

func _init() -> void:
	DirAccess.make_dir_recursive_absolute("res://objetos/carros")
	var mapa: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FONTE + "sf.json"))
	var bin := FileAccess.open(FONTE + "sf.bin", FileAccess.READ)
	for n in QUAIS.size():
		var m: Dictionary = mapa.extra.modelos[QUAIS[n]]
		bin.seek(m.p)
		var p := bin.get_buffer(int(m.nv) * 12).to_float32_array()
		bin.seek(m.t)
		var t := bin.get_buffer(int(m.nv) * 8).to_float32_array()
		bin.seek(m.i)
		var ix := bin.get_buffer(int(m.ni) * 4).to_int32_array()
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in ix:
			st.set_uv(Vector2(t[i * 2], 1.0 - t[i * 2 + 1]))
			st.add_vertex(Vector3(p[i * 3] - m.cx[0], p[i * 3 + 1] - m.cx[1] + m.tam[1] / 2.0, -(p[i * 3 + 2] - m.cx[2])))
		st.generate_normals()
		st.index()
		st.set_material(load("res://cidade/mat/%d.res" % int(mapa.extra.mat)))
		ResourceSaver.save(st.commit(), "res://objetos/carros/%d.res" % n, ResourceSaver.FLAG_COMPRESS)
	quit()
