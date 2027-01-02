class_name Som
extends Node
# Toca sons curtos no lugar onde a coisa aconteceu. Som.toca("mola", onde) sorteia entre mola1, mola2...

const VOZES := 14
const RARO := 180.0  # segundos entre um pum e outro, no jogo todo: toda hora enjoa
static var _eu: Som
var _sons := {}  # família -> [AudioStream]
var _vozes: Array[AudioStreamPlayer3D] = []
var _vez := 0
var _pum := -INF


func _ready() -> void:
	_eu = self
	# teto de volume: muitas coisas batendo juntas não podem virar susto
	if AudioServer.get_bus_effect_count(0) == 0:
		var teto := AudioEffectHardLimiter.new()
		teto.ceiling_db = -4.0
		AudioServer.add_bus_effect(0, teto)
	for arq in ResourceLoader.list_directory("res://sons"):
		if arq.ends_with(".wav"):
			var familia := arq.get_basename().rstrip("0123456789")
			if not _sons.has(familia):
				_sons[familia] = []
			_sons[familia].append(load("res://sons/" + arq))
	for i in VOZES:
		var v := AudioStreamPlayer3D.new()
		v.unit_size = 14.0
		v.max_db = 0.0
		v.max_distance = 220.0
		add_child(v)
		_vozes.append(v)


## Som que se repete sem emenda, para motor e vento.
static func sem_fim(arq: String) -> AudioStreamWAV:
	var som: AudioStreamWAV = load("res://sons/%s.wav" % arq).duplicate()
	som.loop_mode = AudioStreamWAV.LOOP_FORWARD
	som.loop_end = int(som.get_length() * som.mix_rate)
	return som


## `tom` fixa a altura da nota; sem ele, varia um pouco a cada vez.
static func toca(familia: String, onde: Vector3, volume := 0.0, tom := 0.0) -> void:
	if not is_instance_valid(_eu):
		return
	assert(_eu._sons.has(familia), familia)
	if familia == "pum":
		var agora := Time.get_ticks_msec() / 1000.0
		if agora - _eu._pum < RARO:
			familia = "graca"
			tom = 0.0
		else:
			_eu._pum = agora
	var v := _eu._vozes[_eu._vez]
	_eu._vez = (_eu._vez + 1) % VOZES
	v.stream = _eu._sons[familia].pick_random()
	v.global_position = onde
	v.pitch_scale = tom if tom > 0.0 else randf_range(0.88, 1.15)
	v.volume_db = volume
	v.play()
