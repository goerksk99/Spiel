extends Node

# NEON BREAKERS – Ton (Autoload /root/Audio, bleibt über Szenenwechsel erhalten)
# Klänge liegen in res://art/audio (CC0, Herkunft siehe README dort; gemischt mit
# Tools/audio/build_audio.py). Gibt es "name_1", "name_2" …, wird jedes Mal ein
# anderer davon gespielt.

const Profile = preload("res://profile.gd")
const DIR := "res://art/audio/"
const SFX_POOL := 18
const MUSIC_FADE := 1.2
# Nach dem Auftakt springt die Musik hierher zurück (Sekunden)
const MUSIC := {"menu": 0.0, "battle": 9.60141, "finale": 16.99116}
# Feinabstimmung einzelner Klänge in dB (ohne Eintrag: 0)
const LEVEL := {
	"swing": -10.0, "swing_heavy": -7.0, "step_wood": -20.0, "step_stone": -20.0, "step_grass": -18.0, "step_dirt": -19.0, "step_wet": -17.0, "land": -8.0, "dash": -7.0, "vanish": -5.0,
	"hit": -4.0, "hit_heavy": -1.0, "crash": -3.0, "block": -5.0, "parry": -3.0, "break": -5.0, "pickup": -8.0, "charge": -8.0,
	"ko": 0.0, "ultimate": 2.0, "overdrive": 0.0, "storm": -6.0, "win": -3.0,
	"kai": -9.0, "kai_thunder": -2.0, "mora": -6.0, "mora_chains": -4.0, "mora_anchor": 0.0,
	"yuna": -7.0, "yuna_comet": -5.0, "yuna_stars": -5.0, "jinx": -7.0, "jinx_glitch": -6.0, "jinx_collapse": -2.0,
	"ren": -7.0, "ren_ring": -5.0, "ren_cut": -4.0,
	"ui_move": -16.0, "ui_ok": -10.0, "ui_back": -12.0,
	"say_ready": -4.0, "say_fight": -3.0, "say_final": -3.0, "say_win": -3.0, "say_lose": -4.0}
# Mindestabstand gleicher Klänge in ms: zwölf Kämpfer sollen nicht zu Lärm verschmelzen
const MIN_GAP := 45

var music_volume := 0.7
var sfx_volume := 0.8
var music_key := ""
var players_music: Array = []
var players_sfx: Array = []
var variants: Dictionary = {}       # Name -> Array[AudioStream]
var last_played: Dictionary = {}
var played: Dictionary = {}         # Zähler für Tests, läuft auch ohne Tonausgabe
var active_music := 0
var pool_index := 0
var rng := RandomNumberGenerator.new()
var duck_db := 0.0
var duck_tween: Tween = null
var air := AudioStreamPlayer.new()      # Wind und Vögel, überall gleich laut

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for bus in ["Music", "SFX"]:
		if AudioServer.get_bus_index(bus) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, bus)
			AudioServer.set_bus_send(AudioServer.bus_count - 1, "Master")
	if AudioServer.get_bus_effect_count(0) == 0:      # fängt Spitzen ab, wenn vieles gleichzeitig knallt
		var limiter := AudioEffectHardLimiter.new()
		limiter.ceiling_db = -0.5
		AudioServer.add_bus_effect(0, limiter)
	for i in range(2):
		players_music.append(_player("Music"))
	for i in range(SFX_POOL):
		players_sfx.append(_player("SFX"))
	var profile = Profile.new()
	set_music_volume(float(profile.data.music_vol))
	set_sfx_volume(float(profile.data.sfx_vol))
	air.bus = "SFX"
	add_child(air)
	_scan()

func _player(bus: String) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.bus = bus
	add_child(p)
	return p

func _exit_tree() -> void:
	for p in players_music + players_sfx + [air]:
		p.stop()
		p.stream = null
	variants.clear()

# Alle Klänge laden; im Export liegen nur die .import-Dateien im Ordner
func _scan() -> void:
	for file in DirAccess.get_files_at(DIR):
		var file_name := String(file).trim_suffix(".import").trim_suffix(".remap")
		if not file_name.ends_with(".ogg") or file_name.begins_with("music_") or file_name.begins_with("amb_"):
			continue
		var full := file_name.get_basename()
		var tail := full.get_slice("_", full.get_slice_count("_") - 1)
		var key := full.trim_suffix("_" + tail) if tail.is_valid_int() else full
		if not variants.has(key):
			variants[key] = []
		var stream = load(DIR + file_name)
		if stream != null and not variants[key].has(stream):
			variants[key].append(stream)

func has_sound(key: String) -> bool:
	return variants.has(key) and not variants[key].is_empty()

# ---------------------------------------------------------------- Lautstärke (0..1)

func _apply(bus: String, value: float) -> void:
	var idx := AudioServer.get_bus_index(bus)
	AudioServer.set_bus_mute(idx, value <= 0.001)
	AudioServer.set_bus_volume_db(idx, linear_to_db(maxf(value * value, 0.0001)))      # quadratisch: gleichmäßig fürs Ohr

func set_music_volume(value: float) -> void:
	music_volume = clampf(value, 0.0, 1.0)
	_apply("Music", music_volume)
	_set_duck(duck_db)

func set_sfx_volume(value: float) -> void:
	sfx_volume = clampf(value, 0.0, 1.0)
	_apply("SFX", sfx_volume)

# ---------------------------------------------------------------- Musik

func start_music(key := "battle") -> void:
	if key == music_key:
		return
	music_key = key
	if DisplayServer.get_name() == "headless":
		return
	var stream: AudioStreamOggVorbis = load(DIR + "music_%s.ogg" % key)
	if stream == null:
		return
	stream.loop = true
	stream.loop_offset = float(MUSIC.get(key, 0.0))
	var old: AudioStreamPlayer = players_music[active_music]
	active_music = 1 - active_music
	var next: AudioStreamPlayer = players_music[active_music]
	next.stream = stream
	next.volume_db = -40.0 if old.playing else 0.0
	next.play()
	var tw := create_tween().set_parallel()
	tw.tween_property(next, "volume_db", 0.0, MUSIC_FADE * 0.5)
	if old.playing:
		tw.tween_property(old, "volume_db", -50.0, MUSIC_FADE)
		tw.chain().tween_callback(old.stop)

# Musik kurz zurücknehmen, damit Ultimates und Ansagen Platz haben. Geht über den Bus,
# damit es dem Überblenden zwischen zwei Stücken nicht in die Quere kommt.
func duck(seconds: float, db := -9.0) -> void:
	if duck_tween != null and duck_tween.is_valid():
		duck_tween.kill()
	duck_tween = create_tween()
	duck_tween.tween_method(_set_duck, duck_db, minf(db, duck_db), 0.12)
	duck_tween.tween_interval(seconds)
	duck_tween.tween_method(_set_duck, minf(db, duck_db), 0.0, 0.7)

func _set_duck(db: float) -> void:
	duck_db = db
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Music"), linear_to_db(maxf(music_volume * music_volume, 0.0001)) + db)

# ---------------------------------------------------------------- Umgebung

func _loop(key: String) -> AudioStream:
	var stream: AudioStreamOggVorbis = load(DIR + key + ".ogg")
	stream.loop = true
	return stream

func start_ambience() -> void:
	if air.playing or DisplayServer.get_name() == "headless":
		return
	air.stream = _loop("amb_air")
	air.volume_db = -16.0
	air.play()

# Dauerklang an einem Ort der Arena (Teich, Wasserfall): näher dran wird er lauter
func place_loop(parent: Node3D, key: String, at: Vector3, reach: float, size: float) -> void:
	var p := AudioStreamPlayer3D.new()
	p.name = key
	p.stream = _loop(key)
	p.bus = "SFX"
	p.position = at
	p.unit_size = size
	p.max_distance = reach
	p.volume_db = -8.0
	p.autoplay = DisplayServer.get_name() != "headless"
	parent.add_child(p)

# ---------------------------------------------------------------- Effekte

func play_sfx(key: String, db := 0.0, pitch := 1.0) -> void:
	if not has_sound(key):
		push_warning("Klang fehlt: " + key)
		return
	played[key] = int(played.get(key, 0)) + 1
	if key.begins_with("say_"):
		duck(0.9, -6.0)
	if DisplayServer.get_name() == "headless" or sfx_volume <= 0.001:
		return
	var now := Time.get_ticks_msec()
	if now - int(last_played.get(key, -1000)) < MIN_GAP:
		return
	last_played[key] = now
	var list: Array = variants[key]
	var p: AudioStreamPlayer = players_sfx[pool_index % SFX_POOL]
	for i in range(SFX_POOL):      # möglichst einen freien Kanal nehmen
		if not p.playing:
			break
		pool_index += 1
		p = players_sfx[pool_index % SFX_POOL]
	pool_index += 1
	p.stream = list[rng.randi() % list.size()]
	p.volume_db = float(LEVEL.get(key, 0.0)) + db
	var wobble := 0.0 if key.begins_with("say_") or key.begins_with("ui_") else 0.05
	p.pitch_scale = pitch * rng.randf_range(1.0 - wobble, 1.0 + wobble)
	p.play()
