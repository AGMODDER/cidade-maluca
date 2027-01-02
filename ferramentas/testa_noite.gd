extends "res://ferramentas/testa_carro.gd"
# Etapa 8: menu de adulto, ajustes guardados, motor e a cidade que dorme. Com TESTE=1 no ambiente o jogo não fecha sozinho.


func segura(a: Adulto, s: float) -> void:
	var e := InputEventScreenTouch.new()
	e.index = 3
	e.position = a._canto().get_center()
	e.pressed = true
	a._input(e)
	for i in int(s * 60):
		await process_frame
	e = e.duplicate()
	e.pressed = false
	a._input(e)


func _voo() -> void:
	var a: Adulto = jogo.get_node("Tela/Adulto")
	var guardado := FileAccess.get_file_as_bytes(Adulto.AJUSTES)
	await passa(2)
	a.minutos = 15
	ok(a._jogando and not is_instance_valid(a._capa), "a capa sumiu e o jogo começou")
	await segura(a, 1.5)
	ok(a._painel == null, "toque curto não abre o menu")
	await segura(a, 3.3)
	ok(a._painel != null and paused, "segurar 3 s abre e pausa")
	await foto("n1_menu")
	var botoes := a._painel.find_children("*", "Button", true, false)
	botoes[1].pressed.emit()
	ok(is_equal_approx(a.volume, 0.35), "volume baixo", AudioServer.get_bus_volume_db(0))
	botoes[2].pressed.emit()
	botoes[-1].pressed.emit()
	await passa(0.5)
	ok(not paused and a._painel == null, "voltou ao jogo")
	var cam: CameraSegue = jogo.get_node("Camera")
	usa("carro")
	await poe(Vector3(-472.7, 11.2, -180.9), Vector3(-628, 11.2, -124))
	await passa(1.0)  # o tom ainda vinha do drone
	var tom := cam._motor.pitch_scale
	anda(Vector2(0, -1))
	await passa(1.5)
	ok(cam._motor.playing and cam._motor.pitch_scale > tom + 0.2, "o motor sobe de tom", cam._motor.pitch_scale)
	solta()
	await passa(1.5)
	# no meio da corrida não anoitece
	var k: Corrida = jogo.get_node("CorridaCarro")
	k.estado = Corrida.FESTA
	k._pista = Node3D.new()
	k.add_child(k._pista)
	k._seta = MeshInstance3D.new()
	k.add_child(k._seta)
	k._tempo = -3.0
	a.jogou = 15 * 60.0
	await passa(1)
	ok(a.sono == 0.0, "espera a corrida acabar")
	while k.estado != Corrida.PARADA:
		await physics_frame
	await passa(30)
	ok(a.sono > 0.4 and a.sono < 0.6, "escurece devagar", a.sono)
	await foto("n2_entardece")
	await passa(28)
	await foto("n3_noite")
	await passa(7)
	ok(a.dormiu, "dormiu")
	await foto("n4_boa_noite")
	# recomeçar não pode acumular nada
	DirAccess.remove_absolute(Adulto.AJUSTES)
	if guardado.size():
		FileAccess.open(Adulto.AJUSTES, FileAccess.WRITE).store_buffer(guardado)
