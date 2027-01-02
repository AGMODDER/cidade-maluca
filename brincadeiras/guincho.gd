class_name Guincho
extends Brincadeira
# Um carro quebrado soltando fumaça. Encostou, engata no cabo; na oficina ele é consertado, buzina e vai embora feliz.

const QUEBROU := Vector3(-20, 0, 1.5)
const OFICINA := Vector3(20, 0, -6.6)
const CABO := 5.0

var consertou := 0
var puxando := false
var _carro: MeshInstance3D
var _cabo: MeshInstance3D
var _balao: MeshInstance3D
var _ocupado := false
var _quem: Veiculo  # quem puxa; a câmera dele fica mais longe para mostrar o carro
var _qual := 0
var _alto := 0.0
var _tempo := 0.0
var _fumou := 0.0


func monta() -> void:
	var e := Color("1d2b45")
	var c := Color("9fb0c8")
	var v := Color("e5322d")
	var am := Color("ffc928")
	# oficina aberta para a rua, com uma chave de boca gigante em cima
	var f := Forma.new().caixa(c, OFICINA + Vector3(0, 2.6, -1.9), Vector3(9, 5.2, 0.4)).caixa(am, OFICINA + Vector3(0, 0.15, 0), Vector3(6, 0.3, 3.4))
	for s in [-1.0, 1.0]:
		f.caixa(c, OFICINA + Vector3(4.4 * s, 2.6, 0), Vector3(0.4, 5.2, 4.0)).tubo(e, OFICINA + Vector3(3.4 * s, 0.6, -1.0), 0.8, 0.8, 0.4).tubo(e, OFICINA + Vector3(3.4 * s, 1.0, -1.0), 0.8, 0.8, 0.4)
	for i in 9:
		f.caixa(v if i % 2 else Color("fbfbf5"), OFICINA + Vector3(i - 4.0, 5.4, 0.3), Vector3(1.0, 0.4, 5.0))
	# no chão, a vaga listrada de onde o cabo solta
	for i in 10:
		f.caixa(am if i % 2 else e, Vector3(OFICINA.x + (i - 4.5) * 1.1, 0.04, -3.9), Vector3(1.1, 0.06, 0.5))
	desenha(f.malha())
	desenha(chave(), OFICINA + Vector3(0, 8.4, 0)).scale = Vector3.ONE * 1.5
	_solido_da_oficina()
	_carro = desenha(null)
	_cabo = desenha(Fabrica.malha("guincho_cabo", func():
		return Forma.new().caixa(am, Vector3.ZERO, Vector3(0.16, 0.16, 1.0)).malha()))
	_cabo.visible = false
	_balao = desenha(Fabrica.malha("guincho_balao", func():
		var b := Color("fbfbf5")
		return Forma.new().bola(b, Vector3(0.45, 0, 0), Vector3(0.5, 3.4, 3.4)).bola(b, Vector3(0.45, -2.0, 1.0), Vector3.ONE * 0.6).soma(chave(), Transform3D(Basis(Vector3.UP, PI / 2) * Basis.from_scale(Vector3.ONE * 0.75), Vector3(-0.1, 0, 0)), Color.WHITE).malha()))
	_novo()


static func chave() -> Mesh:
	return Fabrica.malha("guincho_chave", func():
		var c := Color("5f7390")
		var f := Forma.new().caixa(c, Vector3.ZERO, Vector3(0.6, 2.4, 0.4), Vector3(0, 0, 0.6))
		for s in [-1.0, 1.0]:
			var p: Vector3 = Vector3(-sin(0.6), cos(0.6), 0) * 1.7 * s
			for k in 5:
				var a: float = 0.6 + PI / 2 * s + (k - 2) * 0.95 + PI
				f.bola(c, p + Vector3(cos(a), sin(a), 0) * 0.8, Vector3(0.6, 0.6, 0.45))
		return f.malha())


func _solido_da_oficina() -> void:
	var corpo := StaticBody3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(9, 5.2, 4.0)
	var n := CollisionShape3D.new()
	n.shape = b
	n.position = OFICINA + Vector3.UP * 2.6
	corpo.add_child(n)
	add_child(corpo)


## Cada vez quebra um carro diferente.
func _novo() -> void:
	_carro.mesh = load("res://objetos/carros/%d.res" % _qual)
	_qual = (_qual + 1) % 8
	_alto = -_carro.mesh.get_aabb().position.y
	_carro.position = QUEBROU + Vector3.UP * _alto
	_carro.rotation = Vector3(0, 0.5, 0)
	_carro.visible = true
	_balao.visible = true


func _physics_process(delta: float) -> void:
	if not acordada():
		if puxando:
			_solta()
			_novo()
		return
	_tempo += delta
	var p := onde()
	if _ocupado:
		return
	_balao.position = _carro.position + Vector3.UP * (4.6 + sin(_tempo * 3.0) * 0.2)
	_balao.rotation.y = atan2(-(p.z - _carro.position.z), p.x - _carro.position.x) + PI
	_fumou -= delta
	if _fumou <= 0.0:
		_fumou = 0.5
		Efeitos.fumaca(_carro.global_position + Vector3.UP * 1.2, Color("8f95a3"), 2.5)
	_carro.rotation.z = sin(_tempo * 9.0) * 0.03
	if not puxando:
		if not alvo.explodido and Vector2(p.x - _carro.position.x, p.z - _carro.position.z).length() < 2.6 + alvo.alcance and p.y < 7.0:
			puxando = true
			_balao.visible = false  # atrás dele, taparia a câmera
			_cabo.visible = true
			Som.toca("lata", alvo.global_position, 2.0)
			Som.toca("buzina", _carro.global_position, 0.0, 0.7)
			Efeitos.estrelas(_carro.global_position + Vector3.UP * 2, 25)
		return
	# bateu feio ou foi longe demais: o carro fica esperando de novo no lugar dele
	if alvo.explodido or p.length() > 75.0:
		_solta()
		_novo()
		return
	if _quem != alvo:
		if _quem:
			_quem.afasta = 1.0
		_quem = alvo
	alvo.afasta = maxf(alvo.afasta, 2.0)
	# vai atrás, seguro pelo cabo
	var d := Vector3(_carro.position.x - p.x, 0, _carro.position.z - p.z)
	if d.length() > CABO:
		var ate := Vector3(p.x, _alto, p.z) + d.normalized() * CABO
		_carro.position = _carro.position.lerp(ate, 1.0 - exp(-16.0 * delta))
	_carro.position.y = _alto
	_carro.rotation.y = lerp_angle(_carro.rotation.y, atan2(d.x, d.z), 1.0 - exp(-8.0 * delta))
	var a := p + Vector3.DOWN * 0.1
	var b := _carro.position - Vector3(0, _alto - 0.7, 0) - d.normalized() * 1.8
	if a.distance_to(b) > 0.2:
		_cabo.transform = Transform3D(Basis.looking_at(b - a, Vector3.UP if absf((b - a).normalized().y) < 0.95 else Vector3.RIGHT) * Basis.from_scale(Vector3(1, 1, a.distance_to(b))), (a + b) / 2.0)
	if absf(_carro.position.x - OFICINA.x) < 6.5 and absf(p.z) < 7.5 and p.y < 9.0:
		_conserta()


func _solta() -> void:
	puxando = false
	_cabo.visible = false
	if _quem:
		_quem.afasta = 1.0
	_quem = null


func _conserta() -> void:
	_solta()
	_ocupado = true
	_balao.visible = false
	var de := _carro.position
	var g := _carro.rotation.y
	var vaga := OFICINA + Vector3(0, 0.3 + _alto, 0)
	var t := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	t.tween_method(func(k: float):
		_carro.position = de.lerp(vaga, k) + Vector3.UP * sin(k * PI) * 2.0
		_carro.rotation = Vector3(0, lerp_angle(g, -PI / 2, k), 0), 0.0, 1.0, 0.6)
	for i in 5:
		t.tween_callback(func():
			Som.toca("lata", _carro.global_position, 1.0, 0.8 + i * 0.12)
			Efeitos.estrelas(_carro.global_position + Vector3.UP, 14))
		t.tween_property(_carro, "position:y", vaga.y + 0.5, 0.14)
		t.tween_property(_carro, "position:y", vaga.y, 0.14)
	t.tween_callback(func():
		consertou += 1
		Som.toca("palmas", _carro.global_position, 4.0)
		Som.toca("buzina", _carro.global_position, 3.0, 1.3)
		Efeitos.confete(_carro.global_position + Vector3.UP * 3, 110, 14.0))
	t.tween_interval(0.7)
	# volta para a rua, buzina e vai embora
	var rua := Vector3(OFICINA.x + 9.0, _alto, 3.0)
	t.tween_method(func(k: float): _carro.position = vaga.lerp(rua, k) + Vector3.UP * sin(k * PI) * 2.5, 0.0, 1.0, 0.8)
	t.tween_callback(func(): Som.toca("buzina", _carro.global_position, 2.0, 1.3))
	t.tween_property(_carro, "position:x", rua.x + 26.0, 2.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_callback(func():
		Efeitos.estrelas(_carro.global_position, 30)
		_carro.visible = false)
	t.tween_interval(4.0)
	t.tween_callback(func():
		_ocupado = false
		_novo())
