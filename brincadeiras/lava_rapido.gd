class_name LavaRapido
extends Brincadeira
# Poça de lama, túnel de escovas e poças de tinta. Entrou sujo, sai com espuma, gigante ou pequenininho, e depois se pinta inteiro.

const COMPRIDO := 16.0
const LARGO := 5.0  # meia largura por dentro
const LAMA := Vector3(-19, 0, 0)
const SURPRESAS := ["cor", "espuma", "gigante", "mini"]

var ultima := ""
var lavou := 0  # vezes que entrou sujo e saiu limpo
var tinta := Tinta.new()
var _sujo := false
var _dentro := false
var _escovas: Array[MeshInstance3D] = []
var _agua: Array[CPUParticles3D] = []


func monta() -> void:
	tinta.position = Vector3(16, 0, 0)
	add_child(tinta)
	tinta.constroi()
	var l := Forma.new()
	for i in 9:
		var a := i * 2.4
		l.tubo(Color("7a4a26") if i % 2 else Color("8c5a32"), LAMA + Vector3(cos(a) * (i % 3) * 1.1, 0.03 + i * 0.002, sin(a) * (i % 3) * 1.3), 1.9, 1.8, 0.05)
	desenha(l.malha())
	var f := Forma.new()
	for i in 4:
		var x := (i - 1.5) * COMPRIDO / 3.2
		var cor: Color = [Color("2f7de1"), Color("ffc928"), Color("ff6fb5"), Color("35b44a")][i]
		for s in [-1.0, 1.0]:
			f.caixa(cor, Vector3(x, 2.9, (LARGO + 0.9) * s), Vector3(1.0, 5.8, 1.0))
		f.caixa(cor, Vector3(x, 6.2, 0), Vector3(1.0, 1.0, LARGO * 2 + 2.8))
		for k in 7:
			f.bola(Color("e9f7ff"), Vector3(x, 6.9 + (k % 2) * 0.3, (k - 3) * 1.6), Vector3.ONE * (1.3 + (k % 3) * 0.3))
	desenha(f.malha())
	var rolo := Forma.new().tubo(Color("2f7de1"), Vector3.ZERO, 0.75, 0.75, 4.6)
	for i in 8:
		rolo.caixa(Color("7fd0ff") if i % 2 else Color("ff6fb5"), Vector3(cos(i * TAU / 8), 0, sin(i * TAU / 8)) * 0.85, Vector3(0.55, 4.5, 0.2), Vector3(0, -i * TAU / 8, 0))
	var m := rolo.malha()
	for x in [-5.0, 0.0, 5.0]:
		for s in [-1.0, 1.0]:
			_escovas.append(desenha(m, Vector3(x, 2.4, (LARGO - 0.2) * s)))
	for s in [-1.0, 1.0]:
		var j := Efeitos.jato(2.0, 40)
		j.position = Vector3(2.5 * s, 5.5, 0)
		j.direction = Vector3.DOWN
		j.spread = 50.0
		add_child(j)
		_agua.append(j)


func _process(delta: float) -> void:
	for i in _escovas.size():
		_escovas[i].rotate_y((9.0 if _dentro else 1.5) * delta * (1 if i % 2 else -1))


func _physics_process(_delta: float) -> void:
	tinta.alvo = alvo
	if not acordada():
		return
	var p := onde()
	if not _sujo and not alvo.explodido and p.y < 5.0 and Vector2(p.x - LAMA.x, p.z).length() < 3.4:
		_sujo = true
		alvo.veste("lama")
		Som.toca("plop", alvo.global_position, 4.0, 0.7)
		Efeitos.pecas(alvo.global_position, [Color("7a4a26"), Color("8c5a32")])
	var agora := absf(p.x) < COMPRIDO / 2 and absf(p.z) < LARGO + 0.5 and p.y < 6.0 and not alvo.explodido
	if agora == _dentro:
		return
	_dentro = agora
	for j in _agua:
		j.emitting = agora
	if agora:
		Som.toca("agua", global_position, 2.0)
		return
	if alvo.explodido:
		return
	var antes := ultima
	while ultima == antes:
		ultima = SURPRESAS.pick_random()
	alvo.veste(ultima)
	Som.toca("graca", alvo.global_position, 2.0)
	Efeitos.estrelas(alvo.global_position + Vector3.UP, 24)
	lavou += int(_sujo)
	_sujo = false
	Efeitos.agua(alvo.global_position, 40, 7.0)
