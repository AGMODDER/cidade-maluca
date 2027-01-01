class_name Alvo
extends Node3D
# O que o tiro procura sozinho. Ao ser acertado, avisa com o nome do herói.

signal acertado(nome: String)
var vivo := true
var agua := false  # fogueira: qualquer herói joga água


func _init() -> void:
	add_to_group("alvo")
