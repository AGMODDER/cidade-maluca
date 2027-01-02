class_name Forma
extends RefCounted
# Junta formas simples coloridas numa malha só, para cada brinquedo custar um desenho.

const TINTA := preload("res://visual/plastico.tres")
## Cores das partes dos modelos do Blender que não mudam com o herói; "x_rrggbb" diz a própria cor.
const PARTES := {"E": Color("2a2f45"), "W": Color("fffaf0"), "L": Color.WHITE, "R": Color("ff4b3e"), "G": Color("3a5f8f")}
const VOLTA := 20  # lados de um tubo

static var _quina := []  # o que é igual em toda caixa: cantos, normais e triângulos
var _v := PackedVector3Array()
var _n := PackedVector3Array()
var _c := PackedColorArray()
var _u := PackedVector2Array()  # UV2, x = o quanto o canto é escondido da luz
var _i := PackedInt32Array()


func poe(m: Mesh, cor: Color, onde := Vector3.ZERO, tam := Vector3.ONE, giro := Vector3.ZERO) -> Forma:
	return soma(m, Transform3D(Basis.from_euler(giro) * Basis.from_scale(tam), onde), cor)


func soma(m: Mesh, t: Transform3D, cor: Color, parte := 0) -> Forma:
	var nb := t.basis.inverse().transposed()
	var a: Array = m.get_mesh_arrays() if m is PrimitiveMesh else m.surface_get_arrays(parte)
	var base := _v.size()
	# em bloco: ponto por ponto, a abertura levava 10 s a mais no tablet. A malha guarda só a direção da normal, então não precisa normalizar
	_v.append_array(t * (a[Mesh.ARRAY_VERTEX] as PackedVector3Array))
	_n.append_array(Transform3D(nb, Vector3.ZERO) * (a[Mesh.ARRAY_NORMAL] as PackedVector3Array))
	# só os modelos e o que já saiu daqui guardam a sombra dos cantos
	if a[Mesh.ARRAY_TEX_UV2]:
		_u.append_array(a[Mesh.ARRAY_TEX_UV2])
	_u.resize(_v.size())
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
			f.soma(m.mesh, t, Color.WHITE)
		v.free()
		return f.malha())


func bola(cor: Color, onde: Vector3, tam: Vector3) -> Forma:
	var m := SphereMesh.new()
	m.radial_segments = 20
	m.rings = 10
	return poe(m, cor, onde, tam)


## Peça feita no Blender (objetos/modelos/), com as três cores de quem usa.
func molde(nome: String, cores: Array, t := Transform3D.IDENTITY) -> Forma:
	var m: ArrayMesh = load("res://objetos/modelos/%s.res" % nome)
	for s in m.get_surface_count():
		var parte := m.surface_get_name(s)
		var qual := "ABC".find(parte)
		soma(m, t, cores[qual] if qual >= 0 else PARTES[parte] if PARTES.has(parte) else Color(parte.substr(2)), s)
	return self


## Caixa de quinas arredondadas: a normal vira de uma face para a outra na tira estreita do canto.
func caixa(cor: Color, onde: Vector3, tam: Vector3, giro := Vector3.ZERO) -> Forma:
	if _quina.is_empty():
		_quina = _faz_quina()
	var meio := tam.abs() / 2.0
	var r := minf(meio[meio.min_axis_index()] * 0.5, maxf(0.1, meio[meio.max_axis_index()] * 0.08))
	var v := PackedVector3Array()
	for k in 24:
		var canto: Vector3 = _quina[0][k]
		var n: Vector3 = _quina[1][k]
		v.append(canto * (meio - (Vector3.ONE - n.abs()) * r))
	return poe(_malha(v, _quina[1], _quina[2]), cor, onde, Vector3.ONE, giro)


static func _faz_quina() -> Array:
	var cantos := PackedVector3Array()
	var normais := PackedVector3Array()
	var onde := {}
	for eixo in 3:
		for c in 8:
			var canto := Vector3(1 if c & 1 else -1, 1 if c & 2 else -1, 1 if c & 4 else -1)
			var n := Vector3.ZERO
			n[eixo] = canto[eixo]
			onde[[eixo, c]] = cantos.size()
			cantos.append(canto)
			normais.append(n)
	var tri := PackedInt32Array()
	var junta := func(a: int, b: int, c: int) -> void:
		var fora := (cantos[b] + normais[b] - cantos[a] - normais[a]).cross(cantos[c] + normais[c] - cantos[a] - normais[a])
		tri.append_array([a, c, b] if fora.dot(normais[a] + normais[b] + normais[c]) > 0.0 else [a, b, c])
	for eixo in 3:
		var p := 1 << ((eixo + 1) % 3)
		var q := 1 << ((eixo + 2) % 3)
		for lado in [0, 1 << eixo]:
			junta.call(onde[[eixo, lado]], onde[[eixo, lado | p]], onde[[eixo, lado | p | q]])
			junta.call(onde[[eixo, lado]], onde[[eixo, lado | p | q]], onde[[eixo, lado | q]])
		# as quatro arestas que correm neste eixo
		var e1 := (eixo + 1) % 3
		var e2 := (eixo + 2) % 3
		for c in [0, p, q, p | q]:
			var d: int = c | (1 << eixo)
			junta.call(onde[[e1, c]], onde[[e2, c]], onde[[e2, d]])
			junta.call(onde[[e1, c]], onde[[e2, d]], onde[[e1, d]])
	for c in 8:
		junta.call(onde[[0, c]], onde[[1, c]], onde[[2, c]])
	return [cantos, normais, tri]


static func _malha(v: PackedVector3Array, n: PackedVector3Array, i: PackedInt32Array) -> ArrayMesh:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = n
	a[Mesh.ARRAY_INDEX] = i
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m


## Tubo de bordas arredondadas; com uma ponta de raio 0 é um cone.
func tubo(cor: Color, onde: Vector3, baixo: float, cima: float, alto: float, giro := Vector3.ZERO) -> Forma:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var tri := PackedInt32Array()
	var r := minf(0.12, minf(alto * 0.25, maxf(baixo, cima) * 0.3))
	var sobe := (baixo - cima) / alto
	# de baixo para cima: tampa, começo do lado, fim do lado, tampa
	for anel_ in [[maxf(baixo - r, 0.0), -alto / 2.0, -1], [lerpf(baixo, cima, r / alto), r - alto / 2.0, 0], [lerpf(cima, baixo, r / alto), alto / 2.0 - r, 0], [maxf(cima - r, 0.0), alto / 2.0, 1]]:
		for k in VOLTA:
			var d := Vector3(cos(k * TAU / VOLTA), 0, sin(k * TAU / VOLTA))
			v.append(d * anel_[0] + Vector3.UP * anel_[1])
			n.append((d + Vector3.UP * sobe).normalized() if anel_[2] == 0 else Vector3.UP * anel_[2])
	for k in VOLTA:
		var l := (k + 1) % VOLTA
		for a in 3:
			tri.append_array([a * VOLTA + k, a * VOLTA + l, (a + 1) * VOLTA + l, a * VOLTA + k, (a + 1) * VOLTA + l, (a + 1) * VOLTA + k])
		if k > 0 and l > 0:
			tri.append_array([0, l, k, 3 * VOLTA, 3 * VOLTA + k, 3 * VOLTA + l])
	return poe(_malha(v, n, tri), cor, onde, Vector3.ONE, giro)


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
	a[Mesh.ARRAY_TEX_UV2] = _u
	a[Mesh.ARRAY_INDEX] = _i
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	m.surface_set_material(0, TINTA)
	return m
