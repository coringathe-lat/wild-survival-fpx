class_name Sfx
extends Node

# Sons sintetizados em tempo de execução (ruído filtrado).
var rain: AudioStreamPlayer
var wind: AudioStreamPlayer
var step: AudioStreamPlayer
var night: AudioStreamPlayer
var thunder: AudioStreamPlayer
var pickup: AudioStreamPlayer
var craft: AudioStreamPlayer
var bite: AudioStreamPlayer

func _ready() -> void:
	rain = _player(_noise(2.0, 0.6, false), -60.0)
	wind = _player(_noise(3.0, 0.04, false), -18.0)
	step = _player(_noise(0.12, 0.2, true), -12.0)
	night = _player(cricket_stream(), -60.0)
	thunder = _player(_noise(2.8, 0.02, true), -4.0)
	pickup = _player(tone_stream([660.0, 990.0], 0.09), -14.0)
	craft = _player(tone_stream([180.0, 150.0, 210.0], 0.12), -8.0)
	bite = _player(_noise(0.25, 0.35, true), -10.0)
	night.play()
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

static func _wav(data: PackedByteArray, rate: int, loop: bool) -> AudioStreamWAV:
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = rate
	s.data = data
	if loop:
		s.loop_mode = AudioStreamWAV.LOOP_FORWARD
		s.loop_end = data.size() / 2
	return s

# notas curtas em sequência, com queda suave
static func tone_stream(notes: Array, length: float) -> AudioStreamWAV:
	var rate := 22050
	var per := int(length * rate)
	var data := PackedByteArray()
	data.resize(per * notes.size() * 2)
	for k in notes.size():
		var freq: float = notes[k]
		for i in per:
			var env := 1.0 - float(i) / per
			data.encode_s16((k * per + i) * 2, int(sin(TAU * freq * i / rate) * env * env * 14000.0))
	return _wav(data, rate, false)

static func cricket_stream() -> AudioStreamWAV:
	var rate := 22050
	var n := rate * 2
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in n:
		var t := float(i) / rate
		var chirp := maxf(sin(TAU * 18.0 * t), 0.0) if fmod(t, 0.5) < 0.22 else 0.0
		data.encode_s16(i * 2, int(sin(TAU * 4200.0 * t) * chirp * 5000.0))
	return _wav(data, rate, true)

static func howl_stream() -> AudioStreamWAV:
	var rate := 11025
	var n := rate * 3
	var data := PackedByteArray()
	data.resize(n * 2)
	var phase := 0.0
	for i in n:
		var t := float(i) / rate
		var freq := 320.0 + 260.0 * minf(t / 0.8, 1.0) - 140.0 * maxf(t - 2.0, 0.0) + sin(TAU * 5.0 * t) * 8.0
		phase += TAU * freq / rate
		var env := minf(t / 0.4, 1.0) * clampf((3.0 - t) / 0.8, 0.0, 1.0)
		data.encode_s16(i * 2, int((sin(phase) + 0.3 * sin(phase * 2.0)) * env * 9000.0))
	return _wav(data, rate, false)

# música calma do menu: quatro acordes com entrada e saída suaves
static func music_stream() -> AudioStreamWAV:
	var rate := 11025
	var chords: Array = [[110.0, 164.8, 220.0, 261.6], [87.3, 130.8, 174.6, 220.0], [130.8, 196.0, 261.6, 329.6], [98.0, 146.8, 196.0, 246.9]]
	var per := rate * 4
	var data := PackedByteArray()
	data.resize(per * chords.size() * 2)
	for k in chords.size():
		var notes: Array = chords[k]
		for i in per:
			var t := float(i) / rate
			var env := minf(t / 1.2, 1.0) * minf((4.0 - t) / 1.2, 1.0)
			var v := 0.0
			for f: float in notes:
				v += sin(TAU * f * t) + 0.25 * sin(TAU * f * 2.003 * t)
			data.encode_s16((k * per + i) * 2, int(v * env * 2200.0))
	return _wav(data, rate, true)
