class_name Salto
extends Brincadeira
# Torre com uma rampa enorme. O disco da base leva até o alto; dali é só acelerar e ver onde cai: balões, piscina ou caixas.

const TOPO := 26.0
const LARGO := 5.0  # meia largura da pista
const FIM := 56.0  # onde a pista acaba e começa o voo
const DISCO := Vector3(-15, 0, 0)
const BALOES := Vector3(76, 0, 0)
const PISCINA := Vector3(92, 0, 0)
const CAIXAS := Vector3(110, 0, 0)
const RAIO_PISCINA := 7.0

var subidas := 0
var tchibuns := 0
var _seta: MeshInstance3D
var _coisas: Array[Objeto] = []
var _na_agua := false
var _vez := 0
var _tempo := 0.0


static func altura(x: float) -> float:
	if x < 6.0:
		return TOPO
	if x < 44.0:
		return lerpf(TOPO, 4.6, smoothstep(0.0, 1.0, (x - 6.0) / 38.0))
	return 4.6 + pow((x - 44.0) / 12.0, 1.6) * 3.4


func monta() -> void:
	var f := Forma.new()
	var faces := PackedVector3Array()
	var x := -7.0
	var n := 0
	while x < FIM - 0.01:
		var x2 := minf(x + 2.0, FIM)
		var a := Vector3(x, altura(x), 0)
		var b := Vector3(x2, altura(x2), 0)
		var ang := atan2(b.y - a.y, b.x - a.x)
		var c := a.distance_to(b) + 0.03
		var meio := (a + b) / 2.0
		f.caixa(Color("2fb5ff") if n % 2 else Color("f7f7f2"), meio + Vector3.DOWN * 0.15, Vector3(c, 0.3, LARGO * 2), Vector3(0, 0, ang))
		for s in [-1.0, 1.0]:
			f.caixa(Color("e5322d") if n % 2 else Color("ffc928"), meio + Vector3(0, 0.5, LARGO * s), Vector3(c, 1.3, 0.35), Vector3(0, 0, ang))
			var l := Vector3(0, 0, (LARGO - 0.2) * s)
			var h := Vector3.UP * 3.0
			faces.append_array([a + l, b + l, b + l + h, a + l, b + l + h, a + l + h])
		var w := Vector3(0, 0, LARGO)
		faces.append_array([a - w, b - w, b + w, a - w, b + w, a + w])
		x = x2
		n += 1
	# fundo da torre, para não cair de costas
	var q := [Vector3(-7, TOPO, -LARGO), Vector3(-7, TOPO, LARGO), Vector3(-7, TOPO + 3, LARGO), Vector3(-7, TOPO + 3, -LARGO)]
	faces.append_array([q[0], q[1], q[2], q[0], q[2], q[3]])
	f.caixa(Color("35b44a"), Vector3(-7, TOPO + 0.9, 0), Vector3(0.4, 1.8, LARGO * 2))
	for p in [-6.0, 5.0, 16.0, 26.0, 37.0, 48.0]:
		var h := altura(p)
		for s in [-1.0, 1.0]:
			f.caixa(Color("8a4fe0"), Vector3(p, h / 2, (LARGO + 0.4) * s), Vector3(0.9, h, 0.9))
	desenha(f.malha())
	var corpo := StaticBody3D.new()
	var forma := ConcavePolygonShape3D.new()
	forma.backface_collision = true
	forma.set_faces(faces)
	var no := CollisionShape3D.new()
	no.shape = forma
	corpo.add_child(no)
	add_child(corpo)

	var d := Forma.new().tubo(Color("35b44a"), Vector3(0, 0.08, 0), 4.0, 3.8, 0.16).anel(Color("f7f7f2"), Vector3(0, 0.18, 0), 3.2, 3.7, 0.5)
	desenha(d.malha(), DISCO)
	_seta = desenha(Forma.new().tubo(Color("35b44a"), Vector3(0, 0, 0), 0.5, 0.5, 2.0).tubo(Color("35b44a"), Vector3(0, 1.8, 0), 1.3, 0.0, 1.7).malha(), DISCO + Vector3.UP * 4.5)
	var ag := Forma.new().tubo(Color("49b8f5"), Vector3(0, 0.4, 0), RAIO_PISCINA, RAIO_PISCINA, 0.6)
	for i in 3:
		ag.anel([Color("ffc928"), Color("ff6fb5"), Color("35b44a")][i], Vector3(0, 0.2 + i * 0.35, 0), RAIO_PISCINA - 0.2, RAIO_PISCINA + 0.5)
	desenha(ag.malha(), PISCINA)
	_arruma()


func _arruma() -> void:
	for o in _coisas:
		o.queue_free()
	_coisas.clear()
	var sorte := RandomNumberGenerator.new()
	# da segunda vez em diante, cada vez ele cai numa coisa diferente
	var perto: String = ["baloes", "latas", "cones", "baloes"][_vez % 4]
	var longe: String = ["caixas", "baloes", "latas"][_vez % 3]
	_vez += 1
	for i in 5:
		_poe(perto, BALOES + Vector3((i % 2) * 3.0 - 1.5, 0, (i - 2) * 2.4), sorte)
	for i in 3:
		_poe(longe, CAIXAS + Vector3(0, 0, (i - 1) * 4.6), sorte)


func _poe(tipo: String, p: Vector3, sorte: RandomNumberGenerator) -> void:
	var giro := Transform3D(Basis(Vector3.UP, PI / 2 if tipo == "caixas" else 0.0), p)
	for o: Objeto in Fabrica.cria(tipo, sorte):
		o.transform = giro * o.transform
		add_child(o)
		_coisas.append(o)


func _physics_process(delta: float) -> void:
	if not acordada():
		return
	_tempo += delta
	_seta.position.y = 4.5 + sin(_tempo * 3.0) * 0.6
	_seta.rotation.y = _tempo
	var p := onde()
	if Engine.get_physics_frames() % 60 == 0 and p.distance_to(PISCINA) > 45.0:
		var agora := Time.get_ticks_msec() / 1000.0
		if _coisas.any(func(o): return o.mexido > 0.0 and agora - o.mexido > 8.0):
			_arruma()
	if alvo.explodido:
		return
	if alvo is not Drone:
		if Vector2(p.x - DISCO.x, p.z).length() < 3.8 and p.y < 3.0:
			subidas += 1
			Som.toca("mola", alvo.global_position, 2.0)
			Som.toca("graca", alvo.global_position)
			alvo.arremessa(to_global(Vector3(-2, TOPO + 1.0, 0)), rumo(), Callable(), 5.0)
			return
		# na pista o jogo segura a direção e o meio: cair de lado não tem graça
		if p.x > -4.0 and p.x < FIM and absf(p.z) < LARGO + 1.0 and absf(p.y - altura(p.x) - 1.0) < 2.5:
			alvo.rotation.y = lerp_angle(alvo.rotation.y, rumo() + clampf(p.z * 0.08, -0.3, 0.3), 1.0 - exp(-6.0 * delta))
	var agua := Vector2(p.x - PISCINA.x, p.z).length() < RAIO_PISCINA and p.y < 1.8
	if agua and not _na_agua:
		tchibum(alvo.velocity.length())
		if alvo is not Drone:
			alvo.velocity = alvo.velocity.limit_length(12.0) * Vector3(1, 0, 1) + Vector3.UP * 9.0
	_na_agua = agua


## Para onde a pista aponta.
func rumo() -> float:
	return global_rotation.y - PI / 2


func tchibum(forca: float) -> void:
	tchibuns += 1
	var o := to_global(PISCINA + Vector3.UP)
	o.x = alvo.global_position.x
	o.z = alvo.global_position.z
	Som.toca("agua", o, 4.0)
	Efeitos.agua(o, 140, clampf(forca * 0.5, 9.0, 17.0))
