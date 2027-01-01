extends SceneTree
# Converte a cidade do mod (sf.json + sf.bin) em arquivos do Godot. Rodar por ferramentas/converte_mapa.sh.
# Passos: "texturas", "materiais", "blocos K N" (parte K de N), "colisao" e "cena".
# Unity -> Godot: z invertido e v = 1 - v. A ordem dos vértices fica igual: o espelho em z já troca a mão do
# sistema, e os dois motores tratam o sentido horário como frente.

const FONTE := "/home/amintas/Projetos/Jogos/feelfpv/sf/out/"
const PROPS_LONGE := 230.0
const COLISAO_LADO := 40.0  # pedaço pequeno, para entrar no jogo sem soluço
const UV_COMPRIMIVEL := 64.0  # acima disso, 16 bits borrariam a textura repetida

var mapa: Dictionary
var bin: FileAccess


func _init() -> void:
	mapa = JSON.parse_string(FileAccess.get_file_as_string(FONTE + "sf.json"))
	bin = FileAccess.open(FONTE + "sf.bin", FileAccess.READ)
	var args := OS.get_cmdline_user_args()
	match args[0]:
		"texturas": texturas()
		"materiais": materiais()
		"blocos": blocos(int(args[1]), int(args[2]))
		"colisao": colisao()
		"cena": cena()
	quit()


func le(pos: int, bytes: int) -> PackedByteArray:
	bin.seek(pos)
	return bin.get_buffer(bytes)


func salva(res: Resource, caminho: String) -> void:
	var erro := ResourceSaver.save(res, caminho, ResourceSaver.FLAG_COMPRESS)
	assert(erro == OK, caminho)


func nome(b: Dictionary) -> String:
	return "%s_%d_%d" % [b.g, b.x, -b.z]


func texturas() -> void:
	for d in ["tex", "mat", "blocos", "colisao"]:
		DirAccess.make_dir_recursive_absolute("res://cidade/" + d)
	for i in mapa.mats.size():
		var m: Dictionary = mapa.mats[i]
		if not m.has("px"):
			continue
		var arq := "res://cidade/tex/%s" % m.tex
		FileAccess.open(arq, FileAccess.WRITE).store_buffer(le(m.px[1], m.px[2]))
		# modo 2 = comprimida na memória de vídeo (ETC2/ASTC no celular)
		FileAccess.open(arq + ".import", FileAccess.WRITE).store_string(
			"[remap]\n\nimporter=\"texture\"\ntype=\"CompressedTexture2D\"\n\n[params]\n\ncompress/mode=2\nmipmaps/generate=true\ndetect_3d/compress_to=0\n")


func materiais() -> void:
	for i in mapa.mats.size():
		var m: Dictionary = mapa.mats[i]
		var s := StandardMaterial3D.new()
		s.albedo_color = Color(m.cor[0], m.cor[1], m.cor[2])
		s.roughness = 0.9
		s.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
		if m.has("px"):
			s.albedo_texture = load("res://cidade/tex/%s" % m.tex)
			assert(s.albedo_texture != null, m.tex)
			s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		if m.alfa:
			s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
			s.alpha_scissor_threshold = 0.4
		salva(s, "res://cidade/mat/%d.res" % i)


func vertices(b: Dictionary) -> PackedVector3Array:
	var f := le(b.p, int(b.nv) * 12).to_float32_array()
	var v := PackedVector3Array()
	v.resize(int(b.nv))
	for i in v.size():
		v[i] = Vector3(f[i * 3], f[i * 3 + 1], -f[i * 3 + 2])
	return v


func blocos(parte: int, partes: int) -> void:
	for n in range(parte, mapa.blocos.size(), partes):
		if mapa.blocos[n].g != "col":
			malha(mapa.blocos[n])


## Junta a colisão de todos os blocos e a reparte em quadrados.
func colisao() -> void:
	var pedacos := {}
	for b in mapa.blocos:
		if b.g != "col":
			continue
		var v := vertices(b)
		var ind := le(b.i, int(b.ni) * 4).to_int32_array()
		for i in range(0, ind.size(), 3):
			var meio := (v[ind[i]] + v[ind[i + 1]] + v[ind[i + 2]]) / 3.0
			var c := Vector2i(floori(meio.x / COLISAO_LADO), floori(meio.z / COLISAO_LADO))
			if not pedacos.has(c):
				pedacos[c] = []
			for d in 3:
				pedacos[c].append(v[ind[i + d]])
	for c: Vector2i in pedacos:
		var forma := ConcavePolygonShape3D.new()
		forma.set_faces(PackedVector3Array(pedacos[c]))
		salva(forma, "res://cidade/colisao/%d_%d.res" % [c.x, c.y])


func malha(b: Dictionary) -> void:
	var v := vertices(b)
	var t := le(b.t, int(b.nv) * 8).to_float32_array()
	var ind := le(b.i, int(b.ni) * 4).to_int32_array()
	var imp := ImporterMesh.new()
	var predios := []
	for s in b.sub:
		var novo := {}
		var vs := PackedVector3Array()
		var us := PackedVector2Array()
		var ns := PackedVector3Array()
		var ix := PackedInt32Array()
		var lo := Vector2.INF
		var hi := -Vector2.INF
		for i in range(int(s[1]), int(s[1]) + int(s[2])):
			var j := ind[i]
			var k: int = novo.get(j, -1)
			if k < 0:
				k = vs.size()
				novo[j] = k
				vs.append(v[j])
				var uv := Vector2(t[j * 2], 1.0 - t[j * 2 + 1])
				if not uv.is_finite():  # 4 superfícies do mapa têm UV inválido
					uv = Vector2.ZERO
				us.append(uv)
				lo = lo.min(uv)
				hi = hi.max(uv)
			ix.append(k)
		var planta: bool = b.g == "base" and mapa.mats[s[0]].alfa
		ns.resize(vs.size())
		for i in range(0, ix.size(), 3):
			var a := vs[ix[i]]
			var nn := (vs[ix[i + 2]] - a).cross(vs[ix[i + 1]] - a)
			for d in 3:
				ns[ix[i + d]] += nn
		for i in ns.size():
			# copa de árvore iluminada por igual, senão cada placa fica com um tom
			ns[i] = Vector3.UP if planta or ns[i].length_squared() < 1e-12 else ns[i].normalized()
		if b.g == "perto":
			predios.append([s[0], vs, us, ix])
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = vs
		arr[Mesh.ARRAY_NORMAL] = ns
		arr[Mesh.ARRAY_TEX_UV] = us
		arr[Mesh.ARRAY_INDEX] = ix
		var faixa := hi - lo
		var flags := Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES if maxf(faixa.x, faixa.y) <= UV_COMPRIMIVEL else 0
		imp.add_surface(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, load("res://cidade/mat/%d.res" % s[0]), "", flags)
	imp.generate_lods(60.0, 25.0, [])
	salva(imp.get_mesh(), "res://cidade/blocos/%s.res" % nome(b))
	if b.g == "perto":
		longe(b, predios)


func longe(b: Dictionary, predios: Array) -> void:
	var simples := preload("res://ferramentas/predio_longe.gd").new()
	var malha_longe := ArrayMesh.new()
	for s in simples.simplifica(predios):
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = s[1]
		arr[Mesh.ARRAY_TEX_UV] = s[2]
		arr[Mesh.ARRAY_NORMAL] = s[3]
		var st := SurfaceTool.new()
		st.create_from_arrays(arr)
		st.index()
		st.optimize_indices_for_cache()
		arr = st.commit_to_arrays()
		malha_longe.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		malha_longe.surface_set_material(malha_longe.get_surface_count() - 1, load("res://cidade/mat/%d.res" % s[0]))
	print("LONGE ", simples.estat, " ", malha_longe.get_faces().size() / 3, " de ", int(b.ni) / 3)
	salva(malha_longe, "res://cidade/blocos/%s.res" % nome(b).replace("perto", "longe"))


func cena() -> void:
	var raiz := Node3D.new()
	raiz.name = "Cidade"
	raiz.set_script(load("res://cidade/cidade.gd"))
	var formas := {}
	for b in mapa.blocos:
		if b.g == "col":
			continue
		var m := MeshInstance3D.new()
		m.name = nome(b)
		m.mesh = load("res://cidade/blocos/%s.res" % nome(b))
		if b.g == "props":
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			# a distância conta até o centro do bloco, que tem 160 m de lado
			m.visibility_range_end = PROPS_LONGE
		elif b.g == "perto":
			# os prédios são cascas com frestas; só com os dois lados a sombra não deixa passar luz
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
		raiz.add_child(m)
		m.owner = raiz
		if b.g == "perto":
			var l: MeshInstance3D = m.duplicate()
			l.name = nome(b).replace("perto", "longe")
			l.mesh = load("res://cidade/blocos/%s.res" % l.name)
			l.visible = false
			raiz.add_child(l)
			l.owner = raiz
	for arq in DirAccess.get_files_at("res://cidade/colisao"):
		var cam := "res://cidade/colisao/" + arq
		var faces: PackedVector3Array = load(cam).get_faces()
		var caixa := AABB(faces[0], Vector3.ZERO)
		for p in faces:
			caixa = caixa.expand(p)
		formas[cam] = Rect2(caixa.position.x, caixa.position.z, caixa.size.x, caixa.size.z)
	raiz.formas = formas
	var mar := MeshInstance3D.new()
	mar.name = "Mar"
	var plano := PlaneMesh.new()
	plano.size = Vector2(12000, 12000)
	var azul := StandardMaterial3D.new()
	azul.albedo_color = Color(0.13, 0.42, 0.6)
	azul.roughness = 0.6
	plano.material = azul
	mar.mesh = plano
	mar.position = Vector3(0, mapa.chao - 3.0, 0)
	mar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	raiz.add_child(mar)
	mar.owner = raiz
	var pacote := PackedScene.new()
	pacote.pack(raiz)
	salva(pacote, "res://cidade/cidade.scn")
	raiz.free()

