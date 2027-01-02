class_name Tunel
extends Brincadeira
# Túnel-canhão: entrou, é disparado por cima da cidade e cai num lugar surpresa: telhado, piscina, caixa de presente, no meio dos bichos ou na boca do comilão.

const RAIO := 4.4
const COMPRIDO := 13.0

var saidas := []  # [lugar, tipo], de principal.gd
var ultima := -1
var voos := 0
var chegadas := {}
var _livre := 0.0


func monta() -> void:
	var f := Forma.new()
	for i in 9:
		var x := (i - 4) * COMPRIDO / 9.0
		for k in 11:
			# arco de blocos, aberto embaixo
			var a := lerpf(-0.25, PI + 0.25, k / 10.0)
			f.caixa(Color("ff8a1f") if (i + k) % 2 else Color("8a4fe0"), Vector3(x, 0.8 + sin(a) * RAIO, cos(a) * RAIO), Vector3(COMPRIDO / 9.0, 0.5, 1.55), Vector3(PI / 2 - a, 0, 0))
	for s in [-1.0, 1.0]:
		for k in 9:
			var a := PI * k / 8.0
			f.bola(Color("ffe14a"), Vector3(COMPRIDO / 2 * s, 0.8 + sin(a) * (RAIO + 0.4), cos(a) * (RAIO + 0.4)), Vector3.ONE * 0.9)
	desenha(f.malha())


func _physics_process(delta: float) -> void:
	_livre = maxf(_livre - delta, 0.0)
	if not acordada() or alvo.explodido or _livre > 0.0:
		return
	var p := onde()
	if absf(p.x) < 3.5 and absf(p.z) < RAIO - 0.5 and p.y < RAIO:
		dispara()


func dispara() -> void:
	_livre = 2.0
	ultima = (ultima + 1 + randi() % (saidas.size() - 1)) % saidas.size() if ultima >= 0 else 2
	var lugar: Vector3 = saidas[ultima][0]
	var tipo: String = saidas[ultima][1]
	Som.toca("boom", global_position, -4.0)
	Efeitos.confete(alvo.global_position + Vector3.UP * 2, 60, 14.0)
	var v := alvo
	v.arremessa(lugar, v.rotation.y, func(): _chegou(v, tipo))


func _chegou(v: Veiculo, tipo: String) -> void:
	chegadas[tipo] = true
	voos += 1
	match tipo:
		"piscina":
			get_parent().get_node("Salto").tchibum(26.0)
			v.empurra(Vector3.UP * 8.0)
		"presente": _presente(v)
		"bichos":
			for c in get_parent().get_node("Surpresas")._caixas:
				get_parent().get_node("Surpresas").abre(c)
			v.empurra(Vector3.UP * 8.0)
		"boca": pass  # o comilão engole e cospe sozinho
		"telhado": Efeitos.estrelas(v.global_position, 30)  # cai em cima do botão da chuva


## A caixa fecha em volta dele, treme e abre.
func _presente(v: Veiculo) -> void:
	v.explodido = true
	v.afasta = 3.2
	var caixa := Node3D.new()
	get_parent().add_child(caixa)
	caixa.global_position = Vector3(v.global_position.x, v.global_position.y - 1.0, v.global_position.z)
	var lados := []
	for i in 5:
		var m := MeshInstance3D.new()
		var tampa := i == 4
		m.mesh = Fabrica.malha("presente%d" % int(tampa), func():
			if tampa:
				return Forma.new().caixa(Color("ffc928"), Vector3.ZERO, Vector3(6.6, 0.6, 6.6)).caixa(Color("e5322d"), Vector3(0, 0.02, 0), Vector3(1.0, 0.62, 6.64)).caixa(Color("e5322d"), Vector3(0, 0.02, 0), Vector3(6.64, 0.62, 1.0))\
					.bola(Color("e5322d"), Vector3(-0.9, 0.9, 0), Vector3(1.8, 1.1, 0.8)).bola(Color("e5322d"), Vector3(0.9, 0.9, 0), Vector3(1.8, 1.1, 0.8)).malha()
			return Forma.new().caixa(Color("2fb5ff"), Vector3(0, 2.2, 0), Vector3(6.2, 4.4, 0.25)).caixa(Color("e5322d"), Vector3(0, 2.2, 0), Vector3(1.0, 4.42, 0.3)).malha())
		caixa.add_child(m)
		if tampa:
			m.position.y = 4.6
		else:
			m.rotation.y = i * PI / 2
			m.position = m.basis * Vector3(0, 0, 3.0)
		lados.append(m)
	Som.toca("caixa", caixa.global_position, 3.0)
	caixa.scale = Vector3.ONE * 0.1
	var t := create_tween()
	t.tween_property(caixa, "scale", Vector3.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	for i in 7:
		t.tween_property(caixa, "rotation:z", 0.07 if i % 2 else -0.07, 0.11)
	t.tween_property(caixa, "rotation:z", 0.0, 0.05)
	t.tween_callback(func():
		v.explodido = false
		v.afasta = 1.0
		Som.toca("palmas", caixa.global_position, 2.0)
		Som.toca("pop", caixa.global_position)
		Efeitos.confete(caixa.global_position + Vector3.UP * 3, 130, 16.0))
	t.tween_property(lados[4], "position", Vector3(3, 16, 2), 0.7).set_ease(Tween.EASE_OUT)
	for i in 4:
		t.parallel().tween_property(lados[i], "rotation:x", PI / 2, 0.45).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	t.tween_interval(0.6)
	t.tween_property(caixa, "scale", Vector3.ONE * 0.01, 0.3)
	t.tween_callback(caixa.queue_free)
