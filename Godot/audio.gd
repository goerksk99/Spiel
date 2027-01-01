extends Node

# NEON BREAKERS – prozedurale Audio-Engine (keine externen Assets nötig)
# Erzeugt Synthwave-Loop und Arcade-SFX als AudioStreamWAV zur Laufzeit.
# Als Autoload unter /root/Audio registriert; bleibt über Szenenwechsel erhalten.

const RATE := 11025
const SFX_POOL := 10

var music_player: AudioStreamPlayer
var sfx_players: Array = []
var streams: Dictionary = {}
var music_enabled := true
var sfx_enabled := true
var pool_index := 0
var rng := RandomNumberGenerator.new()
var _noise_state := 1
const MUSIC_CACHE := "user://neon_music_v1.tres"

func _ready() -> void:
	rng.seed = 9001
	process_mode = Node.PROCESS_MODE_ALWAYS
	music_player = AudioStreamPlayer.new()
	music_player.volume_db = -15.0
	add_child(music_player)
	for i in range(SFX_POOL):
		var player := AudioStreamPlayer.new()
		player.volume_db = -5.0
		add_child(player)
		sfx_players.append(player)

func _exit_tree() -> void:
	if music_player != null:
		music_player.stop()
		music_player.stream = null
	for player in sfx_players:
		if player != null:
			player.stop()
			player.stream = null
	streams.clear()

func start_music() -> void:
	if not music_enabled or DisplayServer.get_name() == "headless":
		return
	var stream: AudioStreamWAV = _stream("music")
	if stream == null:
		return
	if music_player.stream != stream:
		music_player.stream = stream
	if not music_player.playing:
		music_player.play()

func toggle_music() -> void:
	music_enabled = not music_enabled
	if music_enabled:
		start_music()
	else:
		music_player.stop()

func play_sfx(key: String) -> void:
	if not sfx_enabled or sfx_players.is_empty() or DisplayServer.get_name() == "headless":
		return
	var stream: AudioStreamWAV = _stream(key)
	if stream == null:
		return
	var player: AudioStreamPlayer = sfx_players[pool_index % sfx_players.size()]
	pool_index += 1
	player.stream = stream
	player.pitch_scale = rng.randf_range(0.94, 1.06)
	player.play()

func _stream(key: String) -> AudioStreamWAV:
	if streams.has(key):
		return streams[key]
	var wav: AudioStreamWAV = null
	match key:
		"music": wav = _build_music_cached()
		"punch": wav = _build_punch()
		"heavy": wav = _build_heavy()
		"block": wav = _build_block()
		"parry": wav = _build_parry()
		"ko": wav = _build_ko()
		"pickup": wav = _build_pickup()
		"dash": wav = _build_dash()
		"overdrive": wav = _build_overdrive()
		"storm": wav = _build_storm()
	streams[key] = wav
	return wav

# ---------------------------------------------------------------- WAV-Bau

func _make_wav(samples: PackedFloat32Array, loop: bool = false) -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.stereo = false
	var count := samples.size()
	var bytes := PackedByteArray()
	bytes.resize(count * 2)
	for i in range(count):
		var value := clampf(samples[i], -1.0, 1.0)
		bytes.encode_s16(i * 2, int(round(value * 32000.0)))
	wav.data = bytes
	if loop:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = count
	return wav

func _dur(seconds: float) -> int:
	return int(seconds * RATE)

func _synth(seconds: float, callback: Callable, loop: bool = false) -> AudioStreamWAV:
	var count := _dur(seconds)
	var samples := PackedFloat32Array()
	samples.resize(count)
	for i in range(count):
		var t := float(i) / float(RATE)
		samples[i] = float(callback.call(t, seconds))
	return _make_wav(samples, loop)

func _env(t: float, attack: float, decay: float, length: float) -> float:
	if t < 0.0 or t >= length:
		return 0.0
	if t < attack:
		return t / attack
	return maxf(0.0, 1.0 - (t - attack) / maxf(decay, 0.001))

func _next_noise() -> float:
	# xorshift32 deterministischer Rauschgenerator
	_noise_state = (_noise_state ^ (_noise_state << 13)) & 0x7fffffff
	_noise_state = _noise_state ^ (_noise_state >> 17)
	_noise_state = (_noise_state ^ (_noise_state << 5)) & 0x7fffffff
	if _noise_state <= 0:
		_noise_state = 1
	return float(_noise_state % 20001) / 10000.0 - 1.0

func _build_punch() -> AudioStreamWAV:
	_noise_state = 12345
	return _synth(0.13, func(t: float, length: float) -> float:
		var n := _next_noise()
		var phase := t * (150.0 - 450.0 * t)
		var body := sin(TAU * phase) * 0.8
		return (body + n * 0.35) * _env(t, 0.004, length, length) * 0.7
	)

func _build_heavy() -> AudioStreamWAV:
	_noise_state = 54321
	return _synth(0.26, func(t: float, length: float) -> float:
		var n := _next_noise()
		var phase := t * (95.0 - 220.0 * t)
		var body := sin(TAU * phase) * 0.9 + sin(TAU * phase * 0.5) * 0.35
		return (body + n * 0.45) * _env(t, 0.005, length, length) * 0.85
	)

func _build_block() -> AudioStreamWAV:
	_noise_state = 999
	return _synth(0.09, func(t: float, length: float) -> float:
		var n := _next_noise()
		var click := sin(TAU * 420.0 * t) * 0.5 + sin(TAU * 880.0 * t) * 0.25
		return (click + n * 0.45) * _env(t, 0.002, length, length) * 0.55
	)

func _build_parry() -> AudioStreamWAV:
	return _synth(0.24, func(t: float, length: float) -> float:
		var sweep := 1250.0 - 1800.0 * t
		var ping := sin(TAU * sweep * t) * 0.55 + sin(TAU * sweep * 1.5 * t) * 0.25
		return ping * _env(t, 0.003, length, length) * 0.6
	)

func _build_ko() -> AudioStreamWAV:
	_noise_state = 77
	return _synth(0.45, func(t: float, length: float) -> float:
		var n := _next_noise()
		var sweep := 620.0 - 1200.0 * t
		var tone := sin(TAU * sweep * t) * 0.6 + sin(TAU * sweep * 0.5 * t) * 0.3
		return (tone + n * 0.2) * _env(t, 0.004, length, length) * 0.65
	)

func _build_pickup() -> AudioStreamWAV:
	return _synth(0.18, func(t: float, length: float) -> float:
		var freq := 520.0 if t < 0.07 else 780.0
		var tone := sin(TAU * freq * t) * 0.5
		return tone * _env(t, 0.003, length, length) * 0.55
	)

func _build_dash() -> AudioStreamWAV:
	_noise_state = 301
	return _synth(0.16, func(t: float, length: float) -> float:
		var n := _next_noise()
		var sweep := sin(TAU * (300.0 + 1400.0 * t) * t) * 0.2
		return (n * 0.35 + sweep) * _env(t, 0.01, length, length) * 0.5
	)

func _build_overdrive() -> AudioStreamWAV:
	return _synth(0.42, func(t: float, length: float) -> float:
		var sweep := 180.0 + 900.0 * t * t
		var tone := sin(TAU * sweep * t) * 0.45 + sin(TAU * sweep * 2.0 * t) * 0.18
		return tone * _env(t, 0.01, length, length) * 0.6
	)

func _build_storm() -> AudioStreamWAV:
	return _synth(0.5, func(t: float, length: float) -> float:
		var pulse := 0.5 + 0.5 * sin(TAU * 6.0 * t)
		var tone := sin(TAU * 210.0 * t) * 0.35 + sin(TAU * 315.0 * t) * 0.18
		return tone * pulse * _env(t, 0.02, length, length) * 0.5
	)

func _build_music_cached() -> AudioStreamWAV:
	if FileAccess.file_exists(MUSIC_CACHE):
		var res = load(MUSIC_CACHE)
		if res is AudioStreamWAV:
			return res
	var wav := _build_music()
	ResourceSaver.save(wav, MUSIC_CACHE)
	return wav

func _build_music() -> AudioStreamWAV:
	# 16 Beats bei 110 BPM (≈ 8,73 s) – Am / F / C / G, Bass + Arpeggio + Hi-Hat
	var beat := 60.0 / 110.0
	var length := beat * 16.0
	var count := _dur(length) + 1
	var samples := PackedFloat32Array()
	samples.resize(count)
	var chords := [
		[110.0, 130.81, 164.81],  # Am
		[87.31, 110.0, 130.81],   # F
		[130.81, 164.81, 196.0],  # C
		[98.0, 123.47, 146.83],   # G
	]
	_noise_state = 4242
	for i in range(count):
		var t := float(i) / float(RATE)
		var beat_pos := t / beat
		var bar := int(beat_pos / 4.0) % 4
		var chord: Array = chords[bar]
		var chord_t := fmod(t, beat * 4.0)
		var beat_phase := fmod(beat_pos, 1.0)
		var value := 0.0
		# Bass: Achtelnoten auf dem Grundton (Saw-ähnlich)
		var eighth := fmod(beat_pos * 2.0, 1.0)
		var bass_env := _env(eighth * beat * 0.5, 0.006, beat * 0.45, beat * 0.5)
		var root: float = chord[0]
		var bass_phase := t * root
		var bass := sin(TAU * bass_phase) * 0.55 + sin(TAU * bass_phase * 2.0) * 0.22 + sin(TAU * bass_phase * 3.0) * 0.08
		value += bass * bass_env * 0.42
		# Arpeggio: 16tel-Noten mit Pluck-Envelope
		var sixteenth := int(beat_pos * 4.0)
		var note_freq: float = chord[sixteenth % 3] * 2.0
		var arp_t := fmod(t, beat * 0.25)
		var arp_env := _env(arp_t, 0.004, beat * 0.24, beat * 0.25)
		value += (sin(TAU * note_freq * t) * 0.16 + sin(TAU * note_freq * 2.0 * t) * 0.05) * arp_env
		# Pad: weicher Akkordflächen-Anteil
		var pad := 0.0
		for freq in chord:
			pad += sin(TAU * float(freq) * 0.5 * t)
		value += pad * 0.045 * (0.6 + 0.4 * sin(TAU * chord_t / (beat * 4.0)))
		# Hi-Hat auf Off-Beats
		var hat_phase := fmod(beat_pos * 2.0 + 0.5, 1.0)
		if beat_phase > 0.5 or beat_phase < 0.25:
			var noise := _next_noise()
			value += noise * 0.07 * _env(hat_phase * beat * 0.5, 0.001, beat * 0.12, beat * 0.5)
		# Sanftes Ein-/Ausblenden an der Loop-Grenze
		var edge := minf(float(i), float(count - 1 - i)) / float(_dur(0.02))
		value *= clampf(edge, 0.0, 1.0)
		samples[i] = value
	return _make_wav(samples, true)
