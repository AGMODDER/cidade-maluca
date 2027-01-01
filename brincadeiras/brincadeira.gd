class_name Brincadeira
extends Node3D
# Um lugar da cidade com a sua graça. Chegou perto, começou; saiu, acabou. Sem menu e sem derrota.

const PERTO := 150.0

var alvo: Veiculo
## Verdadeiro enquanto corre uma disputa de um veículo só: aí trocar seria injusto e os botões da troca somem.
## As de hoje aceitam todos os veículos; quem vai usar é a corrida.
var prende_troca := false
var _assentada := false
var _construida := false


## Verdadeiro quando o veículo está por perto e o chão do lugar já chegou.
func acordada() -> bool:
	if alvo == null or alvo.global_position.distance_to(global_position) > PERTO:
		return false
	if not _assentada:
		var p := global_position
		var r := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(p.x, 16, p.z), Vector3(p.x, 2, p.z), 1))
		if not r:
			return false
		global_position.y = r.position.y
		_assentada = true
		constroi()
	return true


## Chamada na abertura, atrás da capa: montar só na chegada travava o tablet por 140 ms.
func constroi() -> void:
	if not _construida:
		_construida = true
		monta()


func monta() -> void:
	pass


## Posição do veículo vista daqui.
func onde() -> Vector3:
	return to_local(alvo.global_position)


func desenha(m: Mesh, p := Vector3.ZERO) -> MeshInstance3D:
	var i := MeshInstance3D.new()
	i.mesh = m
	i.position = p
	i.visibility_range_end = 260.0
	add_child(i)
	return i
