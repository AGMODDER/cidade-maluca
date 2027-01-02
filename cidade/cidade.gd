extends Node3D
# A cidade inteira fica na memória. A colisão entra e sai conforme quem está jogando anda, e cada bloco de prédios
# troca entre a versão completa (perto_*) e a simplificada (longe_*) conforme a câmera.

const DETALHE := 200.0  # até aqui, em metros, os prédios são os completos
const COLISAO_PERTO := 120.0
const COLISAO_LONGE := 200.0  # folga, para não criar e apagar o mesmo bloco na divisa
const TEMPO_COLISAO := 2000  # microssegundos por passo, para não travar o jogo

## Arquivo da forma de colisão -> área que ela ocupa em x e z.
@export var formas: Dictionary = {}

## Quem precisa de chão por perto: o veículo, ou a câmera enquanto não há um.
var alvo: Node3D

var _corpos := {}
var _carregando := {}

var _predios := []  # [caixa, completo, simplificado]


func _ready() -> void:
	$Mar.mesh.material.albedo_color = Color("35bdec")
	for p: MeshInstance3D in find_children("perto_*", "MeshInstance3D"):
		_predios.append([p.get_aabb(), p, get_node(String(p.name).replace("perto", "longe"))])


func _process(_delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var c := cam.global_position
	for b in _predios:
		var caixa: AABB = b[0]
		var perto := c.distance_to(c.clamp(caixa.position, caixa.end)) < DETALHE
		b[1].visible = perto
		b[2].visible = not perto


func _physics_process(_delta: float) -> void:
	if alvo == null:
		return
	if Engine.get_physics_frames() % 10 == 0:
		_escolhe_colisao()
	var inicio := Time.get_ticks_usec()
	for cam: String in _carregando.keys():
		if ResourceLoader.load_threaded_get_status(cam) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			continue
		_carregando.erase(cam)
		var no := CollisionShape3D.new()
		no.shape = ResourceLoader.load_threaded_get(cam)
		var corpo := StaticBody3D.new()
		corpo.add_child(no)
		add_child(corpo)
		_corpos[cam] = corpo
		if Time.get_ticks_usec() - inicio > TEMPO_COLISAO:
			break


func _escolhe_colisao() -> void:
	var p := Vector2(alvo.global_position.x, alvo.global_position.z)
	for cam: String in formas:
		var d := distancia(formas[cam], p)
		if _corpos.has(cam):
			if d > COLISAO_LONGE:
				_corpos[cam].queue_free()
				_corpos.erase(cam)
		elif d < COLISAO_PERTO and not _carregando.has(cam):
			_carregando[cam] = true
			ResourceLoader.load_threaded_request(cam)


## Verdadeiro quando tudo que está a menos de `raio` metros do alvo já é sólido.
func pronta(raio := COLISAO_PERTO) -> bool:
	if alvo == null:
		return false
	var p := Vector2(alvo.global_position.x, alvo.global_position.z)
	for cam: String in formas:
		if distancia(formas[cam], p) < raio and not _corpos.has(cam):
			return false
	return true


static func distancia(area: Rect2, p: Vector2) -> float:
	return p.distance_to(p.clamp(area.position, area.end))
