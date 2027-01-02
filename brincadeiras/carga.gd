class_name Carga
extends Brincadeira
# O que obra, caminhão de lixo, sorvete e bichinhos têm em comum: encostou, a coisa sobe no veículo e vai junto.

const ATE := 65.0  # mais longe que isto, o que ele leva volta para o lugar

var levando: Array[MeshInstance3D] = []
var menor := 0.4  # tamanho em cima do veículo
var _cargas: Array[MeshInstance3D] = []


## Onde cada coisa espera na rua.
func _lugar(_i: int) -> Vector3:
	return Vector3.ZERO


## Falso quando ele foi embora ou está voando: não há o que fazer agora.
func _carrega(delta: float) -> bool:
	if not acordada() or onde().length() > ATE:
		for c in levando:
			_volta(_cargas.find(c))
		levando.clear()
		return false
	for k in levando.size():
		# duas pilhas baixas, para não tapar a rua
		var em := alvo.global_basis.x * (k % 2 - 0.5) * 1.1 + Vector3.UP * (1.3 * alvo.tamanho + (k / 2) * 0.75)
		levando[k].global_position = levando[k].global_position.lerp(alvo.global_position + em, 1.0 - exp(-(20.0 - k * 2.0) * delta))
		levando[k].rotation.y = lerp_angle(levando[k].rotation.y, alvo.global_rotation.y - global_rotation.y, 0.2)
	return not alvo.explodido


## Sobe no veículo tudo o que ele encostou.
func _apanha() -> void:
	var p := onde()
	for c in _cargas:
		if c.visible and c not in levando and not c.has_meta("entregue") and not c.has_meta("voando") and Vector2(p.x - c.position.x, p.z - c.position.z).length() < 1.9 + alvo.alcance and p.y < 6.0:
			levando.append(c)
			c.scale = Vector3.ONE * menor
			_apanhou(c)
			Som.toca("plop", alvo.global_position, 3.0, 0.8 + levando.size() * 0.1)
			Efeitos.estrelas(c.global_position, 10)


func _apanhou(_c: MeshInstance3D) -> void:
	pass


func _volta(i: int) -> void:
	var c := _cargas[i]
	c.visible = true
	c.remove_meta("entregue")
	c.position = _lugar(i)
	c.rotation = Vector3.ZERO
	c.scale = Vector3.ONE * 0.1
	c.create_tween().tween_property(c, "scale", Vector3.ONE, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Pula de onde está até `ate` (visto daqui) e chama `chegou`.
func _joga(c: Node3D, ate: Vector3, dura: float, chegou: Callable) -> void:
	var de := c.position
	var t := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	t.tween_method(func(k: float): c.position = de.lerp(ate, k) + Vector3.UP * sin(k * PI) * 3.5, 0.0, 1.0, dura)
	t.tween_callback(chegou)


## Festa: achata e estica três vezes.
func _quica(no: Node3D) -> void:
	var t := create_tween()
	for k in 3:
		t.tween_property(no, "scale", Vector3(1.08, 0.88, 1.08), 0.12)
		t.tween_property(no, "scale", Vector3.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _solido(onde_: Vector3, tam: Vector3) -> CollisionShape3D:
	var corpo := StaticBody3D.new()
	var b := BoxShape3D.new()
	b.size = tam
	var n := CollisionShape3D.new()
	n.shape = b
	n.position = onde_
	corpo.add_child(n)
	add_child(corpo)
	return n
