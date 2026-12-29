class_name Sfx
extends Node

# Sons sintetizados em tempo de execução (ruído filtrado).
var rain: AudioStreamPlayer
var wind: AudioStreamPlayer
var step: AudioStreamPlayer

func _ready() -> void:
	rain = _player(_noise(2.0, 0.6, false), -60.0)
	wind = _player(_noise(3.0, 0.04, false), -18.0)
	step = _player(_noise(0.12, 0.2, true), -12.0)
	rain.play()
	wind.play()

func _player(stream: AudioStreamWAV, db: float) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.stream = stream
	p.volume_db = db
	add_child(p)
	return p

static func _noise(seconds: float, smooth: float, fade: bool) -> AudioStreamWAV:
	var rate := 22050
	var n := int(seconds * rate)
	var data := PackedByteArray()
	data.resize(n * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var last := 0.0
	var gain := 0.5 / sqrt(smooth)
	for i in n:
		last = lerpf(last, rng.randf_range(-1.0, 1.0), smooth)
		var env := 1.0 - float(i) / n if fade else 1.0
		data.encode_s16(i * 2, int(clampf(last * gain * env, -1.0, 1.0) * 24000.0))
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = rate
	s.data = data
	if not fade:
		s.loop_mode = AudioStreamWAV.LOOP_FORWARD
		s.loop_end = n
	return s

static func fire_stream() -> AudioStreamWAV:
	return _noise(1.5, 0.12, false)

static func chirp_stream() -> AudioStreamWAV:
	var rate := 22050
	var n := int(0.45 * rate)
	var data := PackedByteArray()
	data.resize(n * 2)
	var phase := 0.0
	for i in n:
		var t := float(i) / rate
		var syllable := fmod(t, 0.15) / 0.15
		phase += TAU * (2600.0 + 1500.0 * syllable) / rate
		data.encode_s16(i * 2, int(sin(phase) * sin(PI * syllable) * 9000.0))
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = rate
	s.data = data
	return s

static func water_stream() -> AudioStreamWAV:
	return _noise(2.5, 0.25, false)
