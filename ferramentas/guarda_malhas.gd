extends SceneTree
# Abre o jogo no computador e guarda todos os desenhos prontos em objetos/malhas.res, para o tablet não ter que montar. Chamado por exporta.sh.


func _initialize() -> void:
	var j: Node = load("res://principal.tscn").instantiate()
	root.add_child(j)
	while not j.get_node("Tela/Adulto")._jogando:
		await process_frame
	var r := Resource.new()
	r.set_meta("malhas", Fabrica._malhas)
	var erro := ResourceSaver.save(r, "res://objetos/malhas.res", ResourceSaver.FLAG_COMPRESS)
	print("MALHAS ", Fabrica._malhas.size(), " erro ", erro)
	quit(erro)
