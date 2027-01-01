extends RefCounted
# Versão de longe dos prédios. As paredes do mapa são recortadas em volta de cada janela, e isso é quase todo o peso.
# Aqui cada parede vira o seu contorno de fora, sem furos, e os vidros, que ficavam recuados, vêm para a frente dela.

const TIRA := 0.25          # detalhe mais fino que isso some
const PECA := 3.0           # até esse tamanho é janela, não parede
const RECUO := 1.0          # o quanto um vidro pode estar atrás da parede
const FRENTE := 0.08        # folga para o vidro não brigar com a parede
const FURO_DE_VERDADE := 6.0  # buraco maior que isso é pátio ou passagem: a parede fica como está

var estat := {"paredes": 0, "mantidas": 0, "tri_mantidos": 0}
var _chapas := {}  # normal arredondada -> trechos grandes, que podem ser o vidro atrás dos furos
var _furos := []


## superficies: lista de [material, vértices, uvs, índices]. Devolve no mesmo formato, com as normais no fim.
func simplifica(superficies: Array) -> Array:
	var saida := []
	var paredes := {}  # normal arredondada -> [[distância, caixa 2D]]
	var vidros := []
	for sup in superficies:
		var novo := {"v": PackedVector3Array(), "t": PackedVector2Array(), "n": PackedVector3Array()}
		saida.append([sup[0], novo])
		for trecho: PackedInt32Array in _trechos(sup[1], sup[3]):
			_trecho(sup, trecho, novo, paredes, vidros)
	for f in _furos:
		_poe_chapa(f)
	for w in vidros:
		_poe_vidro(w, paredes)
	var fim := []
	for s in saida:
		if s[1].v.size() > 0:
			fim.append([s[0], s[1].v, s[1].t, s[1].n])
	return fim


func _normal(v: PackedVector3Array, a: int, b: int, c: int) -> Vector3:
	return (v[c] - v[a]).cross(v[b] - v[a])


static func _chave(n: Vector3) -> Vector3i:
	return Vector3i((n * 20.0).round())


## Junta triângulos ligados e no mesmo plano.
func _trechos(v: PackedVector3Array, ind: PackedInt32Array) -> Array:
	var ids := {}
	var pai := PackedInt32Array()
	var dono := PackedInt32Array()
	for i in range(0, ind.size(), 3):
		var n := _normal(v, ind[i], ind[i + 1], ind[i + 2])
		if n.length_squared() < 1e-12:
			dono.append(-1)
			continue
		n = n.normalized()
		var plano := [_chave(n), roundi(n.dot(v[ind[i]]) * 20.0)]
		var raiz := -1
		for d in 3:
			var k := [plano, Vector3i((v[ind[i + d]] * 50.0).round())]
			var id: int = ids.get(k, -1)
			if id < 0:
				id = pai.size()
				ids[k] = id
				pai.append(id)
			while pai[id] != id:
				pai[id] = pai[pai[id]]
				id = pai[id]
			if raiz < 0:
				raiz = id
			else:
				pai[id] = raiz
		dono.append(raiz)
	var grupos := {}
	for t in dono.size():
		var r := dono[t]
		if r < 0:
			continue
		while pai[r] != r:
			r = pai[r]
		if not grupos.has(r):
			grupos[r] = []
		grupos[r].append(t * 3)
	var lista := []
	for g in grupos.values():
		lista.append(PackedInt32Array(g))
	return lista


func _trecho(sup: Array, tris: PackedInt32Array, novo: Dictionary, paredes: Dictionary, vidros: Array) -> void:
	var v: PackedVector3Array = sup[1]
	var t: PackedVector2Array = sup[2]
	var ind: PackedInt32Array = sup[3]
	var n := Vector3.ZERO
	for i in tris:
		n += _normal(v, ind[i], ind[i + 1], ind[i + 2])
	n = n.normalized()
	var e1 := Vector3.RIGHT if absf(n.y) > 0.9 else Vector3.UP.cross(n).normalized()
	e1 = (e1 - n * e1.dot(n)).normalized()
	var e2 := n.cross(e1)
	var lo := Vector2.INF
	var hi := -Vector2.INF
	for i in tris:
		for d in 3:
			var p := v[ind[i + d]]
			var q := Vector2(p.dot(e1), p.dot(e2))
			lo = lo.min(q)
			hi = hi.max(q)
	var tam := hi - lo
	var dist := n.dot(v[ind[tris[0]]])
	if minf(tam.x, tam.y) < TIRA:
		return
	var pequeno := maxf(tam.x, tam.y) < PECA
	if pequeno and minf(tam.x, tam.y) < 0.6:
		return  # batente e peitoril
	var inicio: int = novo.v.size()
	if not pequeno:
		var c := _chave(n)
		if not _chapas.has(c):
			_chapas[c] = []
		_chapas[c].append([dist, Rect2(lo, tam), _escala(v, t, ind, tris, e1, e2), novo])
	if tris.size() > 2 and not pequeno:
		estat.paredes += 1
		if not _tampa(v, t, ind, tris, n, dist, e1, e2, novo):
			estat.mantidas += 1
			estat.tri_mantidos += tris.size()
			_copia(v, t, ind, tris, n, novo)
		else:
			var k := _chave(n)
			if not paredes.has(k):
				paredes[k] = []
			paredes[k].append([dist, Rect2(lo, tam), e1, e2])
	else:
		_copia(v, t, ind, tris, n, novo)
		if pequeno:
			vidros.append([novo, inicio, novo.v.size(), n, dist])


func _copia(v: PackedVector3Array, t: PackedVector2Array, ind: PackedInt32Array, tris: PackedInt32Array, n: Vector3, novo: Dictionary) -> void:
	for i in tris:
		for d in 3:
			novo.v.append(v[ind[i + d]])
			novo.t.append(t[ind[i + d]])
			novo.n.append(n)


## Textura em função da posição no plano. Há uma emenda em cada janela, mas a textura se repete: a escala do maior
## triângulo serve para a parede toda.
func _escala(v: PackedVector3Array, t: PackedVector2Array, ind: PackedInt32Array, tris: PackedInt32Array, e1: Vector3, e2: Vector3) -> Transform2D:
	var maior_tri := tris[0]
	var maior_area := 0.0
	for i in tris:
		var a2 := _normal(v, ind[i], ind[i + 1], ind[i + 2]).length()
		if a2 > maior_area:
			maior_area = a2
			maior_tri = i
	var q0 := v[ind[maior_tri]]
	var q1 := v[ind[maior_tri + 1]] - q0
	var q2 := v[ind[maior_tri + 2]] - q0
	var base := Transform2D(Vector2(q1.dot(e1), q1.dot(e2)), Vector2(q2.dot(e1), q2.dot(e2)), Vector2(q0.dot(e1), q0.dot(e2)))
	var u0 := t[ind[maior_tri]]
	return Transform2D(t[ind[maior_tri + 1]] - u0, t[ind[maior_tri + 2]] - u0, u0) * base.affine_inverse()


## Troca a parede furada pelo contorno de fora. Falso se não der para fazer sem estragar.
func _tampa(v: PackedVector3Array, t: PackedVector2Array, ind: PackedInt32Array, tris: PackedInt32Array, n: Vector3, dist: float, e1: Vector3, e2: Vector3, novo: Dictionary) -> bool:
	var pontos := {}
	var pos := PackedVector2Array()
	var arestas := {}
	for i in tris:
		var id := [0, 0, 0]
		for d in 3:
			var p := v[ind[i + d]]
			var k := Vector3i((p * 50.0).round())
			if not pontos.has(k):
				pontos[k] = pos.size()
				pos.append(Vector2(p.dot(e1), p.dot(e2)))
			id[d] = pontos[k]
		for d in 3:
			var a := Vector2i(id[d], id[(d + 1) % 3])
			if a.x != a.y:
				arestas[a] = true
	var mapa := _escala(v, t, ind, tris, e1, e2)
	var prox := {}
	for a: Vector2i in arestas:
		if not arestas.has(Vector2i(a.y, a.x)):
			if not prox.has(a.x):
				prox[a.x] = []
			prox[a.x].append(a.y)
	var voltas := []
	var maior := 0.0
	while not prox.is_empty():
		var at: int = prox.keys()[0]
		var caminho := [at]
		while true:
			if not prox.has(at):
				return false  # contorno aberto
			var seg: int = prox[at].pop_back()
			if prox[at].is_empty():
				prox.erase(at)
			at = seg
			var onde := caminho.find(at)
			if onde < 0:
				caminho.append(at)
				continue
			# fechou uma volta; se foi no meio do caminho, o contorno se toca nesse ponto e segue
			var volta := PackedVector2Array()
			for q in caminho.slice(onde):
				volta.append(pos[q])
			caminho.resize(onde + 1)
			var area := 0.0
			for q in volta.size():
				area += volta[q].cross(volta[(q + 1) % volta.size()]) / 2.0
			voltas.append([volta, area])
			if absf(area) > absf(maior):
				maior = area
			if onde == 0:
				break
	for w in voltas:
		if signf(w[1]) != signf(maior):
			var caixa := Rect2(w[0][0], Vector2.ZERO)
			for q in w[0]:
				caixa = caixa.expand(q)
			if minf(caixa.size.x, caixa.size.y) > FURO_DE_VERDADE:
				return false
	var fica := []
	var furos := []
	for w in voltas:
		if signf(w[1]) != signf(maior):
			furos.append(w[0])
			continue
		var limpa := PackedVector2Array()
		var m: int = w[0].size()
		for i in m:
			var a: Vector2 = w[0][i] - w[0][(i + m - 1) % m]
			var b: Vector2 = w[0][(i + 1) % m] - w[0][i]
			if absf(a.normalized().cross(b.normalized())) > 0.002:
				limpa.append(w[0][i])
		if limpa.size() < 3:
			continue
		var tr := Geometry2D.triangulate_polygon(limpa)
		if tr.is_empty():
			return false
		fica.append([limpa, tr])
	for f in fica:
		for i in range(0, f[1].size(), 3):
			var q := [f[0][f[1][i]], f[0][f[1][i + 1]], f[0][f[1][i + 2]]]
			# frente no sentido horário visto de fora, como no resto do Godot
			if (q[1] - q[0]).cross(q[2] - q[0]) > 0.0:
				q.reverse()
			for p: Vector2 in q:
				novo.v.append(e1 * p.x + e2 * p.y + n * dist)
				novo.t.append(mapa * p)
				novo.n.append(n)
	if fica.is_empty():
		return false
	for f in furos:
		_furos.append([f, n, dist, e1, e2])
	return true


## O pedaço da chapa de vidro que aparecia pelo furo passa para a frente da parede.
func _poe_chapa(f: Array) -> void:
	var caixa := Rect2(f[0][0], Vector2.ZERO)
	for q: Vector2 in f[0]:
		caixa = caixa.expand(q)
	if minf(caixa.size.x, caixa.size.y) < 0.6:
		return
	var n: Vector3 = f[1]
	var melhor := []
	for c in _chapas.get(_chave(n), []):
		if c[0] < f[2] - 0.01 and c[0] > f[2] - RECUO and c[1].has_point(caixa.get_center()):
			if melhor.is_empty() or c[0] > melhor[0]:
				melhor = c
	if melhor.is_empty():
		return
	var novo: Dictionary = melhor[3]
	var a := caixa.position
	var b := caixa.end
	for p: Vector2 in [a, Vector2(a.x, b.y), b, a, b, Vector2(b.x, a.y)]:
		novo.v.append(f[3] * p.x + f[4] * p.y + n * (f[2] + FRENTE / 2.0))
		novo.t.append(melhor[2] * p)
		novo.n.append(n)


func _poe_vidro(w: Array, paredes: Dictionary) -> void:
	var novo: Dictionary = w[0]
	var n: Vector3 = w[3]
	var centro := Vector3.ZERO
	for i in range(w[1], w[2]):
		centro += novo.v[i]
	centro /= w[2] - w[1]
	var alvo: float = w[4]
	for p in paredes.get(_chave(n), []):
		if p[0] > w[4] - FRENTE and p[0] < w[4] + RECUO and p[0] + FRENTE > alvo:
			if p[1].has_point(Vector2(centro.dot(p[2]), centro.dot(p[3]))):
				alvo = p[0] + FRENTE
	if alvo != w[4]:
		var vs: PackedVector3Array = novo.v
		for i in range(w[1], w[2]):
			vs[i] += n * (alvo - w[4])
		novo.v = vs
