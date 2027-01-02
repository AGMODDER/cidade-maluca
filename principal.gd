extends Node3D
# Junta a cidade, os veículos, a câmera, os controles e as brincadeiras, e faz a troca de veículo.

const INICIO := Vector3(-472.7, 12.3, -180.9)
const OLHA := Vector3(-628, 12.3, -124)  # a avenida mais livre, com o botão da chuva ao fundo
const BOTAO := Vector3(-628, 19.1, -124)
const LINHAS := 1080.0  # em tela maior, como a do tablet, desenhar mais só pesa

# espalhadas pelo mapa todo, sempre em rua sem poste nem árvore no caminho: [lugar, giro em graus]
const RUAS := {
	"Futebol": [Vector3(-484, 10.2, -119), 7.0],
	"Obra": [Vector3(-431.6, 10.2, -137), -41.0],
	"LavaRapido": [Vector3(-429.5, 10.2, -226.5), 45.6],
	"Surpresas": [Vector3(-513.7, 10.2, -219), -47.0],
	"Salto": [Vector3(-88.8, 10.2, 140.3), 46.5],
	"Lixo": [Vector3(-226.8, 10.2, -475.4), 137.3],
	"Sorvete": [Vector3(0.6, 10.2, -501.2), 226.7],
	"Bichinhos": [Vector3(-323.6, 10.2, 557), 10.2],
	"Guincho": [Vector3(387.2, 10.2, 111.9), -43.1],
	"Tunel": [Vector3(-678.6, 10.2, 184.8), 11.3],
	"PegaRobo": [Vector3(736.1, 10.2, 72.7), 46.9],
	"Comilao": [Vector3(-754, 10.2, 47.2), -79.6],
	"Bombeiro": [Vector3(-784.1, 10.2, 425.8), -75.6],
	"Demolicao": [Vector3(212.4, 10.2, 473.4), -43.3],
	"Trem": [Vector3(98.5, 10.2, -163.9), -43.7],
	"CamaElastica": [Vector3(-72.3, 10.2, -860.5), -42.5],
	"Lua": [Vector3(438.9, 10.2, -642.6), -43.2],
	"Boliche": [Vector3(-536, 10.2, -54.5), 191.0],
}

# corridas: [veículo da largada, voltas, esquinas do caminho, obstáculos {distância: veículo que passa}]
const CORRIDAS := {
	"CorridaDrone": ["drone", 1, [Vector3(-522, 24, -161), Vector3(-600, 45, -150), Vector3(-683, 62, -130), Vector3(-674, 55, -56), Vector3(-656, 42, 30), Vector3(-642, 58, 114), Vector3(-632, 75, 170), Vector3(-582, 85, 167), Vector3(-524, 75, 152), Vector3(-540, 52, 62), Vector3(-558, 34, -20), Vector3(-572, 28, -83), Vector3(-583, 24, -140)], {}],
	"CorridaCarro": ["carro", 1, [Vector3(-578, 10.2, -282), Vector3(-622, 10.2, -324), Vector3(-704, 10.2, -403), Vector3(-570, 10.2, -542), Vector3(-412, 10.2, -389), Vector3(-533, 10.2, -260), Vector3(-547, 10.2, -251), Vector3(-574, 10.2, -278)], {}],
	"CorridaMoto": ["moto", 1, [Vector3(319.4, 10.2, -223.1), Vector3(485.9, 10.2, -63.4), Vector3(614.5, 10.2, -197.6), Vector3(414.2, 10.2, -387.8), Vector3(286.9, 10.2, -254.2), Vector3(317.2, 10.2, -225.2)], {}],
	"CorridaMaluca": ["carro", 1, [Vector3(-546, 10.2, 457.6), Vector3(-472.5, 10.2, 442.7), Vector3(-495.1, 10.2, 304.5), Vector3(-522.8, 10.2, 155.5), Vector3(-426.7, 10.2, 135.4), Vector3(-395, 10.2, 284), Vector3(-294.6, 10.2, 265.8), Vector3(-271, 10.2, 393)], {145.0: "drone", 540.0: "carro", 785.0: "moto"}],
}

@onready var atual: Veiculo = $Drone
@onready var veiculos := {"drone": $Drone, "carro": $Carro, "moto": $Moto}
@onready var _brinquedos: Array[Node] = [$Cidade, $Camera, $Herois, $Transito, $Passageiro, $Lugares, $Baloes, $Chuva, $Guia]

var _quadros := PackedFloat32Array()
var _levando := false


func _ready() -> void:
	Engine.max_fps = 60
	Veiculo.ruas.clear()  # a cidade pode estar recomeçando
	Fabrica.carros.clear()
	get_viewport().scaling_3d_scale = minf(1.0, LINHAS / get_window().size.y)
	$Sol.look_at_from_position(Vector3(500, 700, -350), Vector3.ZERO)
	for v: Veiculo in veiculos.values():
		v.controles = $Tela/Controles
		v.liga(v == atual)
	$Drone.look_at_from_position(INICIO, OLHA)
	_brincadeiras()
	_avisa()
	heroi("aranha")
	$Camera.encaixa()
	# parado no lugar até o chão em volta existir
	$Drone.set_physics_process(false)
	await _aquece()
	while not $Cidade.pronta():
		await get_tree().physics_frame
	$Drone.set_physics_process(true)
	$Tela/Adulto.comeca()
	if FileAccess.file_exists("res://passeio.txt"):  # só na versão de medir, de ferramentas/passeia.sh
		add_child(load("res://passeio.gd").new())


## Mostra um de cada embaixo da rua, para o aparelho preparar tudo agora e não travar na primeira explosão.
func _aquece() -> void:
	var onde: Vector3 = $Camera.global_position - $Camera.global_basis.z * 25.0 + Vector3.DOWN * 10.0
	var amostras := Node3D.new()
	add_child(amostras)
	var sorte := RandomNumberGenerator.new()
	for tipo in Fabrica.TIPOS:
		for o: Objeto in Fabrica.cria(tipo, sorte):
			o.collision_layer = 0
			o.position += onde
			amostras.add_child(o)
	for i in 8:
		var carro := MeshInstance3D.new()
		carro.mesh = load("res://objetos/carros/%d.res" % i)
		carro.position = onde
		amostras.add_child(carro)
		Fabrica.carros.append(carro.mesh)
	for tipo in ChuvaMaluca.COISAS:
		var pingo := MeshInstance3D.new()
		pingo.mesh = ChuvaMaluca.desenho(tipo)
		pingo.position = onde
		amostras.add_child(pingo)
	for v: Veiculo in [$Carro, $Moto]:
		v.visible = true
		v.global_position = onde
	$Carro.veste("cor")
	$Herois.mostra_todos(onde, amostras)
	for tipo: String in veiculos:
		for quem: String in Corrida.RIVAIS:
			var m := MeshInstance3D.new()
			m.mesh = Forma.modelo(tipo, quem)
			m.position = onde
			amostras.add_child(m)
	$Camera/Riscos.visible = true
	$Efeitos.mostra_todos(onde)
	for i in 20:
		await get_tree().process_frame
	for b in _brinquedos:
		if b is Brincadeira:
			b.constroi()
			await get_tree().process_frame
	amostras.queue_free()
	$Carro.tira_fantasia()
	for v: Veiculo in [$Carro, $Moto]:
		v.visible = v == atual
	$Efeitos.limpa()


func _brincadeiras() -> void:
	var dados: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://cidade/dados.json"))
	for rua in dados.ruas:
		for q in rua[1]:
			Veiculo.ruas.append(Vector2(q[0], q[1]))
	Veiculo.alturas = dados.alt
	var evita := []
	for nome: String in RUAS:
		var b: Brincadeira = {"Futebol": Futebol, "Obra": Obra, "LavaRapido": LavaRapido, "Surpresas": Surpresas, "Boliche": Boliche, "Salto": Salto, "Lixo": Lixo, "Sorvete": Sorvete, "Bichinhos": Bichinhos, "Guincho": Guincho, "Tunel": Tunel, "PegaRobo": PegaRobo, "Comilao": Comilao, "Bombeiro": Bombeiro, "Demolicao": Demolicao, "Trem": Trem, "CamaElastica": CamaElastica, "Lua": Lua}[nome].new()
		b.name = nome
		b.position = RUAS[nome][0]
		b.rotation_degrees.y = RUAS[nome][1]
		add_child(b)
		_brinquedos.append(b)
		evita.append(Vector3(b.position.x, b.position.z, 32))
	$Tunel.saidas = [[BOTAO + Vector3(0, 2.5, 0), "telhado"], [$Salto.to_global(Salto.PISCINA + Vector3.UP), "piscina"], [INICIO, "presente"],
		[$Surpresas.to_global(Vector3(0, 2, 0)), "bichos"], [$Comilao.to_global(Vector3(1.8, 1.5, 0)), "boca"]]
	# a pista do salto e a estação do trem também ficam livres
	for p in [$Salto.to_global(Vector3(40, 0, 0)), $Salto.to_global(Vector3(85, 0, 0)), $Salto.to_global(Vector3(120, 0, 0)), $Trem.to_global(Trem.ESTACAO)]:
		evita.append(Vector3(p.x, p.z, 32))
	# sem ruas para carro onde há brinquedo de pé no meio
	$Transito.prepara(dados.ruas, evita.filter(func(e): return Vector2(e.x, e.y).distance_to(Vector2(RUAS.LavaRapido[0].x, RUAS.LavaRapido[0].z)) > 1.0))
	for nome: String in CORRIDAS:
		var b := Corrida.new()
		b.name = nome
		b.prepara(CORRIDAS[nome])
		add_child(b)
		_brinquedos.append(b)
		if nome != "CorridaDrone":
			for p in b.pontos:
				evita.append(Vector3(p.x, p.z, 7))
	$Guia.prepara(dados.ruas)
	var fujao := Fujao.new()
	fujao.name = "Fujao"
	fujao.guia = $Guia
	fujao.transito = $Transito
	add_child(fujao)
	_brinquedos.append(fujao)
	$Tela/Controles.mapa.guia = $Guia
	$Tela/Controles.mapa.prepara(dados.ruas)
	var frente := (OLHA - INICIO).normalized()
	$Lugares.prepara(dados.ruas, Vector2(INICIO.x, INICIO.z), Vector2(frente.x, frente.z), evita)
	$Baloes.prepara(dados.alt, Veiculo.AREA, INICIO, frente)
	$Chuva.position = BOTAO


## Diz a todo mundo quem está sendo dirigido.
func _avisa() -> void:
	for b in _brinquedos:
		b.alvo = atual


func _physics_process(_delta: float) -> void:
	var c: Controles = $Tela/Controles
	c.pode_trocar = not _brinquedos.any(func(b): return b is Brincadeira and b.prende_troca)
	if c.heroi_pedido != null and not atual.explodido:
		heroi(c.heroi_pedido)
		c.heroi_pedido = null
	# explodido, ele espera voltar; o toque não se perde
	if _levando:
		return
	if c.lugar_pedido and c.pode_trocar and not atual.explodido:
		leva(c.lugar_pedido)
		c.lugar_pedido = ""
		return
	if c.pedido != "" and c.pode_trocar and not atual.explodido:
		troca(c.pedido)
		c.pedido = ""


## Tocou na lista: já está na entrada da brincadeira, parado e de frente para ela.
func leva(nome: String) -> void:
	_levando = true
	var v := atual
	var l: Array = Guia.LUGARES[nome]
	var b: Node3D = get_node(nome)
	# no futebol a entrada é atrás do gol: começa já no campo
	var p := b.to_global(Vector3(-7.0 if nome == "Futebol" else l[0], 0, l[2]))
	$Guia._termina()
	Efeitos.estrelas(v.global_position, 14)
	v.velocity = Vector3.ZERO
	v.turbo = 0.0
	v._rastro.clear()  # se explodir, não volta para o bairro de antes
	v.set_physics_process(false)
	var alto := 3.0 if v is Drone else 1.2
	v.look_at_from_position(p + Vector3.UP * alto, b.to_global(Vector3(l[1], 0, l[2])) + Vector3.UP * alto)
	$Camera.encaixa()
	# parado até o chão de lá existir
	while not $Cidade.pronta(40.0):
		await get_tree().physics_frame
	await get_tree().physics_frame
	var r := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * 4.0, p + Vector3.DOWN * 20.0, 1))
	if r:
		# a corrida do drone começa no alto
		v.global_position.y = r.position.y + alto if not v is Drone else maxf(p.y, r.position.y + alto)
	$Camera.encaixa()
	v.set_physics_process(true)
	v._aparece()
	Som.toca("graca", v.global_position, 1.0)
	Efeitos.estrelas(v.global_position, 30)
	_levando = false


func heroi(nome: String) -> void:
	Herois.heroi = nome
	$Tela/Controles.heroi = nome
	atual.vira(nome)
	atual._aparece()
	Som.toca("graca", atual.global_position, 1.0)
	Efeitos.estrelas(atual.global_position, 30)


## Na hora e no ar: o novo segue de onde o outro estava, na mesma velocidade.
func troca(nome: String) -> void:
	var novo: Veiculo = veiculos[nome]
	if novo == atual:
		return
	novo.vira(Herois.heroi)
	novo.assume(atual)
	atual.tira_fantasia()
	atual.liga(false)
	atual = novo
	$Tela/Controles.veiculo = nome
	Efeitos.estrelas(atual.global_position, 14)
	_avisa()


func _process(delta: float) -> void:
	# desempenho no log a cada 5 s, para ferramentas/mede.sh
	_quadros.append(delta * 1000.0)
	if _quadros.size() < 300:
		return
	_quadros.sort()
	var p := atual.global_position
	print("MEDIDA quadro ms meio %.1f p99 %.1f pior %.1f | em %d %d %d a %d km/h" % [_quadros[150], _quadros[297], _quadros[299], p.x, p.y, p.z, atual.velocity.length() * 3.6])
	_quadros.clear()
