class_name Guia
extends Node3D
# Marca as brincadeiras, sem texto. Tocar num desenho da lista já o põe lá (`leva` em principal.gd).
# A rota no mapa com setas, de vai(), ficou sem botão: o usuário achou confuso para a criança.
# Cada lugar tem uma placa gigante em cima.

# lugar: [x da entrada, x de onde a graça acontece, desvio em z, altura da placa, precisa atirar]
const ICONES := preload("res://brincadeiras/icones.png")  # na ordem de LUGARES; feito por ferramentas/icones_lugares.gd
const SETAS := 14
const LUGARES := {
	"Futebol": [-14.0, 0.0, 0.0, 12.0, false],
	"Obra": [-28.0, 8.0, 0.0, 19.0, false],
	"LavaRapido": [-28.0, 2.0, 0.0, 14.0, false],
	"Surpresas": [-30.0, -17.0, -3.0, 12.0, false],
	"Boliche": [-26.0, 2.0, 0.0, 12.0, false],
	"Salto": [-34.0, -15.0, 0.0, 36.0, false],
	"Lixo": [-30.0, -24.0, 2.6, 14.0, false],
	"Sorvete": [-30.0, -20.0, 0.0, 15.0, false],
	"Bichinhos": [-30.0, -22.0, 2.2, 14.0, false],
	"Guincho": [-30.0, -20.0, 1.5, 15.0, false],
	"Tunel": [-24.0, 0.0, 0.0, 13.0, false],
	"PegaRobo": [-44.0, -30.0, 0.0, 15.0, true],
	"Comilao": [36.0, 16.0, 0.0, 20.0, false],
	"Bombeiro": [-52.0, -36.0, 0.0, 14.0, true],
	"Demolicao": [-28.0, -2.0, 0.0, 23.0, false],
	"Trem": [-36.0, -10.0, 4.2, 11.0, false],
	"CamaElastica": [-24.0, 0.0, 0.0, 34.0, false],
	"Lua": [-20.0, 0.0, 0.0, 30.0, false],
	"CorridaDrone": [-20.0, 0.0, 0.0, 0.0, false],
	"CorridaCarro": [-22.0, 0.0, 0.0, 0.0, false],
	"CorridaMoto": [-22.0, 0.0, 0.0, 0.0, false],
	"CorridaMaluca": [-22.0, 0.0, 0.0, 0.0, false],
}
# quando ele ganha: o contador de cada brincadeira e quanto vale um troféu. Todas têm.
const GANHA := {"Futebol": ["gols", 1], "Boliche": ["strikes", 1], "Tunel": ["voos", 1], "Salto": ["tchibuns", 1], "Lixo": ["limpou", 1], "Sorvete": ["serviu", 1], "Bichinhos": ["em_casa", 1], "Guincho": ["consertou", 1], "PegaRobo": ["pegos", 5], "Comilao": ["refeicoes", 4],
	"Bombeiro": ["apagou", 4], "Demolicao": ["quedas", 1], "Trem": ["cheio", 1], "CamaElastica": ["voou", 1], "Obra": ["construiu", 1], "Surpresas": ["abriu", 6], "LavaRapido": ["lavou", 1], "Lua": ["festas", 1], "CorridaDrone": ["chegadas", 1], "CorridaCarro": ["chegadas", 1], "CorridaMoto": ["chegadas", 1], "CorridaMaluca": ["chegadas", 1]}
const PERTO := 48.0  # da entrada: daqui a seta mostra por onde entrar

var alvo: Veiculo
var destino := ""  # escolhido na lista
var _aqui := ""
var _esteve := false  # já chegou bem perto do destino
var _pista := PackedVector2Array()
var _placas: Array[Node3D] = []
var _mapa := AStar2D.new()
var _caminho := PackedVector2Array()
var _seta := MeshInstance3D.new()
var _chao := MultiMeshInstance3D.new()
var _tempo := 0.0
var _conta := 0.0
var _ganhos := {}  # brincadeira -> troféus que já valeu


func prepara(ruas: Array) -> void:
	var pontas: Array[int] = []
	var n := 0
	for rua in ruas:
		for i in rua[1].size():
			_mapa.add_point(n, Vector2(rua[1][i][0], rua[1][i][1]))
			if i > 0:
				_mapa.connect_points(n - 1, n)
			if i == 0 or i == rua[1].size() - 1:
				pontas.append(n)
			n += 1
	for a in pontas:
		for b in pontas:
			if a < b and _mapa.get_point_position(a).distance_to(_mapa.get_point_position(b)) < Transito.ESQUINA:
				_mapa.connect_points(a, b)
	var aqui := Forma.new().tubo(Color("ffe14a"), Vector3(0, -3.9, 0), 0.0, 1.5, 2.2).malha()
	for nome: String in LUGARES:
		if LUGARES[nome][3] == 0.0:
			continue  # o arco da corrida já é a placa
		var p := Node3D.new()
		p.set_meta("lugar", nome)
		add_child(p)
		for m in [placa(nome), aqui]:
			var i := MeshInstance3D.new()
			i.mesh = m
			i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			i.visibility_range_end = 450.0
			i.scale = Vector3.ONE * 1.6
			p.add_child(i)
		_placas.append(p)
	_seta.mesh = Corrida._desenho_seta()
	_seta.position = Vector3(0, 1.2, -6.0)  # logo abaixo dos botões
	_seta.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_seta.visible = false
	get_parent().get_node("Camera").add_child(_seta)
	var m := MultiMesh.new()
	m.transform_format = MultiMesh.TRANSFORM_3D
	m.mesh = Corrida.desenho_seta_chao()
	m.instance_count = SETAS
	m.visible_instance_count = 0
	_chao.multimesh = m
	_chao.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_chao.custom_aabb = AABB(Vector3(-1300, 0, -1200), Vector3(2600, 60, 2100))
	add_child(_chao)


func _physics_process(delta: float) -> void:
	if alvo == null:
		return
	_tempo += delta
	for p in _placas:
		var nome: String = p.get_meta("lugar")
		p.global_position = get_parent().get_node(nome).global_position + Vector3.UP * (LUGARES[nome][3] + 3.5 + sin(_tempo * 2.0) * 0.7)
		p.rotation.y = _tempo * 0.8
	_conta -= delta
	if _conta <= 0.0:
		_conta = 0.5
		_escolhe()
	# a cada passo: o canhão do túnel dispara logo que ele entra
	if destino and _chegou():
		_termina()
		Efeitos.confete(alvo.global_position + Vector3.UP * 3.0, 60, 11.0)
	for nome: String in GANHA:
		var n: int = _lugar(nome).get(GANHA[nome][0]) / GANHA[nome][1]
		if n > _ganhos.get(nome, 0):
			_ganhos[nome] = n
			alvo.controles.premio.ganhou(nome)
			Som.toca("palmas", alvo.global_position, 2.0)
	# foi até o arco, não quis correr e foi embora
	if destino:
		if _longe(destino) < 20.0:
			_esteve = true
		elif _esteve and _longe(destino) > PERTO + 10.0 and not alvo.explodido:
			_termina()
	_mostra(delta)


## Tira a marca do mapa, a rota e a seta.
func _termina() -> void:
	destino = ""
	alvo.controles.destino = ""
	_esteve = false
	_conta = 0.0


func _lugar(nome: String) -> Node3D:
	return get_parent().get_node(nome)


func _entrada(nome: String) -> Vector3:
	return _lugar(nome).to_global(Vector3(LUGARES[nome][0], 0, LUGARES[nome][2]))


## Marca a rota até o lugar; de novo o mesmo desiste.
func vai(nome: String) -> void:
	destino = "" if nome == destino else nome
	alvo.controles.destino = destino
	_esteve = false
	_seta.set_meta("vira", Vector3.ZERO)
	_conta = 0.0
	if destino:
		Som.toca("graca", alvo.global_position)


func onde_fica(nome: String) -> Vector2:
	var p := _lugar(nome).global_position
	return Vector2(p.x, p.z)


## A linha do mapa: a corrida em andamento, as ruas até o lugar ou, do alto, uma reta.
func rota() -> PackedVector2Array:
	if _corrida():
		return _pista
	if destino == "":
		return PackedVector2Array()
	var r := PackedVector2Array([Vector2(alvo.global_position.x, alvo.global_position.z)])
	r.append_array(_caminho)
	r.append(onde_fica(destino))
	return r


## Chegou ao lugar marcado. Na corrida é quando ela larga: sem a marca, passar pelo arco não a começaria.
func _chegou() -> bool:
	var b := _lugar(destino)
	if b is Corrida:
		return b.estado != Corrida.PARADA
	var eu := Vector2(alvo.global_position.x, alvo.global_position.z)
	var e := _entrada(destino)
	return not alvo.explodido and alvo.global_position.y - e.y < 30.0 and minf(eu.distance_to(Vector2(e.x, e.z)), eu.distance_to(onde_fica(destino))) < 14.0


func _corrida() -> Corrida:
	for b in get_parent()._brinquedos:
		if b is Corrida and b.estado != Corrida.PARADA:
			return b
	return null


func _longe(nome: String) -> float:
	var eu := alvo.global_position
	return minf(eu.distance_to(_entrada(nome)), eu.distance_to(_lugar(nome).global_position))


func _escolhe() -> void:
	var c := _corrida()
	if c and _pista.is_empty():
		for p in c.pontos:
			_pista.append(Vector2(p.x, p.z))
	elif c == null:
		_pista.clear()
	# onde ele está: o lugar escolhido ou, sem ele por perto, o mais próximo
	var aqui := ""
	for nome: String in LUGARES:
		if _longe(nome) < PERTO and (aqui == "" or nome == destino or aqui != destino and _longe(nome) < _longe(aqui)):
			aqui = nome
	if aqui != _aqui:
		_aqui = aqui
	_caminho = PackedVector2Array()
	var eu := alvo.global_position
	# no alto o drone vai reto; na rua, segue as ruas
	if destino and eu.y < 35.0 and _aqui != destino:
		var ate := _entrada(destino)
		_caminho = _mapa.get_point_path(_mapa.get_closest_point(Vector2(eu.x, eu.z)), _mapa.get_closest_point(Vector2(ate.x, ate.z)))
	_risca_chao()


## Setas na rua, de 12 em 12 m, contadas do fim para ficarem paradas enquanto ele anda.
func _risca_chao() -> void:
	var n := 0
	var eu := Vector2(alvo.global_position.x, alvo.global_position.z)
	var falta := 0.0
	for i in range(1, _caminho.size()):
		falta += _caminho[i - 1].distance_to(_caminho[i])
	for i in range(1, _caminho.size()):
		var a := _caminho[i - 1]
		var b := _caminho[i]
		var d := a.distance_to(b)
		var s := fmod(falta, 12.0)
		while s < d and n < SETAS:
			var p := a.lerp(b, s / d)
			if p.distance_to(eu) > 7.0:
				var f := b - a
				_chao.multimesh.set_instance_transform(n, Transform3D(Basis(Vector3.UP, atan2(-f.y, f.x)), Vector3(p.x, 10.27, p.y)))
				n += 1
			s += 12.0
		falta -= d
	_chao.multimesh.visible_instance_count = n


## Para onde a seta aponta agora: pelas ruas até a entrada e, de lá, para dentro.
func rumo() -> Vector3:
	if _aqui == destino:
		var l: Array = LUGARES[destino]
		var d := signf(l[1] - l[0])
		var p := _lugar(destino).to_local(alvo.global_position)
		if absf(p.z - l[2]) < 7.0 and (p.x - l[0]) * d > -12.0:
			return _lugar(destino).to_global(Vector3(l[1] + 6.0 * d, 0, l[2]))
		return _entrada(destino)
	if _caminho.size() > 1 and _caminho[-1].distance_to(Vector2(alvo.global_position.x, alvo.global_position.z)) > 22.0:
		var p := _adiante(22.0)
		return Vector3(p.x, alvo.global_position.y, p.y)  # no meio do caminho a altura tanto faz
	return _entrada(destino)


## Ponto do caminho a `s` metros de onde ele está; o começo do caminho pode já ter ficado para trás.
func _adiante(s: float) -> Vector2:
	var eu := Vector2(alvo.global_position.x, alvo.global_position.z)
	var perto := INF
	var onde := 0.0
	var soma := 0.0
	for i in range(1, mini(_caminho.size(), 5)):
		var p := Geometry2D.get_closest_point_to_segment(eu, _caminho[i - 1], _caminho[i])
		if p.distance_to(eu) < perto:
			perto = p.distance_to(eu)
			onde = soma + p.distance_to(_caminho[i - 1])
		soma += _caminho[i - 1].distance_to(_caminho[i])
	s += onde
	for i in range(1, _caminho.size()):
		var d := _caminho[i - 1].distance_to(_caminho[i])
		if s <= d:
			return _caminho[i - 1].lerp(_caminho[i], s / maxf(d, 0.01))
		s -= d
	return _caminho[-1]


func _rumo_em(x: float) -> Vector3:
	if _caminho.size() < 2:
		return Vector3.ZERO
	var d := (_adiante(x + 7.0) - _adiante(maxf(x - 7.0, 0.0))).normalized()
	return Vector3(d.x, 0, d.y)


func _mostra(delta: float) -> void:
	var c := alvo.controles
	var correndo := _corrida() != null
	var eu := alvo.global_position
	_seta.visible = destino != "" and not correndo and not alvo.explodido and Vector2(rumo().x - eu.x, rumo().z - eu.z).length() > 9.0
	_chao.visible = not correndo
	var convite := ""
	if not correndo:
		for nome: String in LUGARES:
			if destino in ["", nome] and _lugar(nome) is Corrida and _lugar(nome).convida():
				convite = nome
	c.convite = convite
	c.corrida = correndo
	if not correndo:
		# sem destino, de vez em quando a lista chama o dedo
		c.pisca = "aceita" if convite else "tiro" if _aqui and LUGARES[_aqui][4] else "lista" if destino == "" and _aqui == "" and fmod(_tempo, 20.0) < 6.0 else ""
	if _seta.visible:
		var ate := rumo() - eu
		var chao := Vector2(ate.x, ate.z).length()
		var giro := angle_difference(alvo.global_rotation.y, atan2(-ate.x, -ate.z))
		Corrida.aponta(_seta, alvo, giro, atan2(ate.y, chao), 0.75, delta, Corrida.curva(_seta, alvo, giro, _rumo_em))
		if c.veiculo == "drone" and ate.y < -8.0 and chao < 70.0:
			c.pisca = "descer"


## Cada placa é o desenho do que há no lugar, com uns 5 m.
static func placa(nome: String) -> Mesh:
	return Fabrica.malha("placa_" + nome, func():
		var f := Forma.new()
		var e := Color("1d2b45")
		var b := Color("fbfbf5")
		match nome:
			"Futebol":
				f.bola(b, Vector3.ZERO, Vector3.ONE * 4.6)
				for v in [Vector3.UP, Vector3.DOWN, Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK, Vector3(1, 1, 1), Vector3(-1, 1, -1), Vector3(1, -1, -1), Vector3(-1, -1, 1)]:
					f.bola(e, v.normalized() * 1.9, Vector3.ONE * 1.3)
			"Obra":
				# casinha sendo erguida pelo guindaste
				f.caixa(Color("ffd24a"), Vector3(-0.8, -1.2, 0), Vector3(2.8, 2.2, 2.2))
				var p := PrismMesh.new()
				p.size = Vector3(3.5, 1.5, 2.6)
				f.poe(p, Color("e5322d"), Vector3(-0.8, 1.0, 0))
				for s in [-1.0, 1.0]:
					f.caixa(Color("2fb5ff"), Vector3(-0.8, -1.2, 1.12 * s), Vector3(1.0, 1.1, 0.1))
				for i in 6:
					f.caixa(Color("ffc928") if i % 2 else e, Vector3(1.9, -1.8 + i * 1.0, 0), Vector3(0.6, 1.0, 0.6))
				f.caixa(Color("ffc928"), Vector3(0.5, 3.7, 0), Vector3(4.2, 0.5, 0.6)).tubo(e, Vector3(-0.8, 2.7, 0), 0.08, 0.08, 1.7)
			"LavaRapido":
				f.bola(Color("2fb5ff"), Vector3(0, -0.6, 0), Vector3.ONE * 3.4).tubo(Color("2fb5ff"), Vector3(0, 1.6, 0), 1.35, 0.0, 2.6)
				for v in [Vector3(1.9, 0.9, 0), Vector3(-2.0, 0.2, 0.3), Vector3(1.6, -1.9, 0.4), Vector3(-1.5, 1.8, -0.3)]:
					f.bola(Color("e9f7ff"), v, Vector3.ONE * 1.2)
			"Surpresas":
				f.caixa(Color("ff4fa8"), Vector3(0, -1.4, 0), Vector3(3.4, 2.2, 3.0)).caixa(Color("ffe14a"), Vector3(0, -1.4, 0), Vector3(0.7, 2.24, 3.04)).caixa(Color("ff8fc8"), Vector3(1.7, 1.6, 0), Vector3(3.2, 0.5, 3.0), Vector3(0, 0, 1.0))
				# dos dois lados, para ver a cara de onde ele vier
				for g in [0.0, PI]:
					f.soma(Surpresas.bicho("gato"), Transform3D(Basis(Vector3.UP, g) * Basis.from_scale(Vector3.ONE * 1.3), Vector3(-0.3, -0.5, 0)), Color.WHITE)
			"Boliche":
				for s in [-1.25, 1.25]:
					f.bola(b, Vector3(s, -0.8, 0), Vector3(1.7, 2.9, 1.7)).tubo(b, Vector3(s, 0.7, 0), 0.55, 0.4, 1.4).bola(b, Vector3(s, 1.7, 0), Vector3.ONE * 1.1).tubo(Color("e5322d"), Vector3(s, 0.8, 0), 0.58, 0.52, 0.35)
				f.bola(Color("8a4fe0"), Vector3(0, -1.5, 1.3), Vector3.ONE * 2.2)
			"Salto":
				for i in 7:
					var h := 0.5 + 3.6 * pow(1.0 - i / 6.0, 1.4)
					f.caixa(Color("2fb5ff") if i % 2 else b, Vector3((i - 3) * 0.95, h / 2 - 2.2, 0), Vector3(0.95, h, 1.8))
				f.soma(Forma.modelo("carro", ""), Transform3D(Basis.from_euler(Vector3(0.35, -PI / 2, 0)) * Basis.from_scale(Vector3.ONE * 0.75), Vector3(1.4, 1.6, 0)), Color.WHITE)
			"Fujao":
				# o pato fugindo de moto
				f.soma(Forma.modelo("moto", "batman"), Transform3D(Basis(Vector3.UP, PI / 2 + 0.25) * Basis.from_scale(Vector3.ONE * 1.5), Vector3(0, -1.5, 0)), Color.WHITE)
				f.soma(Surpresas.bicho("pato"), Transform3D(Basis(Vector3.UP, PI - 0.6) * Basis.from_scale(Vector3.ONE * 1.3), Vector3(0.2, -0.5, 0)), Color.WHITE)
			"Lixo":
				# o caminhão de boca aberta
				f.caixa(Color("3ccf5a"), Vector3(-0.6, 0.3, 0), Vector3(3.4, 2.8, 2.4)).caixa(Color("ffc928"), Vector3(1.9, -0.1, 0), Vector3(1.5, 2.0, 2.3)).caixa(Color("8fd3ff"), Vector3(2.0, 0.3, 0), Vector3(1.0, 0.8, 2.36))
				for z in [-1.0, 1.0]:
					f.caixa(e, Vector3(-0.9, -0.3, 1.2 * z), Vector3(1.9, 1.0, 0.1)).caixa(b, Vector3(-0.9, 0.05, 1.24 * z), Vector3(1.9, 0.3, 0.1))
					for x in [-1.4, -0.3]:
						f.bola(b, Vector3(x, 1.1, 1.2 * z), Vector3(0.9, 1.0, 0.4)).bola(e, Vector3(x, 1.05, 1.4 * z), Vector3(0.4, 0.5, 0.2))
					for x in [-1.3, 1.7]:
						f.tubo(e, Vector3(x, -1.4, 1.0 * z), 0.65, 0.65, 0.5, Vector3(PI / 2, 0, 0)).tubo(Color("ffc928"), Vector3(x, -1.4, 1.0 * z), 0.3, 0.3, 0.6, Vector3(PI / 2, 0, 0))
			"Sorvete":
				f.soma(Sorvete.casquinha(0), Transform3D(Basis.from_scale(Vector3.ONE * 2.5), Vector3(0, -2.4, 0)), Color.WHITE)
			"Bichinhos":
				f.caixa(Color("ffd24a"), Vector3(0, -0.9, 0), Vector3(3.4, 2.6, 2.4))
				var p := PrismMesh.new()
				p.size = Vector3(4.4, 1.8, 2.9)
				f.poe(p, Color("e5322d"), Vector3(0, 1.3, 0))
				for g in [0.0, PI]:
					f.soma(Surpresas.bicho("cachorro"), Transform3D(Basis(Vector3.UP, g) * Basis.from_scale(Vector3.ONE * 1.05), Vector3(0, -2.1, -1.0 if g == 0.0 else 1.0)), Color.WHITE)
			"Guincho":
				f.soma(Forma.modelo("carro", ""), Transform3D(Basis(Vector3.UP, PI / 2 + 0.25) * Basis.from_scale(Vector3.ONE), Vector3(0, -1.5, 0)), Color.WHITE)
				f.soma(Guincho.chave(), Transform3D(Basis.from_scale(Vector3.ONE * 0.95), Vector3(0, 1.5, 0)), Color.WHITE)
			"Tunel":
				f.tubo(Color("8a4fe0"), Vector3(0.3, 0.3, 0), 1.2, 1.6, 4.0, Vector3(0, 0, -0.8)).tubo(Color("ffe14a"), Vector3(1.75, 1.7, 0), 1.85, 1.85, 0.5, Vector3(0, 0, -0.8)).tubo(e, Vector3(1.95, 1.9, 0), 1.35, 1.35, 0.4, Vector3(0, 0, -0.8))
				for s in [-1.0, 1.0]:
					f.tubo(Color("ff8a1f"), Vector3(-0.4, -1.2, 1.5 * s), 1.3, 1.3, 0.5, Vector3(PI / 2, 0, 0))
			"PegaRobo":
				f.caixa(Color("35b44a"), Vector3.ZERO, Vector3(3.8, 3.0, 2.6)).tubo(e, Vector3(0, 2.0, 0), 0.12, 0.12, 1.2).bola(Color("ff3b3b"), Vector3(0, 2.8, 0), Vector3.ONE * 0.9)
				for s in [-1.0, 1.0]:
					for z in [-1.0, 1.0]:
						f.bola(Color.WHITE, Vector3(0.85 * s, 0.4, 1.3 * z), Vector3(1.2, 1.2, 0.5)).bola(e, Vector3(0.85 * s, 0.35, 1.5 * z), Vector3(0.55, 0.6, 0.35))
						f.caixa(e, Vector3(0, -0.8, 1.3 * z), Vector3(2.0, 0.35, 0.2))
			"Comilao":
				f.tubo(Color("d9953f"), Vector3.ZERO, 2.4, 2.4, 0.5, Vector3(PI / 2, 0, 0)).tubo(Color("ffd24a"), Vector3.ZERO, 2.0, 2.0, 0.6, Vector3(PI / 2, 0, 0))
				for i in 6:
					f.tubo(Color("e5322d"), Vector3(cos(i * 1.05), sin(i * 1.05), 0) * 1.25, 0.42, 0.42, 0.72, Vector3(PI / 2, 0, 0))
			"Bombeiro":
				f.bola(Color("ff5a1f"), Vector3(0, -0.8, 0), Vector3(3.4, 3.2, 3.0)).tubo(Color("ff5a1f"), Vector3(0, 1.3, 0), 1.35, 0.0, 3.2)
				for s in [-1.0, 1.0]:
					f.bola(Color("ffe14a"), Vector3(0, -1.0, 0.75 * s), Vector3(2.0, 2.2, 1.8)).tubo(Color("ffe14a"), Vector3(0, 0.3, 0.9 * s), 0.7, 0.0, 1.6)
				f.bola(Color("2fb5ff"), Vector3(2.4, 0.4, 0), Vector3.ONE * 1.4).tubo(Color("2fb5ff"), Vector3(2.4, 1.3, 0), 0.55, 0.0, 1.1)
			"Demolicao":
				f.tubo(e, Vector3(-1.2, 2.2, 0), 0.15, 0.15, 2.4, Vector3(0, 0, 0.3)).bola(e, Vector3(-0.8, 0.2, 0), Vector3.ONE * 2.8)
				for i in 6:
					f.caixa(Efeitos.FESTA[i], Vector3(1.6 + (i % 2) * 1.25, (i / 2) * 1.25 - 1.9, 0), Vector3.ONE * 1.18, Vector3(0, 0, 0.0 if i < 4 else 0.3))
			"Trem":
				for i in 3:
					var x := (i - 1) * 2.3
					f.caixa(Efeitos.FESTA[i], Vector3(x, 0, 0), Vector3(1.9, 1.6, 1.8)).caixa(e, Vector3(x + 1.15, -0.5, 0), Vector3(0.5, 0.25, 0.4))
					for k in [-0.55, 0.55]:
						f.tubo(e, Vector3(x + k, -0.95, 0), 0.5, 0.5, 2.1, Vector3(PI / 2, 0, 0))
				f.tubo(e, Vector3(-2.7, 1.5, 0), 0.3, 0.5, 1.4)
			"CamaElastica":
				f.tubo(Color("2b4fd8"), Vector3(0, -2.0, 0), 2.4, 2.4, 0.3)
				for i in 10:
					f.bola(Efeitos.FESTA[i % 7], Vector3(cos(i * TAU / 10) * 2.4, -1.9, sin(i * TAU / 10) * 2.4), Vector3(1.2, 0.7, 1.2))
				for s in [-1.0, 1.0]:
					f.caixa(Color("ffc928"), Vector3(1.9 * s, 0.2, 0), Vector3(0.35, 1.5, 0.35)).tubo(Color("ffc928"), Vector3(1.9 * s, 1.3, 0), 0.6, 0.0, 0.9)
				f.soma(Forma.modelo("carro", ""), Transform3D(Basis.from_euler(Vector3(0, -PI / 2, 0.3)) * Basis.from_scale(Vector3.ONE * 0.8), Vector3(0, 1.9, 0)), Color.WHITE)
			"Lua":
				f.bola(Color("fff3c4"), Vector3(-0.8, 0.6, 0), Vector3.ONE * 3.6)
				for s in [-1.0, 1.0]:
					f.bola(e, Vector3(-0.8 + 0.6 * s, 0.9, 1.65), Vector3(0.45, 0.6, 0.3)).bola(e, Vector3(-0.8 + 0.6 * s, 0.9, -1.65), Vector3(0.45, 0.6, 0.3))
				var g := Basis(Vector3.BACK, -0.6)
				f.soma(CapsuleMesh.new(), Transform3D(g * Basis.from_scale(Vector3(1.1, 1.3, 1.1)), Vector3(1.9, -0.4, 0)), Color("e5322d")).tubo(Color("ffc928"), Vector3(1.0, -1.7, 0), 0.0, 0.5, 1.2, Vector3(0, 0, -0.6))
			_:
				# corrida: bandeira quadriculada e o veículo
				for i in 4:
					for k in 3:
						f.caixa(e if (i + k) % 2 else b, Vector3(i * 0.85 - 1.3, k * 0.85 + 0.6, 0), Vector3(0.85, 0.85, 0.2))
				f.caixa(Color("e5322d"), Vector3(-1.85, 0.2, 0), Vector3(0.25, 5.0, 0.25))
				var tipo: String = {"CorridaDrone": "drone", "CorridaMoto": "moto"}.get(nome, "carro")
				f.soma(Forma.modelo(tipo, ""), Transform3D(Basis(Vector3.UP, 0.9) * Basis.from_scale(Vector3.ONE * 0.95), Vector3(0.4, -1.2, 0.8)), Color.WHITE)
				if nome == "CorridaMaluca":
					f.soma(Forma.modelo("drone", ""), Transform3D(Basis(Vector3.UP, 0.9), Vector3(0.2, 3.9, 0)), Color.WHITE)
		return f.malha())
