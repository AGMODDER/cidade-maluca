extends Node3D
# Junta a cidade, os veículos, a câmera, os controles e as brincadeiras, e faz a troca de veículo.

const INICIO := Vector3(-472.7, 12.3, -180.9)
const OLHA := Vector3(-628, 12.3, -124)  # a avenida mais livre, com o botão da chuva ao fundo
const BOTAO := Vector3(-628, 19.1, -124)
const LINHAS := 1080.0  # em tela maior, como a do tablet, desenhar mais só pesa

# uma brincadeira em cada rua que sai do cruzamento do início: [lugar, giro em graus]
const RUAS := {
	"Futebol": [Vector3(-484, 10.2, -119), 7.0],
	"Piano": [Vector3(-431.6, 10.2, -137), -41.0],
	"LavaRapido": [Vector3(-429.5, 10.2, -226.5), 45.6],
	"Tinta": [Vector3(-513.7, 10.2, -219), -47.0],
	"Salto": [Vector3(-360, 10.2, -120), 47.8],
	"GiraGira": [Vector3(-398, 10.2, -236), 0.0],
	"Tunel": [Vector3(-577, 10.2, -97), -73.7],
	"PegaRobo": [Vector3(-446, 10.2, 30), -79.9],
	"Comilao": [Vector3(-697, 10.2, -130), 11.4],
	"Bombeiro": [Vector3(-548, 10.2, 25), -77.4],
	"Demolicao": [Vector3(-297, 10.2, -280), -43.4],
	"Trem": [Vector3(-634, 10.2, -143), 167.6],
	"Solta": [Vector3(-655, 10.2, 45), -79.3],
	"Lua": [Vector3(-618, 10.2, -40), 0.0],
	"Boliche": [Vector3(-536, 10.2, -54.5), 191.0],
}

# corridas: [veículo da largada, voltas, esquinas do caminho, obstáculos {distância: veículo que passa}]
const CORRIDAS := {
	"CorridaDrone": ["drone", 1, [Vector3(-522, 24, -161), Vector3(-600, 45, -150), Vector3(-683, 62, -130), Vector3(-674, 55, -56), Vector3(-656, 42, 30), Vector3(-642, 58, 114), Vector3(-632, 75, 170), Vector3(-582, 85, 167), Vector3(-524, 75, 152), Vector3(-540, 52, 62), Vector3(-558, 34, -20), Vector3(-572, 28, -83), Vector3(-583, 24, -140)], {}],
	"CorridaCarro": ["carro", 1, [Vector3(-578, 10.2, -282), Vector3(-622, 10.2, -324), Vector3(-704, 10.2, -403), Vector3(-570, 10.2, -542), Vector3(-412, 10.2, -389), Vector3(-533, 10.2, -260), Vector3(-547, 10.2, -251), Vector3(-574, 10.2, -278)], {}],
	"CorridaMoto": ["moto", 2, [Vector3(-320, 10.2, -340), Vector3(-208, 10.2, -458), Vector3(-276, 10.2, -525), Vector3(-410, 10.2, -389), Vector3(-337, 10.2, -321), Vector3(-322, 10.2, -338)], {}],
	"CorridaMaluca": ["carro", 1, [Vector3(-362, 10.2, -75), Vector3(-308, 10.2, -26), Vector3(-174, 10.2, -167), Vector3(-250, 10.2, -239), Vector3(-118, 10.2, -376), Vector3(-50, 10.2, -303), Vector3(-152, 10.2, -189)], {150.0: "drone", 440.0: "carro", 690.0: "moto"}],
}

@onready var atual: Veiculo = $Drone
@onready var veiculos := {"drone": $Drone, "carro": $Carro, "moto": $Moto}
@onready var _brinquedos: Array[Node] = [$Cidade, $Camera, $Herois, $Transito, $Passageiro, $Lugares, $Baloes, $Chuva]

var _quadros := PackedFloat32Array()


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
		var b: Brincadeira = {"Futebol": Futebol, "Piano": Piano, "LavaRapido": LavaRapido, "Tinta": Tinta, "Boliche": Boliche, "Salto": Salto, "GiraGira": GiraGira, "Tunel": Tunel, "PegaRobo": PegaRobo, "Comilao": Comilao, "Bombeiro": Bombeiro, "Demolicao": Demolicao, "Trem": Trem, "Solta": Solta, "Lua": Lua}[nome].new()
		b.name = nome
		b.position = RUAS[nome][0]
		b.rotation_degrees.y = RUAS[nome][1]
		add_child(b)
		_brinquedos.append(b)
		evita.append(Vector3(b.position.x, b.position.z, 32))
	$Tunel.saidas = [[BOTAO + Vector3(0, 2.5, 0), "telhado"], [$Salto.to_global(Salto.PISCINA + Vector3.UP), "piscina"], [INICIO, "presente"]]
	# a pista do salto e o lugar macio do gira-gira também ficam livres
	for p in [$Salto.to_global(Vector3(40, 0, 0)), $Salto.to_global(Vector3(85, 0, 0)), $Salto.to_global(Vector3(120, 0, 0)), $GiraGira.to_global(GiraGira.MACIO)]:
		evita.append(Vector3(p.x, p.z, 32))
	# sem ruas para carro onde há brinquedo de pé no meio
	$Transito.prepara(dados.ruas, evita.filter(func(e): return not ["Piano", "LavaRapido", "Tinta", "Trem"].any(func(n): return Vector2(e.x, e.y).distance_to(Vector2(RUAS[n][0].x, RUAS[n][0].z)) < 1.0)))
	for nome: String in CORRIDAS:
		var b := Corrida.new()
		b.name = nome
		b.prepara(CORRIDAS[nome])
		add_child(b)
		_brinquedos.append(b)
		if nome != "CorridaDrone":
			for p in b.pontos:
				evita.append(Vector3(p.x, p.z, 7))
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
	if c.pedido != "" and c.pode_trocar and not atual.explodido:
		troca(c.pedido)
		c.pedido = ""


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
