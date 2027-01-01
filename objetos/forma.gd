class_name Forma
extends RefCounted
# Junta formas simples coloridas numa malha só, para cada brinquedo custar um desenho.

static var _tinta: StandardMaterial3D
var _v := PackedVector3Array()
var _n := PackedVector3Array()
var _c := PackedColorArray()
var _i := PackedInt32Array()


static func tinta() -> StandardMaterial3D:
	if _tinta == null:
		_tinta = StandardMaterial3D.new()
		_tinta.vertex_color_use_as_albedo = true
		_tinta.vertex_color_is_srgb = true
		_tinta.roughness = 0.4
		_tinta.albedo_color = Color(1.35, 1.35, 1.35)  # brinquedo continua vivo na sombra dos prédios
	return _tinta


func poe(m: Mesh, cor: Color, onde := Vector3.ZERO, tam := Vector3.ONE, giro := Vector3.ZERO) -> Forma:
	return soma(m, Transform3D(Basis.from_euler(giro) * Basis.from_scale(tam), onde), cor)


func soma(m: Mesh, t: Transform3D, cor: Color) -> Forma:
	var nb := t.basis.inverse().transposed()
	var a: Array = m.get_mesh_arrays() if m is PrimitiveMesh else m.surface_get_arrays(0)
	var base := _v.size()
	# em bloco: ponto por ponto, a abertura levava 10 s a mais no tablet. A malha guarda só a direção da normal, então não precisa normalizar
	_v.append_array(t * (a[Mesh.ARRAY_VERTEX] as PackedVector3Array))
	_n.append_array(Transform3D(nb, Vector3.ZERO) * (a[Mesh.ARRAY_NORMAL] as PackedVector3Array))
	if a[Mesh.ARRAY_COLOR]:
		_c.append_array(a[Mesh.ARRAY_COLOR])
	else:
		var cores := PackedColorArray()
		cores.resize(_v.size() - base)
		cores.fill(cor)
		_c.append_array(cores)
	var ordem: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	for k in ordem.size():
		ordem[k] += base
	_i.append_array(ordem)
	return self


## Um veículo inteiro numa malha só, nas cores do herói: para trânsito e rivais.
static func modelo(tipo: String, heroi: String) -> Mesh:
	return Fabrica.malha("modelo_%s_%s" % [tipo, heroi], func():
		var v: Veiculo = load("res://veiculos/%s.tscn" % tipo).instantiate()
		if heroi:
			v.cores = v.cores.duplicate()
			v.cores.assign(Herois.LISTA[heroi].cores)
		v._monta()
		v._fogo.free()
		var corpo: Node3D = v.get_node("Corpo")
		var f := Forma.new()
		for m: MeshInstance3D in corpo.find_children("*", "MeshInstance3D", true, false):
			var t := m.transform
			var pai := m.get_parent()
			while pai != corpo:
				t = pai.transform * t
				pai = pai.get_parent()
			f.soma(m.mesh, t, m.material_override.albedo_color if m.material_override else Color.WHITE)
		v.free()
		return f.malha())


func bola(cor: Color, onde: Vector3, tam: Vector3) -> Forma:
	var m := SphereMesh.new()
	m.radial_segments = 20
	m.rings = 10
	return poe(m, cor, onde, tam)


func caixa(cor: Color, onde: Vector3, tam: Vector3, giro := Vector3.ZERO) -> Forma:
	return poe(BoxMesh.new(), cor, onde, tam, giro)


func tubo(cor: Color, onde: Vector3, baixo: float, cima: float, alto: float, giro := Vector3.ZERO) -> Forma:
	var m := CylinderMesh.new()
	m.bottom_radius = baixo
	m.top_radius = cima
	m.height = alto
	m.radial_segments = 20
	m.rings = 1
	return poe(m, cor, onde, Vector3.ONE, giro)


func anel(cor: Color, onde: Vector3, dentro: float, fora: float, achata := 1.0) -> Forma:
	var m := TorusMesh.new()
	m.inner_radius = dentro
	m.outer_radius = fora
	m.rings = 24
	m.ring_segments = 10
	return poe(m, cor, onde, Vector3(1, achata, 1))


func malha() -> ArrayMesh:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = _v
	a[Mesh.ARRAY_NORMAL] = _n
	a[Mesh.ARRAY_COLOR] = _c
	a[Mesh.ARRAY_INDEX] = _i
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	m.surface_set_material(0, tinta())
	return m
