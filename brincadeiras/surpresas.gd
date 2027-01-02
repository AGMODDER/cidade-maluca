class_name Surpresas
extends Brincadeira
# Caixas de presente na rua. Encostou, a tampa voa e um bicho pula, canta e dança. Cada vez que a caixa fecha, mora outro lá dentro.

const BICHOS := {"gato": "miau", "cachorro": "au", "vaca": "muu", "pato": "quac", "porco": "oinc", "sapo": "mola"}
const DANCA := 7.0
const CAIXAS := 6

var abriu := 0
var vistos := {}
var _caixas: Array[Node3D] = []


func monta() -> void:
	for i in CAIXAS:
		var c := Node3D.new()
		c.position = Vector3((i - 2.5) * 7.0, 0, 3.0 if i % 2 else -3.0)
		add_child(c)
		for parte in ["bicho", "fundo", "tampa"]:
			var m := MeshInstance3D.new()
			m.name = parte
			m.mesh = bicho(BICHOS.keys()[i]) if parte == "bicho" else _papel(parte, i % 3)
			m.visible = parte != "bicho"
			m.position.y = 2.1 if parte == "tampa" else 0.0
			m.visibility_range_end = 260.0
			c.add_child(m)
		c.set_meta("qual", i)
		c.set_meta("t", 0.0)
		_caixas.append(c)


static func _papel(parte: String, i: int) -> Mesh:
	return Fabrica.malha("surpresa_%s%d" % [parte, i], func():
		var cor: Color = [Color("ff4fa8"), Color("2fb5ff"), Color("8a4fe0")][i]
		var fita: Color = [Color("ffe14a"), Color("fbfbf5"), Color("3ccf5a")][i]
		var f := Forma.new()
		if parte == "tampa":
			f.caixa(cor.lightened(0.15), Vector3(0, 0.25, 0), Vector3(2.9, 0.5, 2.9)).caixa(fita, Vector3(0, 0.26, 0), Vector3(2.94, 0.52, 0.6)).caixa(fita, Vector3(0, 0.26, 0), Vector3(0.6, 0.52, 2.94))
			for s in [-1.0, 1.0]:
				f.bola(fita, Vector3(0.55 * s, 0.85, 0), Vector3(1.1, 0.7, 0.5))
		else:
			for s in [-1.0, 1.0]:
				f.caixa(cor, Vector3(1.2 * s, 1.05, 0), Vector3(0.2, 2.1, 2.6)).caixa(cor, Vector3(0, 1.05, 1.2 * s), Vector3(2.6, 2.1, 0.2))
				f.caixa(fita, Vector3(1.24 * s, 1.05, 0), Vector3(0.2, 2.1, 0.6)).caixa(fita, Vector3(0, 1.05, 1.24 * s), Vector3(0.6, 2.1, 0.2))
		return f.malha())


## Bicho de brinquedo sentado, com o rosto para -Z e uns 2 m de altura.
static func bicho(nome: String) -> Mesh:
	return Fabrica.malha("bicho_" + nome, func(): return Forma.new().molde(nome, [Color.WHITE, Color.WHITE, Color("ffc928")]).malha())


func _physics_process(delta: float) -> void:
	if not acordada():
		return
	var p := onde()
	for c in _caixas:
		var t: float = c.get_meta("t")
		var perto := Vector2(p.x - c.position.x, p.z - c.position.z).length()
		if t <= 0.0:
			if not alvo.explodido and perto < 1.7 + alvo.alcance and p.y < 6.0:
				abre(c)
			continue
		t -= delta
		var b: Node3D = c.get_node("bicho")
		var passou := DANCA - t
		b.position.y = 0.4 + minf(passou * 6.0, 1.9) + absf(sin(passou * 5.0)) * 0.8
		b.rotation.y = atan2(c.position.x - p.x, c.position.z - p.z) + sin(passou * 4.0) * 0.5
		b.scale = Vector3.ONE * (1.25 + 0.12 * sin(passou * 10.0))
		c.set_meta("t", maxf(t, 0.0001 if perto < 5.0 else 0.0))
		if c.get_meta("t") <= 0.0:
			_fecha(c)


func abre(c: Node3D) -> void:
	if c.get_meta("t") > 0.0:
		return
	c.set_meta("t", DANCA)
	abriu += 1
	var nome: String = BICHOS.keys()[c.get_meta("qual")]
	vistos[nome] = true
	c.get_node("bicho").visible = true
	var onde_ := c.global_position + Vector3.UP * 3
	Som.toca("pop", onde_, 2.0)
	Som.toca(BICHOS[nome], onde_, 4.0)
	Efeitos.confete(onde_, 45, 11.0)
	var tampa := c.get_node("tampa")
	var t := tampa.create_tween()
	t.tween_property(tampa, "position", Vector3(0, 6.5, 1.8), 0.3).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(tampa, "rotation:x", 2.6, 0.7)
	t.tween_property(tampa, "position", Vector3(0, 0.3, 2.4), 0.4).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)


func _fecha(c: Node3D) -> void:
	var qual := (int(c.get_meta("qual")) + 1) % BICHOS.size()
	c.set_meta("qual", qual)
	var b: MeshInstance3D = c.get_node("bicho")
	b.visible = false
	b.mesh = bicho(BICHOS.keys()[qual])
	var tampa := c.get_node("tampa")
	tampa.position = Vector3(0, 2.1, 0)
	tampa.rotation = Vector3.ZERO
	Som.toca("plop", c.global_position, 2.0)
	Efeitos.estrelas(c.global_position + Vector3.UP * 2, 12)
