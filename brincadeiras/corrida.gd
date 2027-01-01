class_name Corrida
extends Brincadeira
# Passou pelo arco, três rivais correm junto. Não há último lugar: na chegada todos comemoram.
# Na maluca, cada obstáculo só deixa passar um veículo; o botão certo pula e, se ele não trocar, o jogo troca.

enum {PARADA, LARGADA, CORRENDO, FESTA}
const RIVAIS := ["hulk", "batman", "flash", "capitao", "et", "pantera"]
const PASSO := 4.0
const AJUDA := 2.1  # quanto o jogo ajuda a fazer a curva
const PERDEU := 75.0  # saiu desta distância do caminho, a corrida acaba sem alarde
const MURO := 13.0
const QUASE := 9.0  # de onde o obstáculo devolve quem veio no veículo errado

var estado := PARADA
var tipo := ""
var voltas := 1
var pontos := PackedVector3Array()  # uma volta, de PASSO em PASSO
var obstaculos := {}
var andou := 0.0  # metros do jogador no caminho
var total := 0.0
var chegadas := 0
var rivais: Array[Alvo] = []
var _pista: Node3D
var _portas: Array[Dictionary] = []
var _tempo := 0.0
var _sem_avanco := 0.0
var _pode := true
var _esbarrou := 0.0
var _rampas: Array[float] = []


func prepara(c: Array) -> void:
	tipo = c[0]
	voltas = c[1]
	obstaculos = c[3]
	pontos = _suaviza(c[2])
	total = (pontos.size() - 1) * PASSO * voltas
	position = pontos[0]
	var d := pontos[2] - pontos[0]
	rotation.y = atan2(-d.z, d.x)


## Arredonda as esquinas e reparte em passos iguais.
static func _suaviza(q: Array) -> PackedVector3Array:
	var c := Curve3D.new()
	c.bake_interval = 1.0
	for i in q.size():
		if i == 0 or i == q.size() - 1:
			c.add_point(q[i])
			continue
		var corta := minf(15.0, minf(q[i].distance_to(q[i - 1]), q[i].distance_to(q[i + 1])) * 0.45)
		var a: Vector3 = q[i].move_toward(q[i - 1], corta)
		var b: Vector3 = q[i].move_toward(q[i + 1], corta)
		c.add_point(a, Vector3.ZERO, (q[i] - a) * 0.6)
		c.add_point(b, (q[i] - b) * 0.6, Vector3.ZERO)
	var r := PackedVector3Array()
	for i in int(c.get_baked_length() / PASSO) + 1:
		r.append(c.sample_baked(i * PASSO))
	return r


func ponto(s: float) -> Vector3:
	var n := pontos.size() - 1
	var k := clampf(s / PASSO, 0.0, n * voltas - 0.001)
	var i := int(k) % n
	return pontos[i].lerp(pontos[i + 1], k - int(k))


func rumo(s: float) -> Vector3:
	return ((ponto(s + 3.0) - ponto(maxf(s - 3.0, 0.0))) * Vector3(1, 0, 1)).normalized()


func acordada() -> bool:
	if estado != PARADA:
		return true
	if alvo == null or alvo.global_position.distance_to(global_position) > PERTO + 60.0:
		return false
	if not _assentada:
		_assentada = true
		constroi()
	return true


func monta() -> void:
	desenha(_arco(tipo == "drone", [Color("f7f7f2"), Color("1d2b45")]))
	# em cima do arco, o próprio veículo da corrida, enorme: é a placa de quem não lê
	var quais := ["drone", "carro", "moto"] if not obstaculos.is_empty() else [tipo]
	for i in quais.size():
		var m := desenha(Forma.modelo(quais[i], ""), Vector3(0, 11.5 if tipo != "drone" else 9.6, (i - (quais.size() - 1) / 2.0) * 6.0))
		m.scale = Vector3.ONE * (1.7 if quais.size() == 1 else 1.3)
		m.set_meta("gira", true)
	# a pista inteira uma vez, só para guardar os desenhos
	_monta_pista()
	_pista.queue_free()


static func _arco(anel: bool, cores: Array) -> Mesh:
	return Fabrica.malha("arco%s%s" % [anel, cores[0].to_html()], func():
		var f := Forma.new()
		if anel:
			for i in 24:
				var a := i * TAU / 24
				f.caixa(cores[i % 2], Vector3(0, sin(a), cos(a)) * 7.5, Vector3(1.1, 1.1, 2.05), Vector3(PI / 2 - a, 0, 0))
			return f.malha()
		for s in [-1.0, 1.0]:
			for i in 9:
				f.caixa(cores[i % 2], Vector3(0, i + 0.5, 9.0 * s), Vector3(1.0, 1.0, 1.0))
		for i in 19:
			for k in 2:
				f.caixa(cores[(i + k) % 2], Vector3(0, 8.6 + k, i - 9), Vector3(0.8, 1.0, 1.0))
		return f.malha())


func _physics_process(delta: float) -> void:
	if not acordada():
		return
	_tempo += delta
	for m in get_children():
		if m.has_meta("gira"):
			m.rotation.y = _tempo * 0.8
	match estado:
		PARADA:
			var p := onde()
			if not _pode:
				_pode = p.length() > 24.0
			elif not alvo.explodido and absf(p.x) < 2.5 and absf(p.z) < 8.0 and absf(p.y) < (7.0 if tipo == "drone" else 9.0) and not get_parent()._brinquedos.any(func(b): return b is Corrida and b.estado != PARADA):
				_larga()
		CORRENDO:
			_corre(delta)
			_anda_rivais(delta)
		FESTA:
			_festeja(delta)


func _larga() -> void:
	estado = LARGADA
	if get_parent().veiculos[tipo] != alvo:
		get_parent().troca(tipo)
	prende_troca = true
	andou = 0.0
	_sem_avanco = 0.0
	get_parent().get_node("Transito").rota = pontos
	_monta_pista()
	var v := alvo
	v.explodido = true  # parado na linha até a largada
	v.velocity = Vector3.ZERO
	v.turbo = 0.0
	var chao := 0.0 if tipo == "drone" else 1.0
	var t := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	t.tween_property(v, "global_position", ponto(3.0) + Vector3.UP * chao, 0.7).set_trans(Tween.TRANS_SINE)
	var giro := atan2(-rumo(3.0).x, -rumo(3.0).z)
	t.parallel().tween_property(v, "rotation:y", v.rotation.y + angle_difference(v.rotation.y, giro), 0.7)
	for i in 3:
		var r := Alvo.new()
		r.vivo = false
		add_child(r)
		r.top_level = true
		var m := MeshInstance3D.new()
		r.add_child(m)
		r.set_meta("quem", RIVAIS[(i + chegadas * 3) % RIVAIS.size()])
		r.set_meta("s", [9.0, 6.0, 3.0][i])
		r.set_meta("lado", [5.0, -5.0, -9.0 if tipo == "drone" else 2.6][i] if i < 2 else -2.6)
		if i == 2:
			r.set_meta("s", 14.0)
		r.set_meta("v", 0.0)
		r.set_meta("tonto", 0.0)
		r.acertado.connect(func(_h):
			r.set_meta("tonto", 1.1)
			Som.toca("graca", r.global_position))
		_veste(r, tipo)
		rivais.append(r)
	_anda_rivais(0.0)
	# três bolas acendem e vai
	var luz := Node3D.new()
	_pista.add_child(luz)
	luz.global_position = ponto(24.0) + Vector3.UP * (6.0 if tipo != "drone" else 3.0)
	luz.rotation.y = giro
	for i in 3:
		t.tween_interval(0.55)
		t.tween_callback(func():
			var b := MeshInstance3D.new()
			var cor: Color = [Color("ff3b3b"), Color("ffc928"), Color("35d04a")][i]
			b.mesh = Fabrica.malha("luz" + cor.to_html(), func(): return Forma.new().bola(cor, Vector3.ZERO, Vector3.ONE * 2.6).anel(Color("1d2b45"), Vector3.ZERO, 1.25, 1.6).malha())
			b.position.x = (i - 1) * 3.4
			luz.add_child(b)
			Som.toca("nota", v.global_position, 2.0, 1.5 if i == 2 else 0.75))
	t.tween_callback(func():
		estado = CORRENDO
		v.explodido = false
		v.protegido = 1.5
		prende_troca = obstaculos.is_empty()
		for r in rivais:
			r.vivo = true
		create_tween().tween_property(luz, "scale", Vector3.ONE * 0.01, 0.6).set_delay(0.5))


func _veste(r: Alvo, qual: String) -> void:
	r.set_meta("tipo", qual)
	r.get_child(0).mesh = Forma.modelo(qual, r.get_meta("quem"))


func _monta_pista() -> void:
	_pista = Node3D.new()
	_pista.top_level = true
	add_child(_pista)
	_pista.global_transform = Transform3D.IDENTITY
	_portas.clear()
	_rampas.clear()
	var volta := total / voltas
	var n := int(volta / 85.0)
	for i in range(1, n + 1):
		var s := volta * i / n
		if obstaculos.keys().any(func(o): return absf(o - s) < 30.0) or rumo(s - 9.0).dot(rumo(s + 9.0)) < 0.97:
			continue
		var m := _poe(_arco(tipo == "drone", [Efeitos.FESTA[i % 7], Color("f7f7f2")]), s)
		_portas.append({no = m, s = s})
	if tipo != "drone":
		var seta := Fabrica.malha("seta_chao", func():
			var f := Forma.new()
			for s in [-1.0, 1.0]:
				f.caixa(Color("ffe14a"), Vector3(-0.9, 0.05, 1.25 * s), Vector3(3.4, 0.08, 0.9), Vector3(0, 0.72 * s, 0))
			return f.malha())
		for i in range(1, int(volta / 28.0)):
			_poe(seta, i * 28.0)
	if tipo == "moto":
		# uma rampa no meio de cada reta
		for i in range(3, int(volta / PASSO) - 6, 2):
			var s := i * PASSO
			if (_rampas.is_empty() or s - _rampas[-1] > 62.0) and rumo(s - 24.0).dot(rumo(s + 12.0)) > 0.995 and rumo(s + 75.0).dot(rumo(s)) > 0.99 and s > 36.0 and s < volta - 40.0:
				_rampas.append(s)
				var r := Fabrica.Rampa.new()
				_pista.add_child(r)
				r.look_at_from_position(ponto(s), ponto(s) + rumo(s))
	for s: float in obstaculos:
		_monta_obstaculo(s, obstaculos[s])


func _poe(m: Mesh, s: float) -> MeshInstance3D:
	var i := MeshInstance3D.new()
	i.mesh = m
	i.visibility_range_end = 300.0
	_pista.add_child(i)
	i.global_position = ponto(s)
	var d := rumo(s)
	i.rotation.y = atan2(-d.z, d.x)
	return i


func _monta_obstaculo(s: float, qual: String) -> void:
	if qual == "carro":
		# parede de caixas que só o carro arrebenta
		var d := rumo(s)
		var base := Transform3D(Basis(Vector3.UP, atan2(-d.z, d.x)), ponto(s))
		var lista := []
		for i in 30:
			var o := Objeto.new()
			o.mass = 2.0
			o.pulo = 9.0
			o.set_meta("parede", true)
			o.desenha(Fabrica.malha("caixona%d" % (i % 2), func():
				var cor := Color("d9a15b") if i % 2 else Color("e2574c")
				return Forma.new().caixa(cor, Vector3.ZERO, Vector3.ONE * 2.3).caixa(cor.lightened(0.45), Vector3.ZERO, Vector3(2.34, 0.5, 2.34)).caixa(cor.lightened(0.45), Vector3.ZERO, Vector3(2.34, 2.34, 0.5)).malha())).visibility_range_end = 260.0
			var b := BoxShape3D.new()
			b.size = Vector3.ONE * 2.3
			o.forma(b)
			_pista.add_child(o)
			o.global_transform = base * Transform3D(Basis.IDENTITY, Vector3(0, 1.17 + (i / 10) * 2.34, (i % 10 - 4.5) * 2.36))
			lista.append(o)
		for o in lista:
			o.pilha = lista
	else:
		_poe(Fabrica.malha("muro_" + qual, func():
			var f := Forma.new()
			if qual == "drone":
				# muro alto de blocos: só voando
				for y in 5:
					for z in 10:
						f.caixa(Efeitos.FESTA[(y * 3 + z) % 7], Vector3(0, y * 2.6 + 1.3, (z - 4.5) * 2.7 + (y % 2) * 0.6), Vector3(2.4, 2.5, 2.6))
			else:
				# fresta fina: só a moto cabe
				for l in [-1.0, 1.0]:
					for y in 4:
						f.caixa(Color("8a4fe0") if y % 2 else Color("ffc928"), Vector3(0, y * 2.4 + 1.2, 7.3 * l), Vector3(2.6, 2.4, 11.6))
				f.caixa(Color("e5322d"), Vector3(0, 10.2, 0), Vector3(2.8, 1.2, 26.4))
			return f.malha()), s)
	var placa := _poe(Forma.modelo(qual, ""), s)
	placa.position.y += MURO + 5.0
	placa.scale = Vector3.ONE * 2.2
	placa.set_meta("placa", true)


func _corre(delta: float) -> void:
	var v := alvo
	# onde ele está no caminho: o ponto mais perto, só um pouco para trás ou para a frente
	var melhor := INF
	var s := andou
	for i in range(-4, 12):
		var q := andou + i * PASSO
		if q < 0.0 or q > total:
			continue
		var d := (ponto(q) - v.global_position) * (Vector3.ONE if tipo == "drone" else Vector3(1, 0, 1))
		if d.length() < melhor:
			melhor = d.length()
			s = q
	_sem_avanco = 0.0 if s > andou else _sem_avanco + delta
	andou = s
	for p in _portas:
		if fposmod(andou, total / voltas) > p.s - 4.0 and fposmod(andou, total / voltas) < p.s + 14.0 and not p.has("foi%d" % int(andou / (total / voltas))):
			p["foi%d" % int(andou / (total / voltas))] = true
			Som.toca("nota", v.global_position, 0.0, 0.8 + 0.08 * _portas.find(p))
			Efeitos.estrelas(v.global_position + Vector3.UP * 2, 18)
	if andou > total - PASSO * 2.0:
		_chegou()
		return
	if melhor > PERDEU or _sem_avanco > 40.0:
		_acaba()
		return
	if v.explodido:
		return
	_cuida_obstaculo(delta)
	# a curva ele faz junto com o jogo: empurrar para a frente já basta
	var c := v.controles.direcao
	if c.y > 0.1 or v.turbo > 0.0 or absf(c.x) > 0.3 and c.y > -0.3:
		var ate := ponto(andou + clampf(v.velocity.length() * 0.75, 10.0, 26.0)) - v.global_position
		var falta := angle_difference(v.rotation.y, atan2(-ate.x, -ate.z))
		v.rotation.y += clampf(falta * 3.0, -AJUDA, AJUDA) * (1.0 if absf(falta) < 2.0 else 0.4) * delta
		if absf(falta) > 0.35 and v.velocity.length() > 15.0:
			# alivia na esquina
			v.velocity -= v.velocity * Vector3(1, 0, 1) * 1.1 * delta
	if get_parent().veiculos.drone == v and not v.controles.subindo and not v.controles.descendo:
		var alto := ponto(andou + 12.0).y + (0.0 if tipo == "drone" else 5.0)
		for o: float in obstaculos:
			if obstaculos[o] == "drone" and andou > o - 50.0 and andou < o + 8.0:
				alto = 10.2 + MURO + 3.5
		v.global_position.y = move_toward(v.global_position.y, alto, 15.0 * delta)


func _cuida_obstaculo(delta: float) -> void:
	var c := alvo.controles
	c.chama = ""
	for s: float in obstaculos:
		var falta := s - andou
		if falta < -6.0 or falta > 70.0:
			continue
		var certo: String = obstaculos[s]
		if get_parent().veiculos[certo] == alvo:
			if certo == "moto" and falta > 0.0 and falta < 45.0:
				# alinha com a fresta
				var d := rumo(s)
				var fora := (alvo.global_position - ponto(s))
				var lado := d.cross(Vector3.UP)
				alvo.global_position -= lado * fora.dot(lado) * minf(3.0 * delta, 1.0)
			return
		c.chama = certo
		var d := rumo(s)
		var ate := (ponto(s) - alvo.global_position).dot(d)
		if ate > QUASE:
			return
		# encostou: se já tentou, o jogo troca por ele
		_esbarrou += 1.0
		if _esbarrou >= 2.0:
			_esbarrou = 0.0
			c.chama = ""
			get_parent().troca(certo)
		else:
			Som.toca("mola", alvo.global_position, 3.0)
			Efeitos.estrelas(alvo.global_position + d * 2.0, 14)
		alvo.turbo = 0.0
		alvo.global_position -= d * (QUASE - ate + 0.5)
		alvo.velocity = -d * 13.0 + Vector3.UP * 4.0
		return


func _anda_rivais(delta: float) -> void:
	for i in rivais.size():
		var r := rivais[i]
		var s: float = r.get_meta("s")
		var tonto: float = maxf(r.get_meta("tonto") - delta, 0.0)
		r.set_meta("tonto", tonto)
		if delta > 0.0:
			# ora na frente, ora atrás, sempre por perto e nunca aos saltos
			var quer := andou + 9.0 * sin(_tempo * 0.35 + i * 2.1) + 5.0
			var base := maxf(alvo.velocity.length(), 9.0)
			var v := clampf(base + (quer - s) * 0.5, 3.0, 46.0)
			if s > andou + 32.0:
				v = 3.0
			if tonto > 0.0:
				v = 5.0
			r.set_meta("v", move_toward(r.get_meta("v"), v, 22.0 * delta))
			s = minf(s + r.get_meta("v") * delta, total - PASSO)
			r.set_meta("s", s)
		var d := rumo(s)
		var lado: float = r.get_meta("lado")
		var y := 0.8
		if tipo == "drone":
			y = 1.5 * sin(_tempo * 1.3 + i * 2.0)
		for q in _rampas:
			var x := fposmod(s, total / voltas) - q
			if x > -5.5 and x < 20.0:
				lado *= 0.35
				y += 1.9 * (x + 5.5) / 5.5 if x < 0.0 else maxf(1.9 + 0.24 * x - 0.017 * x * x, 0.0)
		for o: float in obstaculos:
			var qual: String = obstaculos[o]
			if s > o - 16.0 and s < o + 4.0 and r.get_meta("tipo") != qual:
				_veste(r, qual)
				Efeitos.estrelas(r.global_position, 14)
			if absf(s - o) < 14.0 and qual == "moto":
				lado *= absf(s - o) / 14.0
			if qual == "drone":
				y += smoothstep(38.0, 10.0, absf(s - o)) * (MURO + 2.0)
		if r.get_meta("tipo") == "drone" and tipo != "drone":
			y += 3.0
		r.global_position = ponto(s) + d.cross(Vector3.UP) * lado + Vector3.UP * y
		r.rotation.y = atan2(-d.x, -d.z) + tonto * 11.0
		if delta > 0.0 and tonto <= 0.0 and not alvo.explodido and r.global_position.distance_to(alvo.global_position) < 2.6:
			r.set_meta("tonto", 1.1)
			Som.toca("mola", r.global_position, 2.0)
			Efeitos.estrelas(r.global_position, 12)
			alvo.empurra((alvo.global_position - r.global_position).normalized() * 4.0)


func _chegou() -> void:
	estado = FESTA
	chegadas += 1
	_tempo = 0.0
	prende_troca = false
	alvo.controles.chama = ""
	Som.toca("palmas", alvo.global_position, 5.0)
	Som.toca("risada", alvo.global_position)
	for r in rivais:
		r.vivo = false
		r.set_meta("de", r.global_position)


## Todos pulam em volta dele, chegue como chegar.
func _festeja(delta: float) -> void:
	var antes := int(_tempo / 0.7)
	for i in rivais.size():
		var r := rivais[i]
		var a := i * TAU / 3.0 + _tempo * 0.9
		var ate := alvo.global_position + Vector3(cos(a), 0, sin(a)) * 6.5 + Vector3.UP * absf(sin(_tempo * 5.0 + i)) * 2.2
		r.global_position = r.global_position.lerp(ate, 1.0 - exp(-4.0 * delta))
		r.rotation.y += 5.0 * delta
	if _tempo < 4.2 and int((_tempo - delta) / 0.7) != antes:
		Efeitos.confete(alvo.global_position + Vector3.UP * 5, 60, 13.0)
	if _tempo > 5.5:
		_acaba()


func _acaba() -> void:
	estado = PARADA
	prende_troca = false
	_pode = false
	alvo.controles.chama = ""
	get_parent().get_node("Transito").rota = PackedVector3Array()
	for r in rivais:
		Efeitos.estrelas(r.global_position, 14)
		r.queue_free()
	rivais.clear()
	_pista.queue_free()
