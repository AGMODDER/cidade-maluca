class_name Piano
extends Brincadeira
# Teclas gigantes atravessadas na rua. Sete notas e três surpresas.

const LARGA := 2.6
const TONS := [0, 2, 4, 5, 7, 9, 11]
const SURPRESAS := ["buzina", "pum", "risada"]

var tocada := -1
var _teclas: Array[MeshInstance3D] = []


func monta() -> void:
	for i in 10:
		var cor: Color = Color.from_hsv(i / 8.0, 0.75, 1.0) if i < 7 else Color("fbfbf5")
		var f := Forma.new().caixa(Color("1d2b45"), Vector3(0, 0.03, 0), Vector3(LARGA - 0.05, 0.06, 11.2)).caixa(cor, Vector3(0, 0.12, 0), Vector3(LARGA - 0.35, 0.16, 10.8))
		if i >= 7:
			# carinha: nesta tecla mora uma surpresa
			for s in [-1.0, 1.0]:
				f.bola(Color("1d2b45"), Vector3(0.3, 0.2, 0.9 * s), Vector3(0.45, 0.1, 0.45))
			f.bola(Color("e5322d"), Vector3(-0.45, 0.2, 0), Vector3(0.55, 0.1, 1.5))
		_teclas.append(desenha(f.malha(), Vector3((i - 4.5) * LARGA, 0, 0)))


func _physics_process(_delta: float) -> void:
	if not acordada():
		return
	var p := onde()
	var i := floori(p.x / LARGA + 5.0)
	if i < 0 or i > 9 or absf(p.z) > 5.8 or p.y > 4.5:
		i = -1
	if i == tocada:
		return
	tocada = i
	if i < 0:
		return
	var t := _teclas[i]
	if i < 7:
		Som.toca("nota", t.global_position, 2.0, 0.75 * pow(2.0, TONS[i] / 12.0))
	else:
		Som.toca(SURPRESAS[i - 7], t.global_position, 3.0)
		Efeitos.confete(t.global_position + Vector3.UP, 20, 7.0)
	var w := create_tween()
	w.tween_property(t, "position:y", -0.13, 0.05)
	w.tween_property(t, "position:y", 0.0, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
