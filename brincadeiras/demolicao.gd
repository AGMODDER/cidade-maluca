class_name Demolicao
extends Brincadeira
# Bola enorme pendurada. Empurrou, ela balança e derruba o prédio de blocos, que se monta de novo de outro jeito.

const CABO := 12.5
const BOLA := 2.2
const ALTURA := 15.3
const BLOCO := 2.0
const QUANTOS := 27
const PREDIO := 9.0  # distância do pórtico
const MONTA_DE_NOVO := 6.0

var quedas := 0
var formato := 0
var blocos: Array[Objeto] = []
var balanco := Vector2.ZERO  # deslocamento da bola em x e z
var _vel := Vector2.ZERO
var _pendulo: Node3D
var _caiu := 0.0
var _bateu := 0.0


func monta() -> void:
	var f := Forma.new()
	for s in [-1.0, 1.0]:
		for i in 8:
			f.caixa(Color("ffc928") if i % 2 else Color("1d2b45"), Vector3(0, i * 2.0 + 1.0, 7.4 * s), Vector3(1.0, 2.0, 1.0))
		f.caixa(Color("5b6475"), Vector3(0, 0.2, 7.4 * s), Vector3(3.4, 0.4, 2.0))
	f.caixa(Color("ff8a1f"), Vector3(0, ALTURA + 0.9, 0), Vector3(1.3, 1.3, 16.5))
	desenha(f.malha())
	_pendulo = Node3D.new()
	_pendulo.position.y = ALTURA
	add_child(_pendulo)
	var b := Forma.new().tubo(Color("1d2b45"), Vector3(0, -CABO / 2, 0), 0.12, 0.12, CABO).bola(Color("e5322d"), Vector3(0, -CABO, 0), Vector3.ONE * BOLA * 2).tubo(Color("1d2b45"), Vector3(0, -CABO + BOLA, 0), 0.7, 0.4, 0.6)
	for s in [-1.0, 1.0]:
		b.bola(Color.WHITE, Vector3(-1.85, -CABO + 0.5, 0.75 * s), Vector3(0.7, 1.2, 1.1)).bola(Color("1d2b45"), Vector3(-2.15, -CABO + 0.45, 0.7 * s), Vector3(0.35, 0.65, 0.55))
	for k in 7:
		var a := PI + PI * (k + 0.5) / 7.0
		b.bola(Color("1d2b45"), Vector3(-2.05, -CABO - 0.4 + sin(a) * 0.5, cos(a) * 0.9), Vector3.ONE * 0.3)
	var m := MeshInstance3D.new()
	m.mesh = b.malha()
	m.visibility_range_end = 260.0
	_pendulo.add_child(m)
	for i in QUANTOS:
		var o := Objeto.new()
		o.mass = 1.5
		o.pulo = 4.0
		o.leva = 0.6
		var cor: Color = Efeitos.FESTA[i % 7]
		o.desenha(Fabrica.malha("bloco" + cor.to_html(), func():
			var g := Forma.new().caixa(cor, Vector3.ZERO, Vector3.ONE * BLOCO * 0.98)
			for lado in 4:
				var gira := Basis(Vector3.UP, lado * PI / 2)
				for s in [-0.42, 0.42]:
					g.caixa(Color("dff4ff"), gira * Vector3(s, 0.1, BLOCO / 2), Vector3(0.5, 0.8, 0.06), Vector3(0, lado * PI / 2, 0))
			return g.malha()))
		var c := BoxShape3D.new()
		c.size = Vector3.ONE * BLOCO * 0.98
		o.forma(c)
		o.position = lugar(i)
		add_child(o)
		blocos.append(o)
	for o in blocos:
		o.pilha = blocos


## Onde vai cada bloco nos 5 formatos: prédio, castelo de duas torres, muralha, pirâmide e torre redonda.
func lugar(i: int) -> Vector3:
	var p := Vector3.ZERO
	match formato:
		0: p = Vector3((i / 3) % 2, i / 6, i % 3 - 1)
		1:
			if i < 20:
				p = Vector3((i / 2) % 2, i / 4, (-2 if i % 2 else 2))
			else:
				p = Vector3((i - 20) % 2, (i - 20) / 2, 0) if i < 26 else Vector3(0, 3, 0)
		2: p = Vector3(0, i / 6, i % 6 - 2.5)
		3:
			# pirâmide em pé: 7, 6, 5, 4, 3 e 2 blocos
			var fila := 0
			var k := i
			while k >= 7 - fila:
				k -= 7 - fila
				fila += 1
			p = Vector3(0, fila, k - (6 - fila) / 2.0)
		4:
			# torre redonda
			var a := (i % 9) * TAU / 9 + (i / 9) * TAU / 18
			p = Vector3(cos(a) * 1.55 + 0.6, i / 9, sin(a) * 1.55)
	return Vector3(PREDIO, BLOCO / 2, 0) + p * BLOCO * 1.01


func _physics_process(delta: float) -> void:
	if not acordada():
		return
	_bateu = maxf(_bateu - delta, 0.0)
	_vel += -balanco * (20.0 / CABO) * delta
	_vel *= exp(-0.25 * delta)
	balanco += _vel * delta
	# o cabo só vai até certo ponto
	balanco = balanco.limit_length(CABO * 0.86)
	_pendulo.rotation = Vector3(-asin(balanco.y / CABO), 0, asin(balanco.x / CABO))
	var bola := to_local(_pendulo.to_global(Vector3(0, -CABO, 0)))
	var p := onde()
	if not alvo.explodido and _bateu <= 0.0 and p.distance_to(bola) < BOLA + alvo.alcance * 0.8:
		_bateu = 0.5
		var v3 := global_basis.inverse() * alvo.velocity
		var v := Vector2(v3.x, v3.z)
		var para := Vector2(bola.x - p.x, bola.z - p.z).normalized()
		_vel += (v.normalized() * 0.6 + para * 0.4).normalized() * clampf(v.length() * 0.9, 9.0, 15.0)
		alvo.velocity *= 0.35
		Som.toca("lata", alvo.global_position, 4.0, 0.5)
		Efeitos.estrelas(to_global(bola), 16)
	if _caiu <= 0.0:
		if _vel.length() > 3.0 and blocos.any(func(o): return o.position.distance_to(bola) < BOLA + 1.3):
			_derruba(bola)
		elif blocos.any(func(o): return o.mexido > 0.0):
			_desabou()
		return
	_caiu -= delta
	if _caiu <= 0.0 and Vector2(p.x - PREDIO, p.z).length() < 11.0:
		_caiu = 0.5
	if _caiu <= 0.0:
		_levanta()


func _derruba(bola: Vector3) -> void:
	var v := global_basis * Vector3(_vel.x, 0, _vel.y)
	for o in blocos:
		o.acorda()
		var perto := clampf(1.0 - o.position.distance_to(bola) / 9.0, 0.1, 1.0)
		o.linear_velocity = v * perto * 1.3 + Vector3(randf_range(-2, 2), 5.0 * perto, randf_range(-2, 2))
		o.angular_velocity = Vector3(randf_range(-4, 4), randf_range(-4, 4), randf_range(-4, 4))
	_vel *= 0.5
	_desabou()


func _desabou() -> void:
	quedas += 1
	_caiu = MONTA_DE_NOVO
	var o := to_global(Vector3(PREDIO, 3, 0))
	Som.toca("boom", o, 0.0)
	Som.toca("caixa", o, 4.0, 0.7)
	Efeitos.fumaca(o, Color("e8dcc6"), 9.0)
	Efeitos.confete(o + Vector3.UP * 3, 60, 12.0)


func _levanta() -> void:
	formato = (formato + 1) % 5
	for i in blocos.size():
		var o := blocos[i]
		o.freeze = true
		o.linear_velocity = Vector3.ZERO
		o.angular_velocity = Vector3.ZERO
		o.mexido = 0.0
		o.gravity_scale = 1.0
		var casa := Transform3D(Basis.IDENTITY, lugar(i))
		var t := create_tween()
		t.tween_interval(i * 0.05)
		t.tween_property(o, "transform", casa.translated(Vector3.UP * 3.0), 0.5).set_trans(Tween.TRANS_SINE)
		t.tween_property(o, "transform", casa, 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		if i % 4 == 0:
			t.tween_callback(Som.toca.bind("caixa", to_global(casa.origin), -4.0, 1.0 + i * 0.03))
