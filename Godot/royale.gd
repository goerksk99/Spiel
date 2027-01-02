extends Node3D

# NEON BREAKERS – Battle Royale „Kurogane Junction“ (12 Kämpfer, Solo / Duos / Trios)
# Vereinfachter, eigenständiger Modus auf Basis der GDD-Regeln:
# Glitch-Storm, Team-Wiederbelebung (durch Schaden beschleunigt),
# Loot-Waffen, Map-Buffs, Blutrausch, Bounty-Jackpot, Umwelt-K.O. (Storm).

const Roster = preload("res://roster.gd")
const TOON = preload("res://toon.gdshader")
const RoyaleHUD = preload("res://royale_hud.gd")
const Coach = preload("res://coach.gd")
const PauseMenu = preload("res://pause_menu.gd")
const Ui = preload("res://ui_theme.gd")
const ProfileScript = preload("res://profile.gd")
const Fx = preload("res://fx.gd")
const Rigged = preload("res://rigged_character.gd")
const VroidChar = preload("res://vroid_character.gd")
const BattleFx = preload("res://battle_fx.gd")
const ArenaMap = preload("res://arena_map.gd")
const Signature = preload("res://signature.gd")

enum Mode { SOLO, DUOS, TRIOS }
const TEAM_SIZE := [1, 2, 3]
const CALLSIGNS := ["ROOK", "VEX", "NYX", "JUNO", "KILO", "ZED", "ASH", "RIN", "DAX", "SOL", "MOX"]

# [Startup, Aktiv, Recovery, Schaden, Hitstop in Ticks]
const MOVES := {
	"Jab": [6, 3, 12, 45, 2],
	"Cross": [9, 3, 16, 55, 2],
	"Heavy": [16, 4, 22, 95, 4],
	"Launcher": [14, 3, 20, 60, 4],
	"Dash": [0, 0, 16, 0, 0],
	"Counter": [8, 3, 18, 135, 4],
	"Volt Upper": [13, 4, 25, 105, 4],
	"Slipstream": [8, 3, 18, 85, 4],
	"Corner Rush": [12, 18, 26, 50, 4],
	"Chain Snare": [16, 3, 26, 65, 4],
	"Concrete Embrace": [22, 2, 30, 145, 4],
	"Anchor Drop": [20, 4, 26, 110, 4],
	"Rising Heel": [14, 4, 24, 80, 4],
	"Comet Step": [14, 4, 24, 100, 4],
	"Orbit Break": [16, 4, 26, 90, 4],
	"False Start": [5, 0, 12, 0, 0],
	"Rubberneck": [10, 3, 18, 95, 4],
	"Wrong Way": [16, 4, 26, 120, 4],
	"Palm Reversal": [1, 1, 8, 0, 0],
	"Fault Line": [10, 3, 18, 85, 4],
	"Bodyguard": [2, 0, 10, 0, 0],
	"Relay Strike": [6, 3, 16, 70, 4],
	"Roundhouse": [10, 4, 16, 60, 3],
	"Smash": [13, 4, 22, 90, 5],
	"Vanish Strike": [6, 4, 16, 75, 5],
	"Homing": [20, 0, 3, 0, 0],
	"Sign Throw": [10, 4, 18, 90, 4],
	"Weapon Light": [10, 4, 17, 60, 2],
	"Weapon Heavy": [24, 4, 29, 130, 4],
	"Weapon Break": [38, 4, 39, 220, 6],
}

const STORM_PHASES := [
	{"wait": 25.0, "shrink": 20.0, "radius": 15.0, "dps": 10.0},
	{"wait": 20.0, "shrink": 15.0, "radius": 10.5, "dps": 20.0},
	{"wait": 18.0, "shrink": 12.0, "radius": 6.5, "dps": 40.0},
	{"wait": 15.0, "shrink": 10.0, "radius": 3.0, "dps": 80.0},
	{"wait": 12.0, "shrink": 10.0, "radius": 0.8, "dps": 150.0},
]
const FINISHERS := {
	"Redline Finish": [12, 4, 24, 180, 4],
	"Iron Cathedral": [14, 4, 30, 220, 4],
	"Falling Constellation": [10, 22, 24, 87, 4],
	"Broken Panel": [10, 4, 24, 200, 4],
	"Silent Frame": [8, 4, 24, 240, 4]
}
# Angriffs-String: J J J J (Jab → Cross → Rundkick → Schmetterschlag).
# Nach einem Launcher (I) geht es mit J in der Luft weiter; der Schmetterschlag
# beendet die Luftkombo mit einem Aufprall am Boden.
const LIGHT_CHAIN := {"Jab": "Cross", "Cross": "Roundhouse", "Roundhouse": "Smash", "Launcher": "Cross"}
# Nahkampf-Moves, die auf den letzten Metern an das Ziel heranziehen
const MAGNET_MOVES := ["Jab", "Cross", "Roundhouse", "Smash", "Heavy", "Launcher", "Weapon Light", "Weapon Heavy", "Volt Upper", "Rising Heel"]
const GRAVITY := 24.0
const HOMING_RANGE := 7.5     # Energie-Sprint: J/K auf Distanz
const HOMING_SPEED := 27.0
const CHASE_COST := 15.0      # Vanish-Verfolgung nach Wegschleudern (Shift)
const CHASE_LIMIT := 3        # pro Kombo
const CHARGE_FLOW := 24.0     # Flow pro Sekunde beim Aufladen (C)
const CHARGE_OVERDRIVE := 7.0
const LOCK_RANGE := 11.0
const POPUP_FONT = preload("res://ui_font.tres")
const START_RADIUS := 20.0
const ARENA_LIMIT := 20.0
const LOOT_SPOTS := [
	["bat", -7.0, -7.0], ["knuckles", 8.0, 7.0], ["pipe", -10.0, 8.0], ["sign", 11.0, -3.0], ["lamp", -12.0, -8.0]
]
const POD_SPOTS := [
	["adrenalin", 4.0, 9.0], ["ghost", -5.0, 10.0], ["iron", 9.0, -9.0], ["magnet", -2.0, 11.0]
]

var mode := Mode.SOLO
var fighters: Array = []
var player: Dictionary = {}
var weapons: Dictionary = {}
var pods: Dictionary = {}
var storm_phase := 0
var storm_clock := 0.0
var storm_radius := START_RADIUS
var storm_tick := 0.0
var elapsed := 0.0
var match_over := false
var winner_team := -1
var player_place := 0
var player_in_storm := false
var notice := ""
var notice_timer := 0.0
var feed: Array = []
var camera: Camera3D
var camera_heading := Vector3(0, 0, 1)
var cam_distance := 6.6
var cam_look := Vector3(0, 1.15, 0)
var hud = RoyaleHUD.new()
var menu_bar: HBoxContainer
var mode_select := OptionButton.new()
var char_select := OptionButton.new()
var restart_btn := Button.new()
var rng := RandomNumberGenerator.new()
var player_buffer := ""
var player_buffer_ticks := 0
var player_combo := 0
var player_combo_timer := 0.0
var bounty_ring: MeshInstance3D
var storm_ring: MeshInstance3D
var flash_at := Vector3.ZERO
var impact := 0.0
var sim_tick := 0
var player_char := "Kai"
var popups: Array = []
var bot_block_chance := 0.42
var profile = null
var profile_recorded := false
var last_rewards: Dictionary = {}
var audio = null
# Netzwerk (Host autoritativ / Client mit Snapshots / Dedicated Server)
var net = null
var net_mode := ""
var net_dedicated := false
var net_peer_slots: Dictionary = {}
var net_controlled: Dictionary = {}
var net_next_slot := 1
var remote_inputs: Dictionary = {}
var net_pending_cmds: Array = []
var net_first_snapshot_logged := false
var net_heroes: Dictionary = {}      # Slot -> gewählte Figur des Mitspielers
var net_bytes := 0                   # gesendete bzw. empfangene Snapshot-Daten
const NET_RESTART := 12.0            # nach dem Ende startet der Host von selbst neu
# Kombo-Trainer und Tipps
static var training_request := false
static var bench_request := false
var training := false
var coach = null
var announced := {}
# Anime-Präsentation
var speedlines: ColorRect = null
var cutin_title := ""
var cutin_sub := ""
var cutin_color := Color.WHITE
var cutin_timer := 0.0
var last_od_ticks := 0.0
var arena: ArenaMap
var arena_lights: Array = []
var slowmo_timer := 0.0
var slow_accum := 0.0
var anim_time := 0.0              # Uhr für Animationen (läuft in Zeitlupe langsamer)
var punch := 0.0                  # Bildschirmwucht, nur bei Treffern mit Spielerbeteiligung
var impact_frame := 0.0           # kurzer Schwarz-Weiß-Impact bei Finishern
var screen_fx: ShaderMaterial = null
var cinematic_timer := 0.0        # Nahaufnahme bei Overdrive/Finisher (pausiert offline das Match)
var cinematic_total := 1.0
var cine: Dictionary = {}          # laufende Ultimate-Szene: Angreifer, Ziel, Kameraplan, Bühne
var present_headless := false      # Tests: Szenen auch ohne Bild abspielen
var glitch_level := 0.0
var face_light: OmniLight3D = null      # neutrales Aufhelllicht an der Szenenkamera, hält Gesichter lesbar
var win_time := 0.0
var pause = null                  # Pause-Menü (pause_menu.gd)
var hurt_marks: Array = []        # [Ort des Angreifers, Restzeit]: Trefferrichtung fürs HUD
var bot_pace := 1.0               # Denkpausen der Bots, größer = langsamer
var bot_parry_chance := 0.2
var bot_special_chance := 0.5
var bot_ult_chance := 0.08        # je Tick in Reichweite
var net_quiet := 0.0              # Sekunden seit dem letzten Stand vom Host
var net_retry := 6.0
var net_tries := 0
const NET_TRIES := 8
var lock_on := true
var lock_id := -1
var cam_free_timer := 0.0         # nach Maus-Drehung kurz nicht automatisch nachführen
# Hero-Spotlight fürs Hauptmenü: nur Arena + Kamera + ein großer Kämpfer,
# keine Spiel-Logik/HUD/Physik (Showcase-Modus, vor add_child setzen).
var showcase := false
var showcase_node: Node3D = null
var showcase_rim: OmniLight3D = null
var showcase_key: String = ""
var showcase_phase := 0.0
const SHOWCASE_SPOT := Vector3(0.15, 0.0, 0.35)
const SHOWCASE_YAW := 0.24

func _ready() -> void:
	profile = ProfileScript.new()
	player_char = profile.last_char()
	ArenaMap.detail = int(profile.data.detail)
	_apply_graphics()
	audio = get_node_or_null("/root/Audio")
	if audio != null:
		audio.start_music("menu" if showcase else "battle")
		audio.start_ambience()
	if showcase:
		_setup_showcase()
		for unused in [hud, mode_select, char_select, restart_btn]:      # im Menü nicht gebraucht
			unused.queue_free()
		return
	Fx.add_environment(self)
	build_arena()
	build_loot()
	var ring := TorusMesh.new()
	ring.inner_radius = 0.76
	ring.outer_radius = 0.86
	ring.rings = 24
	ring.ring_segments = 8
	bounty_ring = solid(self, ring, Vector3.ZERO, Color("#ffca65"))
	bounty_ring.material_override = Fx.toon_material(Color("#ffca65"), 1.2, 0.2)
	bounty_ring.visible = false
	# Glitch-Storm als Energiewand (Zylinder mit Radius 1, wird auf den Sturmradius skaliert)
	var storm_shape := CylinderMesh.new()
	storm_shape.top_radius = 1.0
	storm_shape.bottom_radius = 1.0
	storm_shape.height = 12.0
	storm_shape.radial_segments = 96
	storm_shape.rings = 1
	storm_shape.cap_top = false
	storm_shape.cap_bottom = false
	storm_ring = solid(self, storm_shape, Vector3.UP * 6.0, Color("#f24592"))
	storm_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	storm_ring.material_override = arena._shader("storm_wall")
	camera = Camera3D.new()
	add_child(camera)
	camera.fov = 50.0
	camera.make_current()
	var overlay := CanvasLayer.new()
	add_child(overlay)
	screen_fx = BattleFx.add_screen_fx(overlay)
	speedlines = Fx.add_speedlines(overlay)
	hud.royale = self
	Ui.set_color_blind(int(profile.data.cb) > 0)
	overlay.add_child(hud)
	hud.fit()
	var bar := HBoxContainer.new()
	overlay.add_child(bar)
	bar.position = Vector2(24, 136)
	bar.visible = false
	menu_bar = bar
	for title in ["Solo (12)", "Duos (6x2)", "Trios (4x3)"]:
		mode_select.add_item(title)
	mode_select.select(0)
	mode_select.item_selected.connect(select_mode)
	bar.add_child(mode_select)
	for entry in Roster.CHARS:
		char_select.add_item(entry)
	char_select.select(maxi(0, Roster.CHARS.find(player_char)))
	char_select.item_selected.connect(select_character)
	bar.add_child(char_select)
	restart_btn.text = "Neustart (R)"
	restart_btn.pressed.connect(start_match)
	bar.add_child(restart_btn)
	rng.seed = 1337
	_setup_net()
	training = net_mode == "" and (training_request or "--trainer" in OS.get_cmdline_user_args())
	training_request = false
	coach = Coach.new(self)
	pause = PauseMenu.new()
	overlay.add_child(pause)
	pause.setup(self)
	apply_bot_level()
	if net_mode == "client":
		mode_select.disabled = true
		char_select.disabled = true
		restart_btn.disabled = true
	start_match()
	if net_mode == "client" and int(net.my_slot) >= 0:      # Platz kam schon vor dem Szenenwechsel
		_on_net_slot_assigned(int(net.my_slot))
	if bench_request or "--bench" in OS.get_cmdline_user_args():
		bench_request = false
		var bench: Node = load("res://bench.gd").new()
		bench.name = "Bench"
		add_child(bench)

# Schwierigkeit der Bots: Reaktion und Entscheidungen, nie mehr Schaden oder Leben
func apply_bot_level() -> void:
	var level := clampi(int(profile.data.bots), 0, 2)
	bot_block_chance = [0.16, 0.42, 0.62][level]
	bot_parry_chance = [0.0, 0.2, 0.45][level]
	bot_special_chance = [0.25, 0.5, 0.72][level]
	bot_pace = [1.9, 1.0, 0.62][level]
	bot_ult_chance = [0.015, 0.08, 0.2][level]

# Eine Einstellung wurde im Pause-Menü geändert
func on_setting(id: String) -> void:
	match id:
		"bots": apply_bot_level()
		"detail": rebuild_arena(int(profile.data.detail))
		"hud": hud.fit()
		"tips": coach.begin_tips()

func leave_match() -> void:
	_leave_net()
	get_tree().change_scene_to_file("res://menu.tscn")

# Kantenglättung und Renderauflösung aus dem Profil
func _apply_graphics() -> void:
	if DisplayServer.get_name() == "headless":
		return
	ProfileScript.apply_graphics(get_tree().root, profile.data)

func select_mode(index: int) -> void:
	mode = index as Mode
	start_match()
	mode_select.release_focus()

func select_character(index: int) -> void:
	player_char = Roster.CHARS[index]
	if profile != null:
		profile.select_char(player_char)
	start_match()
	char_select.release_focus()

func team_count() -> int:
	return 12 / int(TEAM_SIZE[mode])

func mode_title() -> String:
	match mode:
		Mode.DUOS:
			return "DUOS 6x2"
		Mode.TRIOS:
			return "TRIOS 4x3"
	return "SOLO 12"

func queue(command: String) -> void:
	if training:
		coach.log_input(command)
	player_buffer = command
	player_buffer_ticks = 8
	if not player.is_empty():
		player.buffer = command
		player.buffer_ticks = 8

func _unhandled_key_input(event: InputEvent) -> void:
	if showcase:
		return
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	if pause.is_open():
		return
	if event.physical_keycode == KEY_ESCAPE:
		if match_over or get_node_or_null("Bench") != null:
			leave_match()
		else:
			pause.open()
		return
	if net_mode == "client":
		var cmd := ""
		match event.physical_keycode:
			KEY_J: cmd = "light"
			KEY_K: cmd = "heavy"
			KEY_I: cmd = "launcher"
			KEY_1: cmd = "special0"
			KEY_2: cmd = "special1"
			KEY_3: cmd = "special2"
			KEY_SHIFT: cmd = "dash"
			KEY_E: cmd = "interact"
			KEY_G: cmd = "throw"
			KEY_P: cmd = "overdrive"
			KEY_T: cmd = "relay"
			KEY_Q:
				_cycle_lock()
			KEY_F:
				_toggle_lock()
			KEY_TAB:
				menu_bar.visible = not menu_bar.visible
			KEY_SPACE, KEY_ENTER:
				cinematic_timer = minf(cinematic_timer, 0.02)
		if cmd != "":
			net_pending_cmds.append(cmd)
		return
	if cinematic_timer > 0.0 and event.physical_keycode in [KEY_SPACE, KEY_ENTER]:
		cinematic_timer = minf(cinematic_timer, 0.02)      # Szene überspringen
		return
	match event.physical_keycode:
		KEY_J: queue("light")
		KEY_K: queue("heavy")
		KEY_I: queue("launcher")
		KEY_1: queue("special0")
		KEY_2: queue("special1")
		KEY_3: queue("special2")
		KEY_SHIFT: queue("dash")
		KEY_E: queue("interact")
		KEY_G: queue("throw")
		KEY_P: queue("overdrive")
		KEY_T: queue("relay")
		KEY_Q: _cycle_lock()
		KEY_F: _toggle_lock()
		KEY_TAB: menu_bar.visible = not menu_bar.visible
		KEY_R:
			if training and coach.free:
				coach.reset_places()
			else:
				start_match()
		KEY_N: coach.skip()
		KEY_H: coach.toggle_tips()
		KEY_F2: coach.toggle_free()
		KEY_B: coach.next_dummy()
		KEY_V: coach.toggle_endless()

# MMO-/Fortnite-Bewegung: W läuft immer von der Kamera weg, S zur Kamera,
# A/D seitlich – relativ zur aktuellen Kamera-Blickrichtung.
func _camera_relative(axes: Vector2) -> Vector3:
	if axes.length() < 0.05:
		return Vector3.ZERO
	var forward := Vector3(-camera_heading.x, 0.0, -camera_heading.z).normalized()
	var right := forward.cross(Vector3.UP).normalized()
	return (forward * (-axes.y) + right * axes.x).normalized()

func _unhandled_input(event: InputEvent) -> void:
	if showcase:
		return
	if event is InputEventMouseMotion:
		var motion: InputEventMouseMotion = event
		if (motion.button_mask & MOUSE_BUTTON_MASK_RIGHT) != 0:
			camera_heading = camera_heading.rotated(Vector3.UP, -motion.relative.x * 0.005).normalized()
			cam_free_timer = 1.6
	elif event is InputEventMouseButton:
		var mb: InputEventMouseButton = event
		if mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_UP:
			cam_distance = clampf(cam_distance - 0.5, 4.6, 11.0)
		elif mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			cam_distance = clampf(cam_distance + 0.5, 4.6, 11.0)

func _physics_process(delta: float) -> void:
	if showcase:
		return
	if net_mode == "client":
		_net_client_frame(delta)
		return
	var axes := Vector2(
		float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A)),
		float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W))
	).normalized()
	var held: bool = not pause.is_open()      # bei offenem Menü steht die eigene Figur
	if not held:
		axes = Vector2.ZERO
	var orbit := float(Input.is_physical_key_pressed(KEY_RIGHT)) - float(Input.is_physical_key_pressed(KEY_LEFT))
	if orbit != 0.0:
		camera_heading = camera_heading.rotated(Vector3.UP, -orbit * delta * 2.4).normalized()
		cam_free_timer = 1.6
	var direction := _camera_relative(axes)
	tick(direction, delta, held and Input.is_physical_key_pressed(KEY_L), held and Input.is_physical_key_pressed(KEY_C))

# ---------------------------------------------------------------- Hero-Spotlight (Hauptmenü)
# Baut nur die Arena + Kamera + Licht. Der Kämpfer wird über
# set_showcase_character() ausgetauscht und in _process im Idle animiert.

func _setup_showcase() -> void:
	Fx.add_environment(self)
	build_arena()
	camera = Camera3D.new()
	camera.name = "ShowcaseCamera"
	add_child(camera)
	camera.fov = 22.5      # enger Ausschnitt, damit Nase und Mund genug Pixel bekommen
	camera.make_current()
	# Leichte Tiefenunschärfe für den Hintergrund (Tempel/Bäume)
	var attrs := CameraAttributesPractical.new()
	attrs.dof_blur_far_enabled = true
	attrs.dof_blur_far_distance = 6.8
	attrs.dof_blur_far_transition = 9.0
	attrs.dof_blur_amount = 0.05
	camera.attributes = attrs
	camera.position = Vector3(1.90, 1.20, 4.25)
	camera.look_at(Vector3(-0.42, 1.10, 0.0), Vector3.UP)
	camera.current = true
	# Neutral-warmes Key-Licht von schräg vorn + farbiges Rim-Light von hinten
	var key := SpotLight3D.new()
	key.name = "SpotKey"
	key.light_color = Color("#f6f0e8")
	key.light_energy = 1.6
	key.spot_range = 9.0
	key.spot_angle = 30.0
	key.spot_attenuation = 0.9
	key.shadow_enabled = true
	add_child(key)
	key.position = Vector3(3.4, 3.4, 4.2)
	key.look_at(SHOWCASE_SPOT + Vector3(0.0, 1.15, 0.0), Vector3.UP)
	showcase_rim = OmniLight3D.new()
	showcase_rim.name = "ShowcaseRim"
	showcase_rim.light_energy = 3.0
	showcase_rim.omni_range = 4.0
	showcase_rim.omni_attenuation = 1.2
	add_child(showcase_rim)
	showcase_rim.position = SHOWCASE_SPOT + Vector3(-0.9, 1.95, -1.35)
	# Dezente warme Bühnen-Bodenlichter
	for i in range(3):
		var acc := OmniLight3D.new()
		acc.light_color = [Color("#ffb46a"), Color("#ff9a5c"), Color("#ffcf8a")][i]
		acc.light_energy = 0.32
		acc.omni_range = 4.2
		add_child(acc)
		acc.position = SHOWCASE_SPOT + [Vector3(-2.4, 0.6, -1.4), Vector3(2.6, 0.5, 1.3), Vector3(0.4, 0.45, 2.4)][i]
	set_showcase_character(player_char if player_char != "" else "Kai")

func set_showcase_character(key: String) -> void:
	if showcase_node != null and is_instance_valid(showcase_node):
		showcase_node.queue_free()
	showcase_node = null
	showcase_key = key
	var tint := Color.WHITE
	if profile != null:
		tint = profile.color(key)
	if VroidChar.has_model(key):
		showcase_node = VroidChar.build(key, tint)
	elif Rigged.model_file(key) != "":
		showcase_node = Rigged.build(key, tint)
	else:
		return
	showcase_node.name = "ShowcaseFighter"
	add_child(showcase_node)
	showcase_node.position = SHOWCASE_SPOT
	showcase_node.rotation.y = SHOWCASE_YAW
	if showcase_rim != null:
		showcase_rim.light_color = tint.lightened(0.2)
	if VroidChar.has_model(key):
		VroidChar.animate(showcase_node, "idle", 0.0, 0)

func _process(delta: float) -> void:
	if not showcase:
		return
	elapsed += delta
	showcase_phase += delta
	# Kämpfer: Idle-Pose + leichtes Auf-/Abschwingen und Drehung zum Betrachter
	if showcase_node != null and is_instance_valid(showcase_node):
		var t := elapsed + 0.6
		if bool(showcase_node.get_meta("vroid", false)):
			VroidChar.animate(showcase_node, "idle", t, int(elapsed * 60.0))
		showcase_node.position = SHOWCASE_SPOT + Vector3(0.0, sin(showcase_phase * 1.1) * 0.012, 0.0)
		showcase_node.rotation.y = SHOWCASE_YAW + sin(showcase_phase * 0.35) * 0.05
	# Laternen flackern
	for light_entry in arena_lights:
		var lnode: OmniLight3D = light_entry.node
		if is_instance_valid(lnode):
			var lf := 0.86 + 0.10 * sin(elapsed * 7.0 + float(light_entry.phase)) + 0.05 * sin(elapsed * 15.0 + float(light_entry.phase) * 1.7)
			lnode.light_energy = float(light_entry.base) * lf

# ---------------------------------------------------------------- Netzwerk (Host / Client / Dedicated)

func _setup_net() -> void:
	net = get_node_or_null("/root/Net")
	if net == null:
		return
	if not net.peer_joined.is_connected(_on_net_peer_joined):
		net.peer_joined.connect(_on_net_peer_joined)
	if not net.peer_left.is_connected(_on_net_peer_left):
		net.peer_left.connect(_on_net_peer_left)
	if not net.input_received.is_connected(_on_net_input):
		net.input_received.connect(_on_net_input)
	if not net.snapshot_received.is_connected(_on_net_snapshot):
		net.snapshot_received.connect(_on_net_snapshot)
	if not net.slot_assigned.is_connected(_on_net_slot_assigned):
		net.slot_assigned.connect(_on_net_slot_assigned)
	if not net.hello_received.is_connected(_on_net_hello):
		net.hello_received.connect(_on_net_hello)
	if not net.server_closed.is_connected(_on_net_server_closed):
		net.server_closed.connect(_on_net_server_closed)
	if not net.connection_failed.is_connected(_on_net_connection_failed):
		net.connection_failed.connect(_on_net_connection_failed)
	var args := OS.get_cmdline_user_args()
	var join_addr := ""
	var port := 7777
	var want_host := false
	var want_dedicated := false
	var mode_arg := ""
	for arg in args:
		if arg == "--dedicated":
			want_dedicated = true
			want_host = true
		elif arg == "--host":
			want_host = true
		elif arg.begins_with("--join="):
			join_addr = arg.substr(7)
		elif arg.begins_with("--port="):
			port = int(arg.substr(7))
		elif arg.begins_with("--mode="):
			mode_arg = arg.substr(7)
	if mode_arg != "":
		var wanted := mode_arg.to_lower()
		if wanted.begins_with("duo"):
			mode = Mode.DUOS
		elif wanted.begins_with("tri"):
			mode = Mode.TRIOS
		else:
			mode = Mode.SOLO
		mode_select.select(int(mode))
	if join_addr != "":
		if net.join_game(join_addr, port):
			net_mode = "client"
		else:
			_notice("VERBINDUNG FEHLGESCHLAGEN")
	elif want_host and not net.is_host:
		if net.host_game(port):
			net_mode = "host"
			net_dedicated = want_dedicated
		else:
			_notice("HOST FEHLGESCHLAGEN — Port %d belegt?" % port)
	elif net.is_host:
		net_mode = "host"
		net_dedicated = want_dedicated
	elif net.is_client:
		net_mode = "client"
	if net_mode == "host":
		net_next_slot = 0 if net_dedicated else 1
		for id in net.peer_ids:
			_assign_net_slot(int(id))
		print("NET: Host auf Port %d (dedicated=%s, Modus=%s)" % [net.port, str(net_dedicated), mode_title()])

func _leave_net() -> void:
	if net != null and net_mode != "":
		net.close()
	net_mode = ""

func _assign_net_slot(peer_id: int) -> void:
	if net_mode != "host" or net_peer_slots.has(peer_id):
		return
	var used: Array = net_peer_slots.values()
	var slot := -1
	for alive_only in [true, false]:      # wer neu dazukommt, soll möglichst noch mitspielen
		for i in range(net_next_slot, 12):
			if slot < 0 and not used.has(i) and (not alive_only or fighters.size() <= i or not bool(fighters[i].eliminated)):
				slot = i
	if slot < 0:
		return
	net_peer_slots[peer_id] = slot
	net_controlled[slot] = peer_id
	if net != null:
		net.receive_slot.rpc_id(peer_id, slot)
	print("NET: Peer %d steuert Slot %d" % [peer_id, slot])

func _on_net_peer_joined(peer_id: int) -> void:
	if net_mode != "host":
		return
	_assign_net_slot(peer_id)
	if net != null:
		_push_snapshot()

func _on_net_peer_left(peer_id: int) -> void:
	var slot: int = int(net_peer_slots.get(peer_id, -1))
	if slot >= 0:
		net_peer_slots.erase(peer_id)
		net_controlled.erase(slot)
		net_heroes.erase(slot)
		remote_inputs.erase(slot)
		print("NET: Peer %d verlassen (Slot %d wird Bot)" % [peer_id, slot])

func _on_net_input(peer_id: int, payload: Dictionary) -> void:
	if net_mode != "host":
		return
	var slot: int = int(net_peer_slots.get(peer_id, -1))
	if slot < 0:
		return
	var dir_arr: Array = payload.get("dir", [0.0, 0.0])
	var dir := Vector3(float(dir_arr[0]), 0.0, float(dir_arr[1]))
	if dir.length() > 1.0:
		dir = dir.normalized()
	remote_inputs[slot] = {"dir": dir, "block": bool(payload.get("block", false)), "charge": bool(payload.get("charge", false))}
	var cmds: Array = payload.get("cmds", [])
	if not cmds.is_empty():
		for f in fighters:
			if int(f.id) == slot and not bool(f.eliminated) and not bool(f.downed):
				f.buffer = String(cmds[cmds.size() - 1])
				f.buffer_ticks = 8
				break

# Zustand gepackt verschicken; verlorene Pakete ersetzt der nächste Stand
func _push_snapshot() -> void:
	var raw := var_to_bytes(_encode_snapshot())
	var packed := raw.compress(FileAccess.COMPRESSION_ZSTD)
	net_bytes += packed.size()
	net.push_snapshot.rpc(packed, raw.size())

func _on_net_snapshot(snapshot: Array) -> void:
	if net_mode == "client":
		net_quiet = 0.0
		net_tries = 0
		if not net_first_snapshot_logged:
			net_first_snapshot_logged = true
			print("NET: Erster Snapshot empfangen (%d Kämpfer, Tick %d)" % [int(snapshot[17].size()) if snapshot.size() > 17 else 0, int(snapshot[0]) if snapshot.size() > 0 else 0])
		_apply_snapshot(snapshot)

func _on_net_slot_assigned(fighter_id: int) -> void:
	if net_mode == "client" and fighter_id >= 0 and fighter_id < fighters.size():
		player = fighters[fighter_id]
		player_char = String(player.char)
		print("NET: Client steuert Slot %d (%s)" % [fighter_id, String(player.label)])
		net.hello.rpc_id(1, {"char": profile.last_char(), "color": profile.color(profile.last_char()).to_rgba32()})
		_notice("ONLINE — DU SPIELST %s AUF PLATZ %d" % [profile.last_char().to_upper(), fighter_id + 1])

# Ein Mitspieler meldet sich mit seiner gewählten Figur
func _on_net_hello(peer_id: int, payload: Dictionary) -> void:
	var slot: int = int(net_peer_slots.get(peer_id, -1))
	var wanted := String(payload.get("char", ""))
	if net_mode != "host" or slot < 0 or not Roster.CHARS.has(wanted):
		return
	net_heroes[slot] = {"char": wanted, "color": Color.hex(int(payload.get("color", 0xffffffff))), "label": "%s · P%d" % [wanted.to_upper(), slot + 1]}
	var f = _fighter_by_id(slot)
	if f is Dictionary and not bool(f.eliminated):
		_swap_body(f, wanted, net_heroes[slot].color)
		f.label = net_heroes[slot].label
		_start_move(f, "")
	_add_feed("%s IST DABEI" % String(net_heroes[slot].label), Color("#49c6d6"))

# Verbindung weg: nicht einfach ins Menü werfen, sondern es noch ein paar Mal versuchen
func _on_net_server_closed() -> void:
	net_retry = minf(net_retry, 1.0)

func _on_net_connection_failed() -> void:
	net_retry = minf(net_retry, 2.0)

func _tick_connection(delta: float) -> void:
	net_quiet += delta
	if net == null or net.is_connected_to_host():
		net_retry = 2.0
		return
	net_retry -= delta
	if net_retry > 0.0:
		return
	net_tries += 1
	net_retry = 4.0
	if net_tries > NET_TRIES:
		leave_match()
	else:
		net.rejoin()

# Text fürs HUD, leer solange alles läuft
func net_warning() -> String:
	if net_mode != "client":
		return ""
	if net != null and net.is_connected_to_host():
		return "VERBINDUNG INSTABIL" if net_quiet > 1.0 and net_first_snapshot_logged else ""
	if net_tries == 0:
		return "VERBINDUNG VERLOREN" if net_first_snapshot_logged else "VERBINDE MIT DEM HOST …"
	return "VERBINDUNG VERLOREN — VERSUCH %d VON %d" % [net_tries, NET_TRIES]

func _net_client_frame(delta: float) -> void:
	var axes := Vector2(
		float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A)),
		float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W))
	).normalized()
	var held: bool = not pause.is_open()      # bei offenem Menü steht die eigene Figur
	if not held:
		axes = Vector2.ZERO
	var orbit := float(Input.is_physical_key_pressed(KEY_RIGHT)) - float(Input.is_physical_key_pressed(KEY_LEFT))
	if orbit != 0.0:
		camera_heading = camera_heading.rotated(Vector3.UP, -orbit * delta * 2.4).normalized()
		cam_free_timer = 1.6
	var direction := _camera_relative(axes)
	if net != null and net.is_connected_to_host():
		var payload := {"dir": [direction.x, direction.z], "block": held and Input.is_physical_key_pressed(KEY_L), "charge": held and Input.is_physical_key_pressed(KEY_C), "cmds": net_pending_cmds}
		net_pending_cmds = []
		net.send_input.rpc_id(1, payload)
	_tick_connection(delta)
	_tick_hurt(delta)
	impact = maxf(0.0, impact - delta * 5.5)
	if cutin_timer > 0.0:
		cutin_timer = maxf(0.0, cutin_timer - delta)
	notice_timer = maxf(0.0, notice_timer - delta)
	if match_over:
		win_time += delta
	_tick_online_scenes(delta)
	_update_visuals(delta)
	hud.queue_redraw()

func _encode_snapshot() -> Array:
	var fdata: Array = []
	for f in fighters:
		fdata.append([
			int(f.id), int(f.team), String(f.char), String(f.label),
			float(f.pos.x), float(f.pos.z), float(f.facing.x), float(f.facing.z),
			float(f.hp), float(f.flow), bool(f.alive), bool(f.downed), bool(f.eliminated),
			float(f.bleed), float(f.revive_meter), float(f.invuln),
			String(f.move), int(f.frame), String(f.weapon), int(f.weapon_uses),
			int(f.kills), int(f.bloodrush), bool(f.bounty), int(f.damage_dealt),
			float(f.buffs.adrenalin), float(f.buffs.ghost), float(f.buffs.iron), float(f.buffs.magnet),
			float(f.cds[0]), float(f.cds[1]), float(f.cds[2]),
			int(f.od_charge), float(f.od_ticks),
			bool(f.blocking), float(f.guard_meter), float(f.stagger), float(f.freeze),
			bool(f.parry_ready), float(f.relay_window), int(f.relay_open_by), bool(f.relay_used),
			float(f.counter_stance), float(f.mark), String(f.bleed_cause),
			int(f.combo_hits), float(f.combo_timer), int(f.combo_team),
			String(f.spec_name), float(f.dash_dir.x), float(f.dash_dir.z), bool(f.blocked),
			float(f.height), bool(f.flung), float(f.floor_time), bool(f.charging), float(f.chase_time), int(f.chase_id),
			float(f.scene_time), String(f.scene_phase), int(f.scene_foe), int(f.scene_damage),
			Color(f.color).to_rgba32(), int(f.place), int(f.note_id), String(f.note) if int(f.note_id) > 0 else "", int(f.run), float(f.run_time),
			int(f.parries), int(f.best_run), float(f.out_time),
		])
	var wdata: Array = []
	for key in Roster.WEAPON_ORDER:
		var entry: Dictionary = weapons[key]
		wdata.append([bool(entry.available), float(entry.node.position.x), float(entry.node.position.z)])
	var pdata: Array = []
	for key in pods.keys():
		var pod: Dictionary = pods[key]
		pdata.append([bool(pod.available), float(pod.node.position.x), float(pod.node.position.z)])
	var feed_data: Array = []
	for entry in feed:
		var tint: Color = entry[2]
		feed_data.append([String(entry[0]), float(entry[1]), tint.to_html(true)])
	return [
		sim_tick, elapsed, int(mode), storm_phase, storm_clock, storm_radius,
		match_over, winner_team, player_place, notice, notice_timer,
		player_combo, player_combo_timer, impact, float(flash_at.x), float(flash_at.y), float(flash_at.z),
		fdata, wdata, pdata, feed_data, last_rewards.duplicate(),
	]

func _apply_snapshot(snap: Array) -> void:
	if snap.size() < 22:
		return
	if net_mode == "client" and int(snap[0]) < sim_tick - 30:      # der Host hat neu gestartet
		start_match()
	var was_over := match_over
	var fresh_scenes: Array = []
	sim_tick = int(snap[0])
	elapsed = float(snap[1])
	mode = int(snap[2]) as Mode
	storm_phase = int(snap[3])
	storm_clock = float(snap[4])
	storm_radius = float(snap[5])
	match_over = bool(snap[6])
	winner_team = int(snap[7])
	if net_mode != "client":      # Meldungen, Kombo und Wucht gelten nur für den Spieler am Host
		player_place = int(snap[8])
		notice = String(snap[9])
		notice_timer = float(snap[10])
		player_combo = int(snap[11])
		player_combo_timer = float(snap[12])
		impact = float(snap[13])
		flash_at = Vector3(float(snap[14]), float(snap[15]), float(snap[16]))
		last_rewards = snap[21].duplicate() if snap[21] is Dictionary else {}
	var fdata: Array = snap[17]
	for i in range(mini(fdata.size(), fighters.size())):
		var d: Array = fdata[i]
		if d.size() < 51:
			continue
		var f: Dictionary = fighters[i]
		var old_hp := float(f.hp)
		var was_out := bool(f.eliminated)
		var before := [f.move, f.guard_meter, f.counter_stance, f.od_ticks, f.charging, f.flung]
		f.id = int(d[0])
		f.team = int(d[1])
		f.char = String(d[2])
		f.label = String(d[3])
		f.pos = Vector3(float(d[4]), 0.0, float(d[5]))
		var face := Vector3(float(d[6]), 0.0, float(d[7]))
		if face.length() > 0.01:
			f.facing = face.normalized()
		f.hp = float(d[8])
		f.flow = float(d[9])
		f.alive = bool(d[10])
		f.downed = bool(d[11])
		f.eliminated = bool(d[12])
		f.bleed = float(d[13])
		f.revive_meter = float(d[14])
		f.invuln = float(d[15])
		f.move = String(d[16])
		f.frame = int(d[17])
		f.weapon = String(d[18])
		f.weapon_uses = int(d[19])
		f.kills = int(d[20])
		f.bloodrush = int(d[21])
		f.bounty = bool(d[22])
		f.damage_dealt = int(d[23])
		f.buffs.adrenalin = float(d[24])
		f.buffs.ghost = float(d[25])
		f.buffs.iron = float(d[26])
		f.buffs.magnet = float(d[27])
		f.cds[0] = float(d[28])
		f.cds[1] = float(d[29])
		f.cds[2] = float(d[30])
		f.od_charge = int(d[31])
		f.od_ticks = float(d[32])
		f.blocking = bool(d[33])
		f.guard_meter = float(d[34])
		f.stagger = float(d[35])
		f.freeze = float(d[36])
		f.parry_ready = bool(d[37])
		f.relay_window = float(d[38])
		f.relay_open_by = int(d[39])
		f.relay_used = bool(d[40])
		f.counter_stance = float(d[41])
		f.mark = float(d[42])
		f.bleed_cause = String(d[43])
		f.combo_hits = int(d[44])
		f.combo_timer = float(d[45])
		f.combo_team = int(d[46])
		f.spec_name = String(d[47])
		f.dash_dir = Vector3(float(d[48]), 0.0, float(d[49]))
		f.blocked = bool(d[50])
		if d.size() >= 57:
			f.height = float(d[51])
			f.flung = bool(d[52])
			f.floor_time = float(d[53])
			f.charging = bool(d[54])
			f.chase_time = float(d[55])
			f.chase_id = int(d[56])
		if d.size() >= 67:
			var left := float(d[57])
			if left > float(f.scene_time) + 0.25:
				fresh_scenes.append(f)
				f.scene_last = float(Signature.scene_for(String(f.char), String(d[58])).len) - left
			f.scene_time = left
			f.scene_phase = String(d[58])
			f.scene_foe = int(d[59])
			f.scene_damage = int(d[60])
			if net_mode == "client":
				_swap_body(f, String(f.char), Color.hex(int(d[61])))
			f.place = int(d[62])
			if int(d[63]) != int(f.note_id):
				f.note_id = int(d[63])
				f.note = String(d[64])
				if net_mode == "client" and net != null and int(f.id) == int(net.my_slot):
					_notice(String(f.note))
			f.run = int(d[65])
			f.run_time = float(d[66])
		if d.size() >= 70:
			f.parries = int(d[67])
			f.best_run = int(d[68])
			f.out_time = float(d[69])
		_client_feedback(f, old_hp, was_out, before)
		f.hit_ids = {}
		f.wish = Vector3.ZERO
	var wdata: Array = snap[18]
	for i in range(mini(wdata.size(), Roster.WEAPON_ORDER.size())):
		var key: String = Roster.WEAPON_ORDER[i]
		var entry2: Dictionary = weapons[key]
		var wd: Array = wdata[i]
		entry2.available = bool(wd[0])
		entry2.node.visible = bool(wd[0])
		entry2.node.position = Vector3(float(wd[1]), 0.1, float(wd[2]))
	var pdata: Array = snap[19]
	var pod_keys: Array = pods.keys()
	for i in range(mini(pdata.size(), pod_keys.size())):
		var key2: String = pod_keys[i]
		var pod2: Dictionary = pods[key2]
		var pd: Array = pdata[i]
		pod2.available = bool(pd[0])
		pod2.node.visible = bool(pd[0])
		pod2.node.position = Vector3(float(pd[1]), float(pod2.node.position.y), float(pd[2]))
	var feed_data: Array = snap[20]
	var rebuilt: Array = []
	for item in feed_data:
		rebuilt.append([String(item[0]), float(item[1]), Color(String(item[2]))])
	feed = rebuilt
	if net_mode == "client":
		var my_slot: int = int(net.my_slot) if net != null else -1
		for f2 in fighters:
			f2.is_player = int(f2.id) == my_slot
		if my_slot >= 0 and my_slot < fighters.size():
			player = fighters[my_slot]
		else:
			player = fighters[0]
		player_char = String(player.char)
		var od_now := float(player.od_ticks)
		if od_now > 0.0 and last_od_ticks <= 0.0:
			_show_cutin(String(Roster.CHARACTERS[String(player.char)].overdrive.name), Color(Roster.CHARACTERS[String(player.char)].color))
		last_od_ticks = od_now
		player_combo = int(player.run)
		player_combo_timer = float(player.run_time)
		player_place = int(player.place)
		for f3 in fresh_scenes:
			_watch_scene(f3)
		if match_over and not was_over:
			win_time = 0.0
			_record_profile(player_place if player_place > 0 else 1)
		# Client zeigt nur den vom Host bestätigten Zustand, ohne eigene Simulation.
		# Treffer-Feedback-Blitz läuft lokal über impact/flash_at aus dem Snapshot.

# ---------------------------------------------------------------- Aufbau

func box(parent: Node3D, at: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	var shape := BoxMesh.new()
	shape.size = size
	part.mesh = shape
	part.material_override = Fx.toon_material(color)
	parent.add_child(part)
	part.position = at
	return part

func solid(parent: Node3D, shape: PrimitiveMesh, at: Vector3, color: Color) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = shape
	part.material_override = Fx.toon_material(color)
	parent.add_child(part)
	part.position = at
	return part

func capsule(parent: Node3D, at: Vector3, radius: float, height: float, color: Color) -> MeshInstance3D:
	var shape := CapsuleMesh.new()
	shape.radius = radius
	shape.height = height
	shape.radial_segments = 8
	shape.rings = 4
	return solid(parent, shape, at, color)

func make_rig(color: Color) -> Node3D:
	var model := Node3D.new()
	var cloth := Color("#223049")
	var skin := Color("#d49c79")
	var torso := capsule(model, Vector3(0, 1.18, 0), 0.34, 0.77, cloth)
	torso.scale.z = 0.7
	box(model, Vector3(0, 1.19, 0.19), Vector3(0.55, 0.20, 0.16), color)
	capsule(model, Vector3(0, 1.78, 0.03), 0.20, 0.51, skin)
	capsule(model, Vector3(0, 1.95, -0.045), 0.21, 0.42, cloth).rotation.z = -0.27
	box(model, Vector3(0, 1.83, 0.204), Vector3(0.32, 0.07, 0.05), color)
	for side in [-1, 1]:
		var leg := capsule(model, Vector3(side * 0.18, 0.56, 0), 0.13, 0.8, cloth)
		leg.rotation.z = side * 0.1
		leg.name = "LeftLeg" if side < 0 else "RightLeg"
		box(model, Vector3(side * 0.22, 0.14, 0.09), Vector3(0.25, 0.24, 0.43), color.darkened(0.38))
		var arm := capsule(model, Vector3(side * 0.36, 1.23, 0.1), 0.12, 0.53, skin)
		arm.rotation.x = -0.4
		var fist := capsule(model, Vector3(side * 0.36, 1.24, 0.31), 0.145, 0.32, color)
		fist.name = "LeftGlove" if side < 0 else "RightGlove"
	var visor := box(model, Vector3(0, 1.79, 0.218), Vector3(0.24, 0.05, 0.04), color.lightened(0.45))
	visor.material_override = Fx.toon_material(color.lightened(0.55), 1.5, 0.0, color)
	var foot := TorusMesh.new()
	foot.inner_radius = 0.5
	foot.outer_radius = 0.6
	foot.rings = 20
	foot.ring_segments = 6
	var foot_ring := solid(model, foot, Vector3(0, 0.045, 0), color.lightened(0.15))
	foot_ring.material_override = Fx.toon_material(color, 0.85, 0.15, color.lightened(0.3))
	return model

func label3d(parent: Node3D, at: Vector3, text: String, color: Color, size := 26) -> Label3D:
	var tag := Label3D.new()
	tag.text = text
	tag.font_size = size
	tag.pixel_size = 0.007
	tag.modulate = color
	tag.outline_size = 8
	tag.outline_modulate = Color("#0b1020")
	tag.position = at
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	parent.add_child(tag)
	return tag

func buff_color(key: String) -> Color:
	match key:
		"adrenalin":
			return Color("#62e2b9")
		"ghost":
			return Color("#8ef0ff")
		"iron":
			return Color("#c9d4e6")
		"magnet":
			return Color("#ff9ad5")
	return Color("#62e2b9")

func weapon_scale(key: String) -> Vector3:
	match key:
		"knuckles":
			return Vector3(1.7, 0.34, 1.6)
		"pipe":
			return Vector3(0.85, 0.95, 0.85)
		"sign":
			return Vector3(1.25, 0.85, 2.4)
		"lamp":
			return Vector3(1.1, 1.55, 1.1)
	return Vector3.ONE

func glow_sprite(at: Vector3, color: Color, size: float) -> MeshInstance3D:
	var quad := QuadMesh.new()
	quad.size = Vector2(size, size)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.albedo_texture = load("res://art/arena/glow.png")
	mat.albedo_color = color
	mat.disable_receive_shadows = true
	var sprite := MeshInstance3D.new()
	sprite.mesh = quad
	sprite.material_override = mat
	sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sprite)
	sprite.position = at
	return sprite

# Gelände, Wald, Tempel und Wetter liegen in arena_map.gd
func build_arena() -> void:
	arena = ArenaMap.new()
	add_child(arena)
	arena.build()
	arena_lights = arena.lights
	if audio != null and not showcase:
		audio.place_loop(arena, "amb_pond", arena.POND, 24.0, 4.0)
		audio.place_loop(arena, "amb_falls", arena.FALLS, 70.0, 12.0)
	if showcase:
		arena.env.ambient_light_energy = 0.7      # Porträtlicht statt Kampflicht

# Nach einem Wechsel der Grafikstufe (Menü)
func rebuild_arena(level: int) -> void:
	ArenaMap.detail = level
	arena.queue_free()
	build_arena()

func _crystal_material(tint: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = tint.darkened(0.45)
	mat.roughness = 0.12
	mat.metallic_specular = 0.8
	mat.emission_enabled = true
	mat.emission = tint.darkened(0.25)
	mat.emission_energy_multiplier = 0.55
	mat.rim_enabled = true
	mat.rim = 0.7
	return mat

func build_loot() -> void:
	weapons = {}
	for spot in LOOT_SPOTS:
		var key: String = spot[0]
		var pos := Vector3(float(spot[1]), 0.1, float(spot[2]))
		var data: Dictionary = Roster.WEAPONS[key]
		var tint := Color(data.color)
		var node := Node3D.new()
		add_child(node)
		node.position = pos
		var length := 0.9 if key != "lamp" else 1.6
		box(node, Vector3.ZERO, Vector3(length, 0.09, 0.12), tint)
		box(node, Vector3.DOWN * 0.055, Vector3(1.2, 0.08, 0.6), Color("#427078"))
		label3d(node, Vector3.UP * 0.55, String(data.short).to_upper(), tint, 24)
		weapons[key] = {"node": node, "home": pos, "available": true}
	pods = {}
	for spot in POD_SPOTS:
		var key: String = spot[0]
		var pos := Vector3(float(spot[1]), 0.1, float(spot[2]))
		var tint := buff_color(key)
		var node := Node3D.new()
		add_child(node)
		node.position = pos
		# Steinsockel mit leuchtendem Ring
		var plinth := CylinderMesh.new()
		plinth.top_radius = 0.62
		plinth.bottom_radius = 0.74
		plinth.height = 0.16
		plinth.radial_segments = 10
		solid(node, plinth, Vector3(0, 0.08, 0), Color("#4c4658")).material_override = arena._mat("stone_dark")
		var ring_mesh := TorusMesh.new()
		ring_mesh.inner_radius = 0.5
		ring_mesh.outer_radius = 0.56
		ring_mesh.rings = 20
		ring_mesh.ring_segments = 5
		var ring := solid(node, ring_mesh, Vector3(0, 0.2, 0), tint)
		ring.material_override = Fx.toon_material(tint, 1.05, 0.2, tint, false)
		# Schwebender Kristall (Doppelpyramide + Kern + Splitter)
		var visual := Node3D.new()
		visual.name = "PodVisual"
		node.add_child(visual)
		visual.position = Vector3(0, 0.98, 0)
		var up := CylinderMesh.new()
		up.top_radius = 0.0
		up.bottom_radius = 0.27
		up.height = 0.72
		up.radial_segments = 6
		up.rings = 1
		var top_part := solid(visual, up, Vector3(0, 0.36, 0), tint)
		top_part.material_override = _crystal_material(tint)
		var down := CylinderMesh.new()
		down.top_radius = 0.27
		down.bottom_radius = 0.0
		down.height = 0.48
		down.radial_segments = 6
		down.rings = 1
		var bot_part := solid(visual, down, Vector3(0, -0.24, 0), tint)
		bot_part.material_override = _crystal_material(tint)
		var core := SphereMesh.new()
		core.radius = 0.13
		core.height = 0.26
		core.radial_segments = 8
		core.rings = 4
		var core_part := solid(visual, core, Vector3.ZERO, tint.lightened(0.5))
		core_part.material_override = Fx.toon_material(tint.lightened(0.55), 1.6, 0.0, tint, false)
		for k in range(3):
			var sp := CylinderMesh.new()
			sp.top_radius = 0.0
			sp.bottom_radius = 0.085
			sp.height = 0.3
			sp.radial_segments = 5
			sp.rings = 1
			var ang := TAU * float(k) / 3.0
			var shard := solid(visual, sp, Vector3(cos(ang) * 0.44, 0.08 + 0.12 * float(k), sin(ang) * 0.44), tint.lightened(0.2))
			shard.rotation = Vector3(0.4, ang, 0.5 + float(k) * 0.3)
			shard.material_override = _crystal_material(tint)
		glow_sprite(pos + Vector3(0, 1.0, 0), Color(tint.r, tint.g, tint.b, 0.32), 1.9)
		label3d(node, Vector3(0, 1.95, 0), String(Roster.BUFFS[key].name).to_upper(), tint, 22)
		pods[key] = {"node": node, "home": pos, "available": true, "visual": visual}

func start_match() -> void:
	for f in fighters:
		if is_instance_valid(f.node):
			f.node.get_parent().remove_child(f.node)
			f.node.queue_free()
	fighters = []
	rng.seed = 1337
	match_over = false
	winner_team = -1
	player_place = 0
	announced = {}
	player_in_storm = false
	notice = ""
	notice_timer = 0.0
	feed = []
	elapsed = 0.0
	storm_phase = 0
	storm_clock = 0.0
	storm_radius = START_RADIUS
	arena.reset()
	storm_tick = 0.0
	player_buffer = ""
	player_buffer_ticks = 0
	player_combo = 0
	player_combo_timer = 0.0
	impact = 0.0
	sim_tick = 0
	camera_heading = Vector3(0, 0, 1)
	cam_distance = 6.6
	cam_look = Vector3(0, 1.15, 0)
	profile_recorded = false
	last_rewards = {}
	cutin_timer = 0.0
	last_od_ticks = 0.0
	slowmo_timer = 0.0
	slow_accum = 0.0
	punch = 0.0
	impact_frame = 0.0
	cinematic_timer = 0.0
	_close_stage()
	cine = {}
	glitch_level = 0.0
	win_time = 0.0
	lock_id = -1
	hurt_marks = []
	cam_free_timer = 0.0
	for entry in popups:
		if is_instance_valid(entry.node):
			entry.node.queue_free()
	popups = []
	for key in weapons.keys():
		weapons[key].available = true
		weapons[key].node.position = weapons[key].home
		weapons[key].node.visible = true
	for key in pods.keys():
		pods[key].available = true
		pods[key].node.position = pods[key].home
		pods[key].node.visible = true
	var size_per_team := int(TEAM_SIZE[mode])
	var bot_names: Array = CALLSIGNS.duplicate()
	for slot in range(2 if training else 12):
		var team := slot if training else slot / size_per_team
		var angle := -PI / 2.0 + TAU * float(slot) / 12.0
		var pos := Vector3(cos(angle) * 14.0, 0.0, sin(angle) * 14.0)
		var is_player := slot == 0
		var char_key := player_char
		var label := player_char.to_upper()
		if not is_player:
			char_key = Roster.CHARS[rng.randi() % Roster.CHARS.size()]
			label = bot_names.pop_front()
		var hero: Dictionary = net_heroes.get(slot, {}) if net_controlled.has(slot) else {}
		if not hero.is_empty():
			char_key = String(hero.char)
			label = String(hero.label)
		var f := make_fighter(slot, team, char_key, label, pos, is_player)
		if is_player:
			player = f
		if not hero.is_empty():
			_swap_body(f, char_key, hero.color)
	if net_mode == "client" and net != null and int(net.my_slot) >= 0 and int(net.my_slot) < fighters.size():
		for f in fighters:
			f.is_player = int(f.id) == int(net.my_slot)
		player = fighters[int(net.my_slot)]
	_update_bounty()
	if coach != null:
		coach.begin()
	_update_visuals(0.0)
	hud.queue_redraw()
	if not showcase:
		if audio != null:
			audio.start_music("battle")
		_announce("ready", "say_ready")

# Ansager und Jingles, je Match einmal
func _announce(id: String, sound: String) -> void:
	if announced.has(id) or training:
		return
	announced[id] = true
	_sfx(sound)

func make_fighter(id: int, team: int, char_key: String, label: String, pos: Vector3, is_player: bool) -> Dictionary:
	var color := Color(Roster.CHARACTERS[char_key].color)
	if profile != null:
		color = profile.color(char_key) if is_player else profile.palette_color(char_key, rng.randi() % 3)
	var body := _make_body(char_key, color)
	var rig: Node3D = body[0]
	var wnode: Node3D = body[1]
	rig.position = pos
	var forward := -pos
	forward.y = 0.0
	forward = forward.normalized() if forward.length() > 0.01 else Vector3(0, 0, 1)
	var f := {
		"id": id, "team": team, "char": char_key, "label": label, "is_player": is_player,
		"node": rig, "color": color, "weapon_node": wnode,
		"pos": pos, "facing": forward, "wish": Vector3.ZERO, "blocked": false,
		"hp": 1000, "flow": 100.0, "alive": true, "downed": false, "eliminated": false,
		"bleed": 0.0, "revive_meter": 0.0, "invuln": 0.0,
		"move": "", "frame": 0, "hit_ids": {}, "hits_done": 0, "last_hit_frame": 0,
		"spec_name": "", "spec": {}, "stagger": 0.0, "freeze": 0.0,
		"cds": [0.0, 0.0, 0.0], "dash_time": 0.0, "dash_dir": forward,
		"weapon": "", "weapon_uses": 0, "kills": 0, "bloodrush": 0, "bounty": false, "damage_dealt": 0,
		"buffs": {"adrenalin": 0.0, "ghost": 0.0, "iron": 0.0, "magnet": 0.0},
		"combo_hits": 0, "combo_timer": 0.0, "combo_team": -1, "last_attacker_id": -1, "last_hit_by": -1,
		"counter_stance": 0.0, "attack_count": 0, "od_charge": 0, "od_ticks": 0.0,
		"ghost_cd": 0.0, "mark": 0.0, "bleed_cause": "Bleedout", "ai": {"timer": 0.0, "block_timer": 0.0},
		"walk": 0.0, "parry_ready": false, "rescue_bonus": 0.0, "rescue_damage": 0.0,
		"blocking": false, "guard_meter": 100.0, "guard_age": 0.0, "guard_rest": 0.0, "parry_cd": 0.0,
		"relay_window": 0.0, "relay_open_by": -1, "relay_used": false, "grab_bonus": 0,
		"buffer": "", "buffer_ticks": 0,
		# Flugphysik & Verfolgung: pos bleibt die Bodenposition, height ist die Flughöhe
		"height": 0.0, "vy": 0.0, "hover": 0.0, "kb": Vector3.ZERO, "flung": false, "slammed": false, "floor_time": 0.0,
		"chase_id": -1, "chase_time": 0.0, "chases": 0, "homing_id": -1, "homing_cmd": "", "homing_cd": 0.0, "dodge_cd": 0.0,
		"charging": false, "od_acc": 0.0, "ko_time": 0.0, "flash": 0.0, "trail": 0.0, "look": Vector4.ZERO, "aura": BattleFx.add_aura(rig, color),
		# Online: laufende Ultimate-Szene, Platzierung und Meldungen je Kämpfer
		"scene_time": 0.0, "scene_phase": "", "scene_foe": -1, "scene_damage": 0, "scene_last": 0.0,
		"place": 0, "note": "", "note_id": 0, "run": 0, "run_time": 0.0, "body": char_key,
		"parries": 0, "best_run": 0, "out_time": -1.0,      # für die Auswertung am Ende
	}
	fighters.append(f)
	return f

func _make_body(char_key: String, color: Color) -> Array:
	var rig: Node3D
	if VroidChar.has_model(char_key) and not char_key == "":
		rig = VroidChar.build(char_key, color)
	else:
		rig = Rigged.build(char_key, color)
	add_child(rig)
	var glove: Node3D = Rigged.find_weapon_anchor(rig, true)
	if glove == null:
		glove = rig.find_child("RightGlove", true, false)
	var wnode := box(glove, Vector3(0, 0.27, 0.06), Vector3(0.10, 0.78, 0.10), Color("#e8cb68"))
	wnode.rotation.x = 0.58
	wnode.visible = false
	return [rig, wnode]

# Figur eines Kämpfers austauschen (Mitspieler bringen ihre eigene mit)
func _swap_body(f: Dictionary, char_key: String, color: Color) -> void:
	if String(f.body) == char_key and Color(f.color).to_rgba32() == color.to_rgba32():
		return
	var old: Node3D = f.node
	var body := _make_body(char_key, color)
	body[0].transform = old.transform
	f.node = body[0]
	f.weapon_node = body[1]
	f.char = char_key
	f.body = char_key
	f.color = color
	f.look = Vector4.ZERO
	f.aura = BattleFx.add_aura(f.node, color)
	remove_child(old)
	old.queue_free()

# ---------------------------------------------------------------- Simulation

func tick(direction: Vector3, delta: float, block := false, charge := false) -> void:
	# Nahaufnahme: Match steht still, nur der Auslöser bewegt sich
	if cinematic_timer > 0.0 and net_mode == "":
		cinematic_timer = maxf(0.0, cinematic_timer - delta)
		cutin_timer = maxf(0.0, cutin_timer - delta)
		_tick_scene(delta)
		_update_visuals(delta)
		hud.queue_redraw()
		return
	var visual_delta := delta
	if slowmo_timer > 0.0:
		slowmo_timer = maxf(0.0, slowmo_timer - delta)
		if _local_presentation():
			# Echte Zeitlupe: nur jeder dritte Tick wird simuliert, Bilder laufen weiter
			visual_delta = delta * 0.35
			slow_accum += 0.35
			if slow_accum < 1.0:
				_update_visuals(visual_delta)
				hud.queue_redraw()
				return
			slow_accum -= 1.0
	if net_mode != "":
		_tick_online_scenes(delta)
	if match_over:
		impact = maxf(0.0, impact - delta * 5.5)
		win_time += delta
		if net_mode == "host" and net != null and not net_peer_slots.is_empty():
			if Engine.get_physics_frames() % 6 == 0:      # auch das Ergebnis muss ankommen
				_push_snapshot()
			if win_time > NET_RESTART:
				start_match()
				return
		_update_visuals(delta)
		hud.queue_redraw()
		return
	sim_tick += 1
	elapsed += delta
	_tick_hurt(delta)
	impact = maxf(0.0, impact - delta * 5.5)
	if cutin_timer > 0.0:
		cutin_timer = maxf(0.0, cutin_timer - delta)
	if notice_timer > 0.0:
		notice_timer -= delta
	for entry in feed:
		entry[1] = float(entry[1]) - delta
	while feed.size() > 0 and float(feed[feed.size() - 1][1]) <= 0.0:
		feed.pop_back()
	if player_combo_timer > 0.0:
		player_combo_timer -= delta
		if player_combo_timer <= 0.0:
			player_combo = 0
	if training:
		coach.hold(delta)
	else:
		_update_storm(delta)
	if storm_phase >= STORM_PHASES.size() - 2 and not training:
		if audio != null:
			audio.start_music("finale")
		_announce("final", "say_final")
	if elapsed > 1.0:
		_announce("fight", "say_fight")
	for f in fighters:
		f.wish = Vector3.ZERO
		if f.eliminated or f.downed:
			_tick_downed(f, delta)
			continue
		_tick_fighter_timers(f, delta)
	if not player.eliminated and not player.downed and not net_dedicated and not net_controlled.has(int(player.id)):
		player.wish = direction
		_tick_player_input(player, delta, block, charge)
	for f in fighters:
		if f.eliminated or f.downed:
			continue
		if net_controlled.has(int(f.id)):
			var inp: Dictionary = remote_inputs.get(int(f.id), {})
			f.wish = inp.get("dir", Vector3.ZERO)
			_tick_player_input(f, delta, bool(inp.get("block", false)), bool(inp.get("charge", false)))
			continue
		if f.is_player:
			if net_dedicated:
				_tick_bot(f, delta)
			continue
		if training:
			coach.drive_dummy(f, delta)
			continue
		_tick_bot(f, delta)
	for f in fighters:
		if f.eliminated or f.downed:
			continue
		_resolve_movement(f, delta)
		_tick_flight(f, delta)
	_separate_fighters()
	for f in fighters:
		if f.eliminated or f.downed:
			continue
		_resolve_attack(f, delta)
	_check_team_wipes()
	_check_match_end()
	if net_mode == "host" and net != null and not net_peer_slots.is_empty() and sim_tick % 3 == 0:
		_push_snapshot()
	coach.observe(delta)
	_update_visuals(visual_delta)
	hud.queue_redraw()

func _tick_fighter_timers(f: Dictionary, delta: float) -> void:
	f.blocked = false
	if float(f.freeze) > 0.0:
		f.freeze = maxf(0.0, float(f.freeze) - delta)
		f.blocked = true
		return
	if float(f.stagger) > 0.0:
		f.stagger = maxf(0.0, float(f.stagger) - delta)
		if float(f.stagger) > 0.0:
			f.blocked = true
			f.blocking = false
			f.charging = false
	for timer in ["chase_time", "homing_cd", "dodge_cd", "floor_time"]:
		if float(f[timer]) > 0.0:
			f[timer] = maxf(0.0, float(f[timer]) - delta)
	if float(f.parry_cd) > 0.0:
		f.parry_cd = maxf(0.0, float(f.parry_cd) - delta)
	if float(f.mark) > 0.0:
		f.mark = maxf(0.0, float(f.mark) - delta)
	if float(f.relay_window) > 0.0:
		f.relay_window = maxf(0.0, float(f.relay_window) - delta)
	if bool(f.blocking) and f.move == "":
		f.guard_age = float(f.guard_age) + delta
		f.guard_rest = 0.0
	else:
		f.guard_age = 0.0
		f.guard_rest = float(f.guard_rest) + delta
		if float(f.guard_rest) >= 1.5 and float(f.guard_meter) < 100.0:
			f.guard_meter = minf(100.0, float(f.guard_meter) + 25.0 * delta)
	for i in range(3):
		f.cds[i] = maxf(0.0, float(f.cds[i]) - delta)
	f.invuln = maxf(0.0, float(f.invuln) - delta)
	f.counter_stance = maxf(0.0, float(f.counter_stance) - delta)
	if float(f.od_ticks) > 0.0:
		f.od_ticks = maxf(0.0, float(f.od_ticks) - delta)
	for buff_key in f.buffs.keys():
		if float(f.buffs[buff_key]) > 0.0:
			f.buffs[buff_key] = maxf(0.0, float(f.buffs[buff_key]) - delta)
	if float(f.combo_timer) > 0.0:
		f.combo_timer = maxf(0.0, float(f.combo_timer) - delta)
		if float(f.combo_timer) <= 0.0:
			f.combo_hits = 0
			f.combo_team = -1
			f.last_attacker_id = -1
			f.relay_used = false
			f.relay_open_by = -1
			f.chases = 0
	if float(f.dash_time) > 0.0:
		f.dash_time = maxf(0.0, float(f.dash_time) - delta)
	if float(f.ghost_cd) > 0.0:
		f.ghost_cd = maxf(0.0, float(f.ghost_cd) - delta)
	if f.move == "" and float(f.flow) < 100.0:
		f.flow = minf(100.0, float(f.flow) + 4.0 * delta)

func _tick_downed(f: Dictionary, delta: float) -> void:
	if f.eliminated:
		return
	if float(f.bleed) > 0.0:
		f.bleed = float(f.bleed) - delta
	var reviving := false
	for other in fighters:
		if other.team == f.team and other.id != f.id and other.alive and not other.downed and not other.eliminated:
			if Vector2(float(other.pos.x) - float(f.pos.x), float(other.pos.z) - float(f.pos.z)).length() < 2.5:
				reviving = true
				break
	var revive_seconds: float = maxf(1.0, 5.0 - float(f.rescue_bonus))
	if reviving:
		f.revive_meter = minf(100.0, float(f.revive_meter) + (100.0 / revive_seconds) * delta)
	else:
		f.revive_meter = maxf(0.0, float(f.revive_meter) - 12.5 * delta)
	if float(f.revive_meter) >= 100.0:
		_revive_fighter(f)
		return
	if float(f.bleed) <= 0.0:
		_eliminate(f, _fighter_by_id(int(f.last_hit_by)), String(f.bleed_cause))

func _revive_fighter(f: Dictionary) -> void:
	f.downed = false
	f.hp = 300.0
	f.flow = maxf(float(f.flow), 40.0)
	f.revive_meter = 0.0
	f.bleed = 0.0
	f.invuln = 1.0
	f.move = ""
	f.stagger = 0.0
	f.freeze = 0.0
	f.rescue_bonus = 0.0
	f.rescue_damage = 0.0
	_add_feed("%s WIEDERBELEBT" % String(f.label), Color("#62e2b9"))
	_notice_for(f, "WIEDERBELEBT — 300 HP")

func _down_fighter(victim: Dictionary, attacker, cause: String) -> void:
	if victim.eliminated or victim.downed:
		return
	var standing_ally := false
	for other in fighters:
		if other.team == victim.team and other.id != victim.id and other.alive and not other.downed and not other.eliminated:
			standing_ally = true
			break
	if int(TEAM_SIZE[mode]) <= 1 or not standing_ally:
		for other in fighters:
			if other.team == victim.team and other.downed and not other.eliminated:
				_eliminate(other, attacker, cause)
		_eliminate(victim, attacker, cause)
		return
	victim.downed = true
	_reset_flight(victim)
	victim.hp = 0.0
	victim.bleed = 25.0
	victim.revive_meter = 0.0
	victim.rescue_bonus = 0.0
	victim.rescue_damage = 0.0
	victim.move = ""
	victim.freeze = 0.0
	victim.stagger = 0.0
	victim.blocking = false
	victim.relay_window = 0.0
	victim.relay_open_by = -1
	victim.bleed_cause = cause
	if attacker is Dictionary:
		victim.last_hit_by = attacker.id
	_add_feed("%s  DOWN" % String(victim.label), Color("#ffb35c"))
	_notice_for(victim, "AM BODEN — VERBÜNDETER MUSS WIEDERBELEBEN!")

func _eliminate(f: Dictionary, attacker, cause: String) -> void:
	if f.eliminated:
		return
	var had_bounty: bool = bool(f.bounty)
	_spawn_popup(f.pos, "K.O.!", Color("#ff668a"))
	f.ko_time = 1.5      # Körper fliegt sichtbar weiter, bevor er sich auflöst
	f.charging = false
	if _flat_dist(f.pos, player.pos) < 16.0:
		BattleFx.hit(self, f.pos + Vector3.UP * (1.1 + float(f.height)), Color("#ff668a"), Vector3.UP, 1.5)
	f.eliminated = true
	f.out_time = elapsed
	f.alive = false
	f.downed = false
	f.hp = 0.0
	f.move = ""
	f.bleed = 0.0
	f.revive_meter = 0.0
	f.blocking = false
	f.relay_window = 0.0
	f.relay_open_by = -1
	f.relay_used = false
	f.weapon = ""
	if attacker is Dictionary and int(attacker.id) != int(f.id) and not bool(attacker.eliminated):
		attacker.kills = int(attacker.kills) + 1
		attacker.bloodrush = mini(5, int(attacker.bloodrush) + 1)
		attacker.hp = minf(1000.0, float(attacker.hp) + 120.0)
		attacker.flow = minf(100.0, float(attacker.flow) + 20.0)
		attacker.od_charge = mini(100, int(attacker.od_charge) + 20)
		if had_bounty:
			attacker.hp = minf(1000.0, float(attacker.hp) + 100.0)
			attacker.bloodrush = mini(5, int(attacker.bloodrush) + 1)
			_drop_buff_at(Vector3(float(f.pos.x), 0.0, float(f.pos.z)))
		for ally in fighters:
			if ally.team == attacker.team and ally.id != attacker.id and ally.alive and not ally.eliminated and not ally.downed:
				if _flat_dist(ally.pos, attacker.pos) < 6.0:
					ally.hp = minf(1000.0, float(ally.hp) + 60.0)
		_add_feed("%s  K.O.  %s" % [String(attacker.label), String(f.label)], Color("#ff6b8e"))
		if attacker.is_player or bool(f.is_player) or _flat_dist(f.pos, player.pos) < 10.0:
			_sfx("ko", f.pos)
		_update_bounty()
		if _is_human(attacker):
			var text := "K.O. — BLUTRAUSCH x%d  +120 HP" % int(attacker.bloodrush)
			if had_bounty:
				text = "BOUNTY-JACKPOT!  +100 HP, +1 Stapel, Buff-Drop"
			_notice_for(attacker, text)
	else:
		_add_feed("%s  (%s)" % [String(f.label), cause], Color("#9fb3d1"))
		_update_bounty()
	if int(f.place) == 0:
		f.place = _alive_team_count() + 1
	if f.is_player and player_place == 0:
		player_place = int(f.place)
	_notice_for(f, "AUSGESCHIEDEN — Platz %d" % int(f.place))

func _fighter_by_id(id: int) -> Variant:
	for f in fighters:
		if int(f.id) == id:
			return f
	return null

func _alive_team_count() -> int:
	var teams: Array = []
	for f in fighters:
		if not f.eliminated and not teams.has(f.team):
			teams.append(f.team)
	return teams.size()

func _update_bounty() -> void:
	var best = null
	for f in fighters:
		if f.eliminated or int(f.kills) < 3:
			continue
		if best == null or int(f.kills) > int(best.kills):
			best = f
	for f in fighters:
		f.bounty = best != null and int(f.id) == int(best.id)

func _drop_buff_at(pos: Vector3) -> void:
	var keys: Array = pods.keys()
	if keys.is_empty():
		return
	var key: String = keys[rng.randi() % keys.size()]
	var pod: Dictionary = pods[key]
	pod.available = true
	pod.node.position = pos + Vector3(0.0, 0.1, 0.0)
	pod.node.visible = true

func _check_team_wipes() -> void:
	pass

func _check_match_end() -> void:
	if match_over or training:
		return
	var teams: Array = []
	for f in fighters:
		if not f.eliminated and not teams.has(f.team):
			teams.append(f.team)
	if teams.size() <= 1:
		match_over = true
		winner_team = int(teams[0]) if teams.size() == 1 else -1
		_record_profile(player_place if player_place > 0 else (1 if winner_team == player.team else teams.size() + 1))
		return
	var player_team_alive := false
	for f in fighters:
		if f.team == player.team and not f.eliminated:
			player_team_alive = true
			break
		if net_mode == "host" and not f.eliminated and (_is_human(f) or net_dedicated):
			player_team_alive = true      # online läuft es weiter, solange noch jemand mitspielt
			break
	if not player_team_alive:
		match_over = true
		winner_team = -1
		if player_place == 0:
			player_place = teams.size() + 1
		_record_profile(player_place)

func _record_profile(place: int) -> void:
	if profile_recorded or profile == null or player.is_empty():
		return
	profile_recorded = true
	if net_dedicated:
		return
	var won: bool = int(winner_team) == int(player.team) and int(player_place) in [0, 1]
	last_rewards = profile.record_match(won, place, int(player.kills), int(player.damage_dealt), player_char, mode_title())
	_announce("end", "win" if won else "say_lose")
	if won:
		_announce("end2", "say_win")

# ---------------------------------------------------------------- Spieler & Aktionen

func _tick_player_input(f: Dictionary, delta: float, block := false, charge := false) -> void:
	# Im Hitstop und mitten im Angriffs-String verfällt die gepufferte Eingabe nicht
	var chaining: bool = String(f.move) != "" and String(f.buffer) != "dash" and (LIGHT_CHAIN.has(String(f.move)) or String(f.move) in ["Weapon Light", "Homing"])
	if int(f.buffer_ticks) > 0 and float(f.freeze) <= 0.0 and not chaining:
		f.buffer_ticks = int(f.buffer_ticks) - 1
		if int(f.buffer_ticks) <= 0:
			f.buffer = ""
	if bool(f.blocked):
		f.blocking = false
		f.charging = false
		return
	if f.move != "":
		f.blocking = false
	elif block:
		if not bool(f.blocking):
			f.guard_age = 0.0
		f.blocking = true
		f.charging = false
		f.guard_rest = 0.0
		var guard_foe = _aim_target(f, 8.0)
		if guard_foe != null:
			var guard_to: Vector3 = guard_foe.pos - f.pos
			guard_to.y = 0.0
			if guard_to.length() > 0.05:
				f.facing = guard_to.normalized()
		elif f.wish.length() > 0.05:
			f.facing = f.wish.normalized()
		return
	else:
		f.blocking = false
	if f.move == "":
		if String(f.buffer) != "":
			if (String(f.buffer) == "dash" and _try_chase(f)) or _try_action(f, String(f.buffer), f.wish):
				f.buffer = ""
				f.buffer_ticks = 0
				return
		if charge and float(f.height) <= 0.0:
			_tick_charge(f, delta)
			return
		f.charging = false
		if f.wish.length() > 0.05:
			f.facing = f.wish.normalized()
		else:
			var foe = _aim_target(f, 8.0)
			if foe != null:
				var toward: Vector3 = foe.pos - f.pos
				toward.y = 0.0
				if toward.length() > 0.05:
					f.facing = toward.normalized()
	elif String(f.buffer) != "" and _try_cancel(f, String(f.buffer)):
		f.buffer = ""
		f.buffer_ticks = 0

# Abbrechen eines laufenden Angriffs: String fortsetzen, in Heavy/Launcher/Special
# übergehen oder nach einem Treffer wegdashen bzw. hinterher teleportieren.
func _try_cancel(f: Dictionary, cmd: String) -> bool:
	var move := String(f.move)
	var data := _move_data(f, move)
	var connected: bool = int(f.hits_done) > 0
	var swung: bool = int(f.frame) >= int(data[0]) + int(data[1])
	if cmd == "dash":
		return _try_chase(f) or (connected and _try_action(f, "dash", f.wish))
	if not (LIGHT_CHAIN.has(move) or move == "Weapon Light") or not (connected or swung):
		return false
	match cmd:
		"light":
			if not LIGHT_CHAIN.has(move):
				return false
			_start_attack(f, String(LIGHT_CHAIN[move]))
			return true
		"heavy":
			_start_attack(f, "Weapon Heavy" if f.weapon != "" and int(f.weapon_uses) > 0 else "Heavy")
			return true
		"launcher":
			_start_attack(f, "Launcher")
			return true
	if cmd.begins_with("special") and connected:
		return _try_special(f, int(cmd.substr(7)))
	return false

# Startet einen Nahkampf-Angriff und richtet ihn auf das Ziel aus. Ist das Ziel
# in der Luft, springt der Angreifer mit hoch (Luftkombo).
func _start_attack(f: Dictionary, move_name: String) -> void:
	f.invuln = 0.0
	var foe = _aim_target(f, 4.0)
	if foe != null:
		var dir := _flat_dir(f.pos, foe.pos)
		if f.wish.length() < 0.05 or dir.dot(f.wish) > -0.2:
			f.facing = dir
		if float(foe.height) > 0.6:
			f.height = maxf(float(f.height), float(foe.height) - 0.15)
			f.vy = 0.0
			f.hover = 0.38
	_start_move(f, move_name)

# Energie-Sprint: leichter/schwerer Angriff auf Distanz rast auf das Ziel zu.
func _try_homing(f: Dictionary, cmd: String, direction: Vector3) -> bool:
	if not (bool(f.is_player) or net_controlled.has(int(f.id))) or float(f.homing_cd) > 0.0:
		return false
	var foe = _aim_target(f, HOMING_RANGE)
	if foe == null:
		return false
	var armed: bool = String(f.weapon) != "" and int(f.weapon_uses) > 0
	if _flat_dist(f.pos, foe.pos) < maxf(2.3, _reach_for(f, "Weapon Light") if armed else 0.0):
		return false
	var dir := _flat_dir(f.pos, foe.pos)
	if direction.length() > 0.05 and dir.dot(direction.normalized()) < 0.35:
		return false
	f.homing_id = int(foe.id)
	f.homing_cmd = cmd
	f.homing_cd = 0.9
	f.facing = dir
	_start_move(f, "Homing")
	if _near_player(f.pos, 16.0):
		_sfx("dash", f.pos)
		BattleFx.dust(self, f.pos, 7, 0.8, 3.5, 0.5)
		arena.leaf_burst(f.pos, 0.6)
	return true

# Vanish: direkt nach dem Wegschleudern hinter dem fliegenden Gegner auftauchen.
func _try_chase(f: Dictionary) -> bool:
	if float(f.chase_time) <= 0.0 or float(f.flow) < CHASE_COST:
		return false
	var foe = _fighter_by_id(int(f.chase_id))
	if not (foe is Dictionary) or bool(foe.eliminated) or bool(foe.downed) or not bool(foe.flung) or int(foe.chases) >= CHASE_LIMIT:
		return false
	f.flow = float(f.flow) - CHASE_COST
	f.chase_time = 0.0
	foe.chases = int(foe.chases) + 1
	var dir: Vector3 = foe.kb.normalized() if foe.kb.length() > 1.0 else _flat_dir(f.pos, foe.pos)
	var near := _near_player(foe.pos, 18.0)
	if near:
		BattleFx.afterimage(self, f.node, Color(f.color), 0.3)
		BattleFx.vanish(self, f.pos + Vector3.UP * float(f.height), Color(f.color))
	f.pos = _clamp_to_arena(foe.pos + dir * 1.35)
	f.height = maxf(float(foe.height), 0.0)
	f.vy = 0.0
	f.hover = 0.35
	f.facing = -dir
	f.freeze = 0.0
	f.node.position = Vector3(float(f.pos.x), float(f.height), float(f.pos.z))
	foe.kb = Vector3.ZERO
	foe.vy = maxf(float(foe.vy), 3.2)
	foe.stagger = maxf(float(foe.stagger), 0.5)
	foe.invuln = 0.0
	_start_move(f, "Vanish Strike")
	if near:
		BattleFx.vanish(self, f.pos + Vector3.UP * float(f.height), Color(f.color))
		_sfx("vanish", f.pos)
	return true

# Energie sammeln (C halten): schneller Flow- und Overdrive-Aufbau, aber schutzlos.
func _tick_charge(f: Dictionary, delta: float) -> void:
	if not bool(f.charging) and _near_player(f.pos, 14.0):
		BattleFx.dust(self, f.pos, 8, 1.0, 3.4, 0.7)
		if f.is_player:
			_sfx("charge")
	f.charging = true
	f.wish = Vector3.ZERO
	f.flow = minf(100.0, float(f.flow) + CHARGE_FLOW * delta)
	if float(f.od_ticks) <= 0.0:
		f.od_acc = float(f.od_acc) + CHARGE_OVERDRIVE * delta
		while float(f.od_acc) >= 1.0:
			f.od_acc = float(f.od_acc) - 1.0
			f.od_charge = mini(100, int(f.od_charge) + 1)
	var foe = _aim_target(f, LOCK_RANGE)
	if foe != null:
		f.facing = _flat_dir(f.pos, foe.pos)

func _try_action(f: Dictionary, cmd: String, direction: Vector3) -> bool:
	match cmd:
		"light":
			if not _try_homing(f, cmd, direction):
				_start_attack(f, "Weapon Light" if f.weapon != "" and int(f.weapon_uses) > 0 else "Jab")
			return true
		"heavy":
			if not _try_homing(f, cmd, direction):
				_start_attack(f, "Weapon Heavy" if f.weapon != "" and int(f.weapon_uses) > 0 else "Heavy")
			return true
		"launcher":
			_start_attack(f, "Launcher")
			return true
		"dash":
			var cost := 20
			if float(f.buffs.ghost) > 0.0 and float(f.ghost_cd) <= 0.0:
				cost -= 10
				f.ghost_cd = 5.0
			if float(f.flow) < float(cost):
				return false
			f.flow = float(f.flow) - float(cost)
			f.dash_dir = direction.normalized() if direction.length() > 0.05 else f.facing
			if f.is_player:
				_sfx("dash")
			if _near_player(f.pos, 16.0):
				BattleFx.dust(self, f.pos, 6, 0.7, 2.8, 0.45)
				arena.leaf_burst(f.pos, 0.35)
			_start_move(f, "Dash")
			return true
		"throw":
			if String(f.weapon) == "sign" and int(f.weapon_uses) > 0:
				f.invuln = 0.0
				_start_move(f, "Sign Throw")
				return true
			return false
		"interact":
			return _try_pickup(f)
		"overdrive":
			return _try_overdrive(f)
		"relay":
			return _try_relay(f)
	if cmd.begins_with("special"):
		return _try_special(f, int(cmd.substr(7)))
	return false

func _try_special(f: Dictionary, index: int) -> bool:
	var specs: Array = Roster.CHARACTERS[f.char].specials
	if index < 0 or index >= specs.size():
		return false
	if float(f.cds[index]) > 0.0:
		return false
	var spec: Dictionary = specs[index]
	if float(f.flow) < float(spec.cost):
		return false
	f.flow = float(f.flow) - float(spec.cost)
	f.cds[index] = float(spec.cooldown)
	f.invuln = 0.0
	var kind: String = spec.get("kind", "")
	if kind == "stance":
		f.counter_stance = float(spec.get("stance", 20)) / 60.0
	elif kind in ["slip_strike", "high_evade"]:
		f.invuln = maxf(float(f.invuln), float(spec.get("invuln", 0)) / 60.0)
	elif kind == "guard_step":
		f.flow = minf(100.0, float(f.flow) + 12.0)
	_start_move(f, String(spec.name), spec)
	return true

func _try_relay(f: Dictionary) -> bool:
	if String(f.move) != "" or bool(f.blocked) or bool(f.blocking) or bool(f.downed) or bool(f.eliminated):
		return false
	var victims: Array = []
	for victim in fighters:
		if victim.team == f.team or victim.eliminated or bool(victim.relay_used):
			continue
		if float(victim.relay_window) <= 0.0:
			continue
		var opener = _fighter_by_id(int(victim.relay_open_by))
		if not (opener is Dictionary) or int(opener.team) != int(f.team) or int(opener.id) == int(f.id):
			continue
		if _flat_dist(f.pos, victim.pos) > 3.2:
			continue
		victims.append(victim)
	if victims.is_empty():
		return false
	if float(f.flow) < 20.0:
		_notice_for(f, "RELAY BRAUCHT 20 FLOW")
		return false
	var target: Dictionary = victims[0]
	f.flow = float(f.flow) - 20.0
	f.grab_bonus = 0
	target.relay_used = true
	target.relay_window = 0.0
	f.facing = _flat_dir(f.pos, target.pos)
	f.invuln = 0.0
	f.stagger = 0.0
	_start_move(f, "Relay Strike")
	_add_feed("%s  RELAY  →  %s" % [String(f.label), String(target.label)], Color("#ffca65"))
	_notice_for(f, "RELAY STRIKE — KOMBO ÜBERNOMMEN")
	return true

func _try_overdrive(f: Dictionary) -> bool:
	var od: Dictionary = Roster.CHARACTERS[f.char].overdrive
	if float(f.od_ticks) > 0.0:
		if String(od.finisher) == "Silent Frame" and not bool(f.parry_ready):
			_notice_for(f, "SILENT FRAME — erst Treffer im Zeitfenster")
			return true
		f.od_ticks = 0.0
		f.parry_ready = false
		f.invuln = 0.0
		if f.is_player:
			_show_cutin(String(od.finisher), Color(Roster.CHARACTERS[String(f.char)].color))
			_sfx("overdrive")
			_start_cinematic(0.5)
		_start_move(f, String(od.finisher), od)
		return true
	if int(f.od_charge) >= 100:
		f.od_charge = 0
		f.od_ticks = float(od.ticks) / 60.0
		f.parry_ready = String(od.finisher) == "Silent Frame"
		if _near_player(f.pos, 18.0):
			BattleFx.crater(self, f.pos, Color(f.color), 4.4, 16)
		_push_back_around(f)
		if f.is_player:
			_show_cutin(String(od.name), Color(Roster.CHARACTERS[String(f.char)].color))
			_sfx("overdrive")
		_open_scene(f, "awaken")
		return true
	return false

func _start_move(f: Dictionary, move_name: String, spec: Dictionary = {}) -> void:
	f.move = move_name
	f.blocking = false
	f.charging = false
	f.frame = 0
	f.hit_ids = {}
	f.hits_done = 0
	f.last_hit_frame = 0
	f.spec_name = move_name
	f.spec = spec

func _move_data(f: Dictionary, move_name: String) -> Array:
	if move_name == "Weapon Light":
		return Roster.WEAPONS[String(f.weapon) if f.weapon != "" else "bat"].light
	if move_name == "Weapon Heavy":
		return Roster.WEAPONS[String(f.weapon) if f.weapon != "" else "bat"].heavy
	if move_name == "Weapon Break":
		return Roster.WEAPONS[String(f.weapon) if f.weapon != "" else "bat"].finisher
	if MOVES.has(move_name):
		return MOVES[move_name]
	if FINISHERS.has(move_name):
		return FINISHERS[move_name]
	return [10, 3, 18, 50, 2]

func _reach_for(f: Dictionary, attack: String) -> float:
	var spec: Dictionary = {}
	if String(f.spec_name) == attack and not f.spec.is_empty():
		spec = f.spec
	else:
		for entry in Roster.CHARACTERS[f.char].specials:
			if String(entry.name) == attack:
				spec = entry
				break
		if spec.is_empty() and String(Roster.CHARACTERS[f.char].overdrive.finisher) == attack:
			spec = Roster.CHARACTERS[f.char].overdrive
	if not spec.is_empty():
		var kind: String = spec.get("kind", "")
		if kind in ["stance", "feint", "guard_step"]:
			return 0.0
		var reach := float(spec.get("reach", 0.0))
		if kind == "grab" and int(f.grab_bonus) > 0:
			reach += 0.5
		if reach > 0.0:
			return reach
		match kind:
			"multi":
				return 2.3
			"slip_strike", "high_evade", "roll_kick":
				return 2.1
			"finisher":
				return 2.6
			_:
				return 2.1
	if attack in ["Weapon Break", "Weapon Light", "Weapon Heavy"]:
		var key := String(f.weapon) if f.weapon != "" else "bat"
		return float(Roster.WEAPONS[key].reach)
	if attack == "Sign Throw":
		return 8.0
	return 2.0

func _flat_dist(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()

func _flat_dir(from: Vector3, to: Vector3) -> Vector3:
	var d := Vector3(to.x - from.x, 0.0, to.z - from.z)
	if d.length() < 0.001:
		return Vector3(0, 0, 1)
	return d.normalized()

func _nearest_enemy(f: Dictionary, max_dist: float) -> Variant:
	var best = null
	var best_d := max_dist
	for other in fighters:
		if other.team == f.team or other.eliminated or other.downed:
			continue
		var d: float = _flat_dist(f.pos, other.pos)
		if d < best_d:
			best_d = d
			best = other
	return best

# ---------------------------------------------------------------- Loot & Buffs

func _try_pickup(f: Dictionary) -> bool:
	if String(f.weapon) == "":
		for key in Roster.WEAPON_ORDER:
			var entry: Dictionary = weapons[key]
			if not bool(entry.available):
				continue
			if _flat_dist(f.pos, entry.node.position) < 1.5:
				_collect_weapon(f, key)
				if f.is_player:
					_sfx("pickup")
					_burst(f.pos + Vector3.UP * 0.9, Color(Roster.WEAPONS[key].color), 12, 4.5, 0.4)
				return true
	for key in pods.keys():
		var pod: Dictionary = pods[key]
		if bool(pod.available) and _flat_dist(f.pos, pod.node.position) < 1.5:
			_activate_buff(f, key)
			if f.is_player:
				_sfx("pickup")
				_burst(f.pos + Vector3.UP * 0.9, buff_color(key), 12, 4.5, 0.4)
			return true
	return false

# Was direkt mit E aufgehoben werden kann: [Ort, Name] oder leer
func near_item(f: Dictionary) -> Array:
	var best: Array = []
	var near := 1.5
	if String(f.weapon) == "":
		for key in Roster.WEAPON_ORDER:
			var gap := _flat_dist(f.pos, weapons[key].node.position)
			if bool(weapons[key].available) and gap < near:
				near = gap
				best = [weapons[key].node.position, String(Roster.WEAPONS[key].short) + " aufheben"]
	if best.is_empty():
		for key in pods:
			if bool(pods[key].available) and _flat_dist(f.pos, pods[key].node.position) < near:
				best = [pods[key].node.position, String(Roster.BUFFS[key].name) + " nehmen"]
	return best

func _collect_weapon(f: Dictionary, key: String) -> void:
	var entry: Dictionary = weapons[key]
	entry.available = false
	entry.node.visible = false
	f.weapon = key
	f.weapon_uses = int(Roster.WEAPONS[key].durability)
	f.weapon_node.visible = true
	f.weapon_node.material_override.set_shader_parameter("ink", Color(Roster.WEAPONS[key].color))
	f.weapon_node.scale = weapon_scale(key)
	_notice_for(f, String(Roster.WEAPONS[key].short).to_upper() + " AUFGEHOBEN")

func _activate_buff(f: Dictionary, key: String) -> void:
	pods[key].available = false
	pods[key].node.visible = false
	for other_key in f.buffs.keys():
		if other_key != key:
			f.buffs[other_key] = 0.0
	f.buffs[key] = float(Roster.BUFFS[key].duration)
	if key == "ghost":
		f.ghost_cd = 0.0
	_notice_for(f, String(Roster.BUFFS[key].name).to_upper() + " AKTIV")

func _update_magnet(f: Dictionary, delta: float) -> void:
	if float(f.buffs.magnet) <= 0.0:
		return
	var chest: Vector3 = f.pos + Vector3.UP * 0.9
	for key in Roster.WEAPON_ORDER:
		var entry: Dictionary = weapons[key]
		if not bool(entry.available):
			continue
		var node: Node3D = entry.node
		if _flat_dist(f.pos, node.position) < 6.0:
			node.position = node.position.move_toward(chest, delta * 4.5)
			if node.position.distance_to(chest) < 0.6 and String(f.weapon) == "":
				_collect_weapon(f, key)
	for key in pods.keys():
		var pod: Dictionary = pods[key]
		if not bool(pod.available):
			continue
		var pnode: Node3D = pod.node
		if _flat_dist(f.pos, pnode.position) < 6.0:
			pnode.position = pnode.position.move_toward(chest, delta * 4.5)
			if pnode.position.distance_to(chest) < 0.6:
				_activate_buff(f, key)

# ---------------------------------------------------------------- Bewegung & Kampf

func _resolve_movement(f: Dictionary, delta: float) -> void:
	if bool(f.blocked):
		return
	var pos: Vector3 = f.pos
	if f.move == "":
		var wish: Vector3 = f.wish
		if wish.length() > 0.05:
			var speed := 5.5
			if String(f.weapon) == "lamp" and int(f.weapon_uses) > 0:
				speed *= 0.88
			if bool(f.blocking):
				speed = 2.0
			pos += wish.normalized() * speed * delta
	elif f.move == "Dash":
		if int(f.frame) < 12:
			pos += f.dash_dir * 20.0 * delta
	elif f.move == "Homing":
		var prey = _fighter_by_id(int(f.homing_id))
		if not (prey is Dictionary) or bool(prey.eliminated) or bool(prey.downed):
			_start_move(f, "")
		else:
			f.facing = _flat_dir(pos, prey.pos)
			var gap := _flat_dist(pos, prey.pos) - 1.3
			pos += f.facing * clampf(gap, 0.0, HOMING_SPEED * delta)
			if float(prey.height) > 0.6:
				f.height = lerpf(float(f.height), float(prey.height), 0.3)
				f.vy = 0.0
				f.hover = 0.2
			if gap <= HOMING_SPEED * delta:
				f.pos = pos
				var armed: bool = String(f.weapon) != "" and int(f.weapon_uses) > 0
				if String(f.homing_cmd) == "heavy":
					_start_attack(f, "Weapon Heavy" if armed else "Smash")
				else:
					_start_attack(f, "Weapon Light" if armed else "Cross")
	else:
		var spec: Dictionary = f.spec
		var kind: String = String(spec.get("kind", ""))
		var data: Array = _move_data(f, String(f.move))
		var step_end := int(data[0]) + int(data[1])
		if kind == "feint" and int(f.frame) < 8:
			var side: Vector3 = f.facing.cross(Vector3.UP)
			pos += side * (1.4 / 8.0)
		elif kind in ["slip_strike", "roll_kick", "high_evade"] and int(f.frame) < step_end:
			pos += f.facing * (float(spec.get("lunge", 2.0)) / float(maxi(step_end, 1)))
		elif kind == "rush" and int(f.frame) < step_end:
			pos += f.facing * (0.6 / float(maxi(step_end, 1)))
		if String(f.move) in MAGNET_MOVES and int(f.frame) <= int(data[0]):
			var near_foe = _aim_target(f, 3.6)
			if near_foe != null:
				var gap2 := _flat_dist(pos, near_foe.pos) - 1.25
				var pull := _flat_dir(pos, near_foe.pos)
				if gap2 > 0.0 and pull.dot(f.facing) > 0.3:
					pos += pull * minf(gap2, 9.0 * delta)
				# Luftkombo: dem hochgeschleuderten Gegner nach oben folgen
				if float(near_foe.height) > 0.4 and bool(near_foe.flung):
					f.height = lerpf(float(f.height), maxf(float(near_foe.height) - 0.15, 0.0), 0.35)
					f.vy = 0.0
					f.hover = 0.3
	pos.x = clampf(pos.x, -ARENA_LIMIT, ARENA_LIMIT)
	pos.z = clampf(pos.z, -ARENA_LIMIT, ARENA_LIMIT)
	f.pos = pos
	if float(f.buffs.magnet) > 0.0:
		_update_magnet(f, delta)

# ---- Flugphysik: Wegschleudern, Luftkombo, Wandeinschlag, Aufschlag

func _clamp_to_arena(at: Vector3) -> Vector3:
	return Vector3(clampf(at.x, -ARENA_LIMIT, ARENA_LIMIT), 0.0, clampf(at.z, -ARENA_LIMIT, ARENA_LIMIT))

func _reset_flight(f: Dictionary) -> void:
	f.height = 0.0
	f.vy = 0.0
	f.hover = 0.0
	f.kb = Vector3.ZERO
	f.flung = false
	f.slammed = false
	f.floor_time = 0.0

func _tick_flight(f: Dictionary, delta: float) -> void:
	if float(f.freeze) > 0.0:
		return
	var kb: Vector3 = f.kb
	if kb.length() > 0.3:
		var before := Vector2(float(f.pos.x), float(f.pos.z)).length()
		var next: Vector3 = f.pos + kb * delta
		var after := Vector2(next.x, next.z).length()
		if after > ARENA_LIMIT and after > before:
			# Kreisrunde Arenagrenze (Grenzsteine)
			var edge := maxf(before, ARENA_LIMIT)
			next = Vector3(next.x, 0.0, next.z) * (edge / after)
			if bool(f.flung) and kb.length() > 7.0:
				_wall_splat(f, kb)
				kb = Vector3.ZERO
		f.pos = _clamp_to_arena(next)
		f.kb = kb * exp(-delta * (1.5 if float(f.height) > 0.0 else 5.5))
	else:
		f.kb = Vector3.ZERO
	if float(f.hover) > 0.0:
		f.hover = float(f.hover) - delta
	elif float(f.height) > 0.0 or float(f.vy) > 0.0:
		f.vy = float(f.vy) - GRAVITY * delta
		f.height = float(f.height) + float(f.vy) * delta
		if bool(f.flung):
			f.stagger = maxf(float(f.stagger), 0.1)
		if float(f.height) <= 0.0:
			_land(f)

func _land(f: Dictionary) -> void:
	var hard := bool(f.slammed)
	f.height = 0.0
	f.vy = 0.0
	if not bool(f.flung):
		return
	f.flung = false
	f.slammed = false
	f.kb = f.kb * 0.45
	# Kurz liegen bleiben, beim Aufstehen geschützt (kein Endlos-Loop am Boden)
	f.floor_time = 0.5
	f.stagger = maxf(float(f.stagger), 0.62)
	f.invuln = maxf(float(f.invuln), 0.85)
	if _near_player(f.pos, 16.0):
		if hard:
			BattleFx.crater(self, f.pos, Color(f.color), 3.4, 14)
			arena.leaf_burst(f.pos, 1.0)
			_impact(f.pos, 0.9, bool(f.is_player))
			_sfx("crash", f.pos)
		else:
			BattleFx.dust(self, f.pos, 8, 0.9, 2.6, 0.7)

func _wall_splat(f: Dictionary, kb: Vector3) -> void:
	var extra: int = mini(int(f.hp) - 1, 30)      # Wandschaden allein besiegt niemanden
	if extra > 0:
		f.hp = int(f.hp) - extra
	f.stagger = maxf(float(f.stagger), 0.8)
	f.vy = 3.0
	var thrower = _fighter_by_id(int(f.last_attacker_id))
	if thrower is Dictionary:
		thrower.damage_dealt = int(thrower.damage_dealt) + maxi(extra, 0)
		if not bool(f.relay_used) and float(f.relay_window) <= 0.0:
			f.relay_window = 1.1
			f.relay_open_by = thrower.id
	if _near_player(f.pos, 20.0):
		BattleFx.hit(self, f.pos + Vector3.UP * (1.0 + float(f.height)), Color("#ffd9a0"), -kb.normalized(), 1.3)
		BattleFx.crater(self, f.pos, Color("#ffb060"), 3.0, 16)
		arena.leaf_burst(f.pos, 1.0)
		_spawn_popup(f.pos, "WALL SPLAT!", Color("#ffb35c"))
		_sfx("crash", f.pos)
	_impact(f.pos, 1.0, bool(f.is_player) or (thrower is Dictionary and bool(thrower.is_player)))

# Overdrive-Aktivierung stößt nahe Gegner weg
func _push_back_around(f: Dictionary) -> void:
	for other in fighters:
		if other.team == f.team or other.eliminated or other.downed or float(other.invuln) > 0.0:
			continue
		if _flat_dist(f.pos, other.pos) < 3.2:
			other.kb = _flat_dir(f.pos, other.pos) * 11.0
			other.stagger = maxf(float(other.stagger), 0.45)
			other.move = ""
			other.blocking = false

# Treffer-Reaktion: wie weit und wohin das Ziel fliegt.
func _apply_reaction(attacker: Dictionary, target: Dictionary, heavy: bool, kind: String, is_finisher: bool) -> void:
	var move := String(attacker.move)
	var dir := _flat_dir(attacker.pos, target.pos)
	if _flat_dist(attacker.pos, target.pos) < 0.2:
		dir = attacker.facing
	var airborne: bool = float(target.height) > 0.25
	var push := 0.0
	var lift := 0.0
	var fling := true
	var last_hit: bool = int(attacker.hits_done) >= int(attacker.spec.get("hits", 1))
	if kind == "chain_pull":
		return
	elif kind in ["rush", "multi"] and not last_hit:
		push = 1.0
		lift = 2.5 if airborne else 0.0
		fling = airborne
		target.stagger = maxf(float(target.stagger), 0.2)
	elif is_finisher:
		push = 25.0
		lift = 6.5
	elif move == "Launcher" or bool(attacker.spec.get("launcher", false)):
		push = 1.6
		lift = 11.0
	elif kind == "grab":
		push = 6.0
		lift = 7.5
		target.slammed = true
	elif kind == "aoe":
		push = 13.0
		lift = 6.0
	elif move == "Smash" and airborne:
		push = 5.0
		lift = -22.0      # nach unten schmettern
		target.slammed = true
	elif move == "Weapon Heavy" and String(attacker.weapon) == "bat":
		push = 25.0
		lift = 5.5
	elif heavy or move in ["Smash", "Vanish Strike", "Weapon Heavy"]:
		push = 18.0
		lift = 4.6
	else:
		push = 2.4
		lift = 4.4 if airborne else 0.0
		fling = airborne
	target.kb = dir * push
	target.hover = 0.0
	if lift != 0.0:
		target.vy = lift
		target.height = maxf(float(target.height), 0.02)
	if fling:
		target.flung = true
		target.facing = -dir
		target.stagger = maxf(float(target.stagger), 0.5)
		if push > 10.0 or lift > 9.0:
			attacker.chase_id = int(target.id)
			attacker.chase_time = 0.85

func _separate_fighters() -> void:
	for i in range(fighters.size()):
		var a: Dictionary = fighters[i]
		if a.eliminated or a.downed:
			continue
		for j in range(i + 1, fighters.size()):
			var b: Dictionary = fighters[j]
			if b.eliminated or b.downed:
				continue
			var dx: float = float(b.pos.x) - float(a.pos.x)
			var dz: float = float(b.pos.z) - float(a.pos.z)
			var d2: float = dx * dx + dz * dz
			if d2 >= 0.72 * 0.72 or absf(float(a.height) - float(b.height)) > 1.2:
				continue
			var d: float = sqrt(d2)
			var nx := 1.0 if d < 0.001 else dx / d
			var nz := 0.0 if d < 0.001 else dz / d
			var push: float = (0.72 - d) * 0.5
			a.pos = Vector3(clampf(float(a.pos.x) - nx * push, -ARENA_LIMIT, ARENA_LIMIT), 0.0, clampf(float(a.pos.z) - nz * push, -ARENA_LIMIT, ARENA_LIMIT))
			b.pos = Vector3(clampf(float(b.pos.x) + nx * push, -ARENA_LIMIT, ARENA_LIMIT), 0.0, clampf(float(b.pos.z) + nz * push, -ARENA_LIMIT, ARENA_LIMIT))

func _resolve_attack(f: Dictionary, delta: float) -> void:
	if String(f.move) == "" or bool(f.blocked):
		return
	var data: Array = _move_data(f, String(f.move))
	var spec: Dictionary = f.spec
	var kind: String = String(spec.get("kind", ""))
	f.frame = int(f.frame) + 1
	var frame: int = int(f.frame)
	var startup: int = int(data[0])
	var active_end: int = startup + int(data[1])
	if f.move == "Weapon Break" and frame == startup + 1:
		f.weapon_uses = 0
		_impact(f.pos + f.facing * 1.2, 1.0, bool(f.is_player))
	if kind == "crossup" and frame == startup + 1:
		var prey = _nearest_enemy(f, 4.5)
		if prey != null:
			var px: float = float(prey.pos.x) - float(prey.facing.x) * 1.25
			var pz: float = float(prey.pos.z) - float(prey.facing.z) * 1.25
			f.pos = Vector3(clampf(px, -ARENA_LIMIT, ARENA_LIMIT), 0.0, clampf(pz, -ARENA_LIMIT, ARENA_LIMIT))
			f.facing = prey.facing      # steht hinter dem Ziel und blickt auf dessen Rücken
			_impact(prey.pos, 0.6, bool(f.is_player) or bool(prey.is_player))
	if f.move == "Sign Throw" and frame == startup + 1:
		f.weapon_uses = 0
		f.weapon = ""
		f.weapon_node.visible = false
		_impact(f.pos + f.facing * 1.4, 0.5, bool(f.is_player))
	var active: bool = frame > startup and frame <= active_end
	var multi: bool = kind == "rush" or (kind == "multi" and int(spec.get("hits", 1)) > 1)
	var can_hit: bool = active and int(data[3]) > 0
	if can_hit and multi:
		can_hit = int(f.hits_done) < int(spec.get("hits", 1)) and (int(f.hits_done) == 0 or frame - int(f.last_hit_frame) >= int(spec.get("interval", 6)))
	if can_hit:
		var reach: float = _reach_for(f, String(f.move))
		for other in fighters:
			if other.team == f.team or other.eliminated:
				continue
			var offset: Vector3 = Vector3(float(other.pos.x) - float(f.pos.x), 0.0, float(other.pos.z) - float(f.pos.z))
			var dist: float = offset.length()
			if dist > reach:
				continue
			if kind != "aoe" and dist > 0.05 and offset.dot(f.facing) < 0.0:
				continue
			if other.downed:
				if not f.hit_ids.has(other.id):
					f.hit_ids[other.id] = true
					other.bleed = maxf(0.0, float(other.bleed) - 2.5)
					_impact(other.pos, 0.5, bool(f.is_player))
					if float(other.bleed) <= 0.0:
						_eliminate(other, f, "Finisher")
				continue
			if String(other.move) == "Dash" and int(other.frame) <= 10:
				_perfect_dodge(other)
				continue
			if float(other.invuln) > 0.0:
				continue
			if not multi and f.hit_ids.has(other.id):
				continue
			if float(other.counter_stance) > 0.0 and kind in ["strike", "slip_strike", "rush", "high_evade", "roll_kick", "multi", "chain_pull"]:
				other.counter_stance = 0.0
				f.hit_ids[other.id] = true
				_apply_hit(other, f, 110, true, "counter", [0, 0, 0, 110, 4], dist)
				break
			var base: int = int(data[3])
			if kind == "multi" and spec.has("hit_damages"):
				var damages: Array = spec.hit_damages
				base = int(damages[mini(int(f.hits_done), damages.size() - 1)])
			f.hit_ids[other.id] = true
			f.hits_done = int(f.hits_done) + 1
			f.last_hit_frame = frame
			_apply_hit(f, other, base, int(data[4]) >= 4, kind, data, dist)
			if not multi:
				break
	if frame >= startup + int(data[1]) + int(data[2]):
		_start_move(f, "")

func _apply_hit(attacker: Dictionary, target: Dictionary, base: int, heavy: bool, kind: String, data: Array, dist: float) -> void:
	# --- Block / Parry (GDD: 140°-Frontkegel, Parry in den ersten 4 Frames, 24-Frame-Sperre)
	if bool(target.blocking) and String(target.move) == "" and kind != "grab":
		var toward_attacker: Vector3 = Vector3(float(attacker.pos.x) - float(target.pos.x), 0.0, float(attacker.pos.z) - float(target.pos.z))
		var front_block: bool = toward_attacker.length() < 0.01 or toward_attacker.normalized().dot(target.facing) >= 0.34
		if front_block and float(target.guard_age) <= 4.5 / 60.0 and float(target.parry_cd) <= 0.0:
			# Perfekter Parry: kein Schaden, Angreifer in 24 Frames Konter-Recovery, 12 Flow für Verteidiger
			target.parry_cd = 24.0 / 60.0
			target.parries = int(target.parries) + 1
			target.counter_stance = 13.0 / 60.0
			target.flow = minf(100.0, float(target.flow) + 12.0)
			if String(target.char) == "Ren":
				target.guard_meter = minf(100.0, float(target.guard_meter) + 6.0)
				target.mark = 2.0
				if float(target.od_ticks) > 0.0:
					target.parry_ready = true
			attacker.stagger = maxf(float(attacker.stagger), 24.0 / 60.0)
			attacker.move = ""
			attacker.hit_ids = {}
			attacker.freeze = maxf(float(attacker.freeze), 0.12)
			target.freeze = maxf(float(target.freeze), 0.06)
			attacker.combo_hits = 0
			attacker.combo_timer = 0.0
			_impact(target.pos, 0.8, bool(target.is_player) or bool(attacker.is_player))
			if _near_player(target.pos, 12.0):
				_sfx("parry", target.pos)
				BattleFx.hit(self, target.pos + target.facing * 0.5 + Vector3.UP * 1.25, Color("#69f6db"), target.facing, 1.1)
			if target.is_player:
				slowmo_timer = maxf(slowmo_timer, 0.45)
			_spawn_popup(target.pos, "PARRY!", Color("#69f6db"))
			_add_feed("%s  PARRY!  (%s)" % [String(target.label), String(attacker.label)], Color("#69f6db"))
			_notice_for(target, "PARRY! — KONTER BEREIT")
			return
		if front_block:
			var guard_damage := 30.0 if heavy else 12.0
			if String(attacker.weapon) != "" and String(attacker.move) in ["Weapon Light", "Weapon Heavy"]:
				guard_damage *= float(Roster.WEAPONS[String(attacker.weapon)].guard_mult)
			target.guard_meter = maxf(0.0, float(target.guard_meter) - guard_damage)
			if String(target.char) == "Mora" and heavy:
				target.grab_bonus = 1
			_impact(target.pos, 0.35, false)
			target.kb = _flat_dir(attacker.pos, target.pos) * (6.0 if heavy else 2.5)
			if _near_player(target.pos, 12.0):
				_sfx("block", target.pos)
				BattleFx.sparks(self, target.pos + target.facing * 0.45 + Vector3.UP * 1.2, Color("#ffca65"), target.facing, 12, 9.0, 70.0, 0.25)
			attacker.freeze = float(data[4]) / 60.0
			if float(target.guard_meter) <= 0.0:
				target.blocking = false
				target.guard_rest = 0.0
				target.stagger = maxf(float(target.stagger), 36.0 / 60.0)
				_spawn_popup(target.pos, "GUARD BREAK!", Color("#ff668a"))
				_sfx("guard_break", target.pos)
				_add_feed("%s  DECKUNG GEBROCHEN" % String(target.label), Color("#ff668a"))
				_notice_for(target, "DECKUNG GEBROCHEN — 36 FRAMES VERWUNDBAR")
			else:
				_notice_for(target, "GEBLOCKT — GUARD %d" % int(ceilf(float(target.guard_meter))))
			return
	var combo_hits: int = int(target.combo_hits)
	var scale := 100 - combo_hits * 10 if combo_hits < 3 else maxi(30, 70 - (combo_hits - 3) * 5)
	var base_damage := base
	if int(attacker.bloodrush) > 0:
		base_damage = int(round(float(base_damage) * (1.0 + 0.02 * int(attacker.bloodrush))))
	var damage := floori(float(base_damage * scale) / 100.0)
	if float(target.buffs.iron) > 0.0:
		damage = floori(float(damage) * 0.85)
	damage = maxi(1, damage)
	var actual: int = mini(int(target.hp), damage)
	target.hp = int(target.hp) - actual
	attacker.damage_dealt = int(attacker.damage_dealt) + actual
	# Flow & Overdrive für den Angreifer
	var gained := 8 if heavy else 4
	if float(attacker.buffs.adrenalin) > 0.0:
		gained += floori(float(gained) * 0.25)
	if int(attacker.bloodrush) > 0:
		gained += floori(float(gained) * 0.02 * int(attacker.bloodrush))
	if float(attacker.od_ticks) > 0.0 and attacker.char == "Kai":
		gained += 3
	attacker.flow = minf(100.0, float(attacker.flow) + float(gained))
	var finisher_name: String = String(Roster.CHARACTERS[attacker.char].overdrive.finisher)
	if String(attacker.move) != finisher_name and float(attacker.od_ticks) <= 0.0:
		attacker.od_charge = mini(100, int(attacker.od_charge) + 12)
	# Rettungsfortschritt: Schaden lebender Teammitglieder an aktiven Gegnern
	for ally in fighters:
		if ally.team == attacker.team and ally.downed and not ally.eliminated:
			ally.rescue_damage = float(ally.rescue_damage) + float(actual)
			while float(ally.rescue_damage) >= 150.0 and float(ally.rescue_bonus) < 2.0:
				ally.rescue_damage = float(ally.rescue_damage) - 150.0
				ally.rescue_bonus = minf(2.0, float(ally.rescue_bonus) + 0.5)
	# Assists in Duos/Trios
	if combo_hits > 0 and int(target.combo_team) == int(attacker.team) and int(target.last_attacker_id) != int(attacker.id):
		var assister = _fighter_by_id(int(target.last_attacker_id))
		if assister is Dictionary and not bool(assister.eliminated):
			assister.flow = minf(100.0, float(assister.flow) + 4.0)
	if combo_hits >= 1 and combo_hits % 2 == 0:
		attacker.flow = minf(100.0, float(attacker.flow) + 4.0)
	# Waffenabnutzung
	if String(attacker.move) in ["Weapon Light", "Weapon Heavy"] and int(attacker.weapon_uses) > 0:
		attacker.weapon_uses = int(attacker.weapon_uses) - 1
		if int(attacker.weapon_uses) == 0:
			attacker.weapon = ""
			attacker.weapon_node.visible = false
			_notice_for(attacker, "WAFFE ZERBROCHEN")
	if kind == "grab":
		attacker.grab_bonus = 0
	# Chain Pull zieht das Ziel heran
	if kind == "chain_pull" and int(target.hp) > 0:
		var pull_dir := Vector3(float(target.pos.x) - float(attacker.pos.x), 0.0, float(target.pos.z) - float(attacker.pos.z))
		pull_dir = pull_dir.normalized() if pull_dir.length() > 0.05 else attacker.facing
		target.pos = Vector3(
			clampf(float(attacker.pos.x) + pull_dir.x * 1.2, -ARENA_LIMIT, ARENA_LIMIT), 0.0,
			clampf(float(attacker.pos.z) + pull_dir.z * 1.2, -ARENA_LIMIT, ARENA_LIMIT))
	if kind not in ["rush", "multi"]:
		target.stagger = maxf(float(target.stagger), 0.42 if heavy else 0.24)
	# Tag-Relay-Fenster: Launcher (oder Wall-Splat) öffnet einmalig ein Relay für den Partner
	var opened_relay := false
	if int(target.hp) > 0 and not bool(target.relay_used):
		var is_launcher: bool = String(attacker.move) == "Launcher" or bool(attacker.spec.get("launcher", false))
		if is_launcher and not bool(target.relay_window > 0.0):
			target.relay_window = 1.1
			target.relay_open_by = attacker.id
			opened_relay = true
	if opened_relay and int(attacker.team) == int(player.team) and int(attacker.id) != int(player.id) and not bool(player.eliminated):
		_notice("T — RELAY! (20 Flow)")
	# Mehrfachtreffer: erst der letzte Schlag ist der eigentliche Finisher
	var fin_now: bool = String(attacker.move) == finisher_name and int(attacker.hits_done) >= int(attacker.spec.get("hits", 1))
	# Hitstop: beide frieren kurz ein, je härter desto länger
	var stop := 0.17 if fin_now else (0.05 if kind in ["rush", "multi"] else (0.10 if heavy else 0.045))
	attacker.freeze = maxf(float(data[4]) / 60.0, stop)
	target.freeze = maxf(float(target.freeze), stop)
	target.charging = false
	target.move = ""
	target.combo_hits = combo_hits + 1
	target.combo_timer = 3.0
	target.combo_team = attacker.team
	target.last_attacker_id = attacker.id
	target.last_hit_by = attacker.id
	target.last_hit_frame = sim_tick
	attacker.run = int(target.combo_hits)
	attacker.run_time = 3.0
	attacker.best_run = maxi(int(attacker.best_run), int(target.combo_hits))
	if target.is_player:
		_mark_hurt(attacker.pos)
	if attacker.is_player:
		player_combo = int(target.combo_hits)
		player_combo_timer = 3.0
	var move_name := String(attacker.move)
	var involved: bool = bool(attacker.is_player) or bool(target.is_player)
	var chest := Vector3(float(target.pos.x), 1.2 + float(target.height), float(target.pos.z))
	var hit_dir := _flat_dir(attacker.pos, target.pos)
	var power := 1.9 if fin_now else (1.0 if heavy or move_name in ["Smash", "Vanish Strike"] else 0.5)
	_apply_reaction(attacker, target, heavy, kind, fin_now)
	target.flash = 1.0
	# Ultimate: erst läuft die Szene, der große Einschlag kommt an ihrem Ende
	if not (fin_now and _open_scene(attacker, "ult", target, actual)):
		_impact(target.pos, 0.35 + power * 0.45, involved)
		if involved or _near_player(target.pos, 12.0):
			_sfx("hit_heavy" if power >= 1.0 else "hit", target.pos)
			var energy: Color = BattleFx.energy_color(Color(attacker.color))
			BattleFx.hit(self, chest - hit_dir * 0.25, energy.lerp(Color("#ffb45a"), 0.35), hit_dir, power)
			Signature.hit(self, attacker, chest - hit_dir * 0.2, hit_dir, power)
			if power >= 1.0 or kind == "aoe":
				Fx.shockwave(self, Vector3(chest.x, 0.07, chest.z), energy, 0.5, 2.2, 0.32)
			if kind in ["aoe", "grab"] or move_name == "Weapon Break":
				BattleFx.crater(self, target.pos, energy, 3.6, 12)
				arena.leaf_burst(target.pos, 1.0)
		if fin_now:
			_ult_blast(attacker, target.pos, involved)
		if int(target.hp) > 0 and int(profile.data.dmg) > 0:
			var dmg_text := "%d" % actual
			if fin_now:
				dmg_text += "!"
			_spawn_popup(target.pos + Vector3.UP * float(target.height), dmg_text, Color("#ffd24a") if power >= 1.0 else Color("#fff3d0"), 1.5 if fin_now else (1.0 if power >= 1.0 else 0.7))
	if int(target.hp) <= 0:
		_down_fighter(target, attacker, "KO")

func _perfect_dodge(f: Dictionary) -> void:
	if float(f.dodge_cd) > 0.0:
		return
	f.dodge_cd = 0.6
	f.flow = minf(100.0, float(f.flow) + 12.0)
	if _near_player(f.pos, 14.0):
		BattleFx.afterimage(self, f.node, Color(f.color), 0.5)
		_spawn_popup(f.pos, "PERFECT DODGE!", Color("#8ef0ff"), 0.8)
	if f.is_player:
		_sfx("parry")
		slowmo_timer = maxf(slowmo_timer, 0.6)

# ---------------------------------------------------------------- Bots

func _tick_bot(f: Dictionary, delta: float) -> void:
	if String(f.move) != "" or bool(f.blocked):
		f.blocking = false
		return
	if float(f.chase_time) > 0.0 and float(f.flow) >= 45.0 and rng.randf() < 0.03 and _try_chase(f):
		return
	if bool(f.blocking):
		var held = _nearest_enemy(f, 8.0)
		if held != null:
			f.facing = _flat_dir(f.pos, held.pos)
			# Parry: die Deckung genau vor dem Treffer neu ansetzen
			if bool(f.ai.get("parry", false)) and String(held.move) != "" and float(f.parry_cd) <= 0.0:
				var until_hit: int = int(_move_data(held, String(held.move))[0]) - int(held.frame)
				if until_hit >= 1 and until_hit <= 3:
					f.guard_age = 0.0
					f.ai.parry = false
		f.wish = Vector3.ZERO
		f.ai.block_timer = float(f.ai.block_timer) - delta
		if float(f.ai.block_timer) <= 0.0:
			f.blocking = false
		return
	if float(f.flow) >= 20.0 and _try_relay(f):
		return
	var center_dist: float = Vector2(float(f.pos.x), float(f.pos.z)).length()
	if center_dist > maxf(1.0, storm_radius - 1.5):
		var inward := Vector3(-float(f.pos.x), 0.0, -float(f.pos.z))
		if inward.length() > 0.05:
			f.wish = inward.normalized()
			f.facing = f.wish
		return
	for other in fighters:
		if other.team == f.team and other.id != f.id and other.downed and not other.eliminated:
			var to_ally: Vector3 = Vector3(float(other.pos.x) - float(f.pos.x), 0.0, float(other.pos.z) - float(f.pos.z))
			if to_ally.length() > 1.1:
				f.wish = to_ally.normalized()
				f.facing = f.wish
			return
	var target = _nearest_enemy(f, 60.0)
	if String(f.weapon) == "":
		var best_key := ""
		var best_d := 9.0
		for key in Roster.WEAPON_ORDER:
			var entry: Dictionary = weapons[key]
			if not bool(entry.available):
				continue
			var d: float = _flat_dist(f.pos, entry.node.position)
			if d < best_d:
				best_d = d
				best_key = key
		if best_key != "":
			if best_d < 1.4:
				_collect_weapon(f, best_key)
			else:
				f.wish = _flat_dir(f.pos, weapons[best_key].node.position)
				f.facing = f.wish
			return
	for key in pods.keys():
		var pod: Dictionary = pods[key]
		if not bool(pod.available):
			continue
		var pd: float = _flat_dist(f.pos, pod.node.position)
		if pd < 4.5 and (target == null or _flat_dist(f.pos, target.pos) > 4.5 or float(f.hp) < 550.0):
			if pd < 1.4:
				_activate_buff(f, key)
			else:
				f.wish = _flat_dir(f.pos, pod.node.position)
				f.facing = f.wish
			return
	if target == null:
		return
	var to_target := Vector3(float(target.pos.x) - float(f.pos.x), 0.0, float(target.pos.z) - float(f.pos.z))
	var dist: float = to_target.length()
	var dir: Vector3 = to_target.normalized() if dist > 0.05 else f.facing
	f.facing = dir
	# Bot lädt auf Distanz Energie, wenn ihm der Flow ausgeht
	if dist > (4.0 if bool(f.charging) else 6.5) and float(f.flow) < (85.0 if bool(f.charging) else 30.0):
		_tick_charge(f, delta)
		return
	f.charging = false
	# Bot-Deckung: blockt (und parryt mit etwas Glück), wenn ein Gegner ausholt
	if dist < 2.9 and float(f.guard_meter) > 12.0 and String(target.move) != "":
		var tdata: Array = _move_data(target, String(target.move))
		var startup_end: int = int(tdata[0]) + int(tdata[1])
		if int(target.frame) <= startup_end and float(target.facing.dot(-dir)) > 0.1 and rng.randf() < bot_block_chance:
			# Ren braucht im Overdrive einen Parry, bevor die Ultimate geht
			if String(f.char) == "Ren" and rng.randf() < bot_special_chance * 0.5 and _try_special(f, 0):
				return
			var eager: bool = String(f.char) == "Ren" and float(f.od_ticks) > 0.0
			f.blocking = true
			f.ai.parry = rng.randf() < bot_parry_chance * (2.0 if eager else 1.0)
			f.guard_age = 0.1      # ohne diesen Entschluss bleibt es ein normaler Block
			f.guard_rest = 0.0
			f.ai.block_timer = rng.randf_range(0.30, 0.55)
			f.wish = Vector3.ZERO
			return
	# Ultimate: im Overdrive nah heran und zünden
	if float(f.od_ticks) > 0.0 and dist < 2.1 and float(target.invuln) <= 0.0 and (String(f.char) != "Ren" or bool(f.parry_ready)):
		if rng.randf() < bot_ult_chance * (4.0 if float(f.od_ticks) < 2.0 else 1.0) and _try_overdrive(f):
			return
	if float(f.od_ticks) <= 0.0 and int(f.od_charge) >= 100 and dist < 3.0:
		if _try_overdrive(f):
			return
	var ai: Dictionary = f.ai
	ai.timer = float(ai.timer) - delta
	if dist > 2.05:
		if float(ai.timer) <= 0.0 and dist > 4.2 and float(f.flow) >= 22.0:
			ai.timer = rng.randf_range(1.6, 3.0) * bot_pace
			if _try_action(f, "dash", dir):
				return
		f.wish = dir
		if dist < 6.0 and float(f.flow) >= 30.0 and rng.randf() < bot_special_chance * 2.0:
			var idx := _bot_pick_special(f, dist)
			if idx >= 0:
				_try_special(f, idx)
		return
	f.wish = Vector3.ZERO
	if float(ai.timer) > 0.0:
		return
	ai.timer = rng.randf_range(0.30, 0.66) * bot_pace
	if rng.randf() < bot_special_chance:
		var idx := _bot_pick_special(f, dist)
		if idx >= 0 and _try_special(f, idx):
			return
	if String(f.weapon) != "" and int(f.weapon_uses) > 0:
		var use_heavy := rng.randf() < 0.35 and dist < _reach_for(f, "Weapon Heavy")
		_try_action(f, "heavy" if use_heavy else "light", dir)
		return
	var roll := rng.randf()
	if roll < 0.28 and dist < _reach_for(f, "Launcher"):
		_try_action(f, "launcher", dir)
	elif roll < 0.62:
		_try_action(f, "heavy", dir)
	else:
		_try_action(f, "light", dir)

func _bot_pick_special(f: Dictionary, dist: float) -> int:
	var specs: Array = Roster.CHARACTERS[f.char].specials
	var options: Array = []
	for i in range(specs.size()):
		if float(f.cds[i]) > 0.0 or float(f.flow) < float(specs[i].cost):
			continue
		var kind: String = specs[i].get("kind", "")
		if kind in ["feint", "guard_step", "stance"]:
			continue
		if kind == "chain_pull":
			if dist < 5.8 and dist > 2.0:
				options.append(i)
		elif dist < 2.3:
			options.append(i)
	if options.is_empty():
		return -1
	return int(options[rng.randi() % options.size()])

# ---------------------------------------------------------------- Storm, Darstellung, HUD-Helfer

func _update_storm(delta: float) -> void:
	storm_tick += delta
	storm_clock += delta
	var phase_index: int = mini(storm_phase, STORM_PHASES.size() - 1)
	var phase: Dictionary = STORM_PHASES[phase_index]
	var prev_radius: float = START_RADIUS if phase_index == 0 else float(STORM_PHASES[phase_index - 1].radius)
	var wait: float = float(phase.wait)
	var shrink: float = float(phase.shrink)
	if storm_clock >= wait + shrink:
		if storm_phase < STORM_PHASES.size() - 1:
			storm_clock -= wait + shrink
			storm_phase += 1
			phase_index = storm_phase
			phase = STORM_PHASES[phase_index]
			prev_radius = float(STORM_PHASES[phase_index - 1].radius)
			wait = float(phase.wait)
			shrink = float(phase.shrink)
		else:
			storm_clock = wait + shrink
	if storm_clock <= wait:
		storm_radius = prev_radius
	else:
		var t := clampf((storm_clock - wait) / maxf(shrink, 0.01), 0.0, 1.0)
		storm_radius = lerpf(prev_radius, float(phase.radius), t)
	if storm_tick >= 0.5:
		storm_tick -= 0.5
		var dps := float(phase.dps)
		for f in fighters:
			if f.eliminated or f.downed:
				continue
			var d: float = Vector2(float(f.pos.x), float(f.pos.z)).length()
			if d > storm_radius and float(f.freeze) < 0.5:      # nicht während einer Ultimate-Szene
				var dmg := dps * 0.5
				if float(f.buffs.iron) > 0.0:
					dmg *= 0.85
				f.hp = maxf(0.0, float(f.hp) - dmg)
				f.last_hit_by = -1
				f.bleed_cause = "Storm"
				if float(f.hp) <= 0.0:
					_down_fighter(f, null, "Storm")

func storm_status_text() -> String:
	var phase_index: int = mini(storm_phase, STORM_PHASES.size() - 1)
	var phase: Dictionary = STORM_PHASES[phase_index]
	var wait: float = float(phase.wait)
	var shrink: float = float(phase.shrink)
	if storm_clock < wait:
		return "STORM %d  —  %.0f s bis Schrumpfung" % [phase_index + 1, ceilf(wait - storm_clock)]
	return "STORM %d  —  schrumpft %.0f s" % [phase_index + 1, ceilf(maxf(0.0, wait + shrink - storm_clock))]

func alive_fighter_count() -> int:
	var count := 0
	for f in fighters:
		if not f.eliminated:
			count += 1
	return count

func player_team_members() -> Array:
	var members: Array = []
	for f in fighters:
		if f.team == player.team:
			members.append(f)
	return members

# Meldung für genau einen Kämpfer: hier auf dem Schirm oder beim Mitspieler im Netz
func _notice_for(f: Dictionary, text: String) -> void:
	if bool(f.is_player) and not net_dedicated:
		_notice(text)
	elif net_controlled.has(int(f.id)):
		f.note = text
		f.note_id = int(f.note_id) + 1

func _is_human(f: Dictionary) -> bool:
	return (bool(f.is_player) and not net_dedicated) or net_controlled.has(int(f.id))

func _notice(text: String) -> void:
	notice = text
	notice_timer = 2.6

# Klang abspielen; mit Ort wird er leiser, je weiter weg er vom Spieler ist
func _sfx(key: String, at = null) -> void:
	if audio == null or showcase:
		return
	var db := 0.0
	if at is Vector3 and not player.is_empty():
		var dist := _flat_dist(at, player.pos)
		if dist > 18.0:
			return
		db = -maxf(0.0, dist - 3.0) * 1.3
	audio.play_sfx(key, db)

func _local_presentation() -> bool:
	# Zeitlupe/Nahaufnahme nur offline und mit Bild – online darf niemand das Match anhalten
	return net_mode == "" and (DisplayServer.get_name() != "headless" or present_headless)

# Merkt sich, woher ein Treffer kam; das HUD zeigt es, wenn der Angreifer nicht im Bild ist
func _mark_hurt(from: Vector3) -> void:
	hurt_marks = hurt_marks.filter(func(m): return _flat_dist(m[0], from) > 1.5)
	hurt_marks.append([from, 1.2])

func _tick_hurt(delta: float) -> void:
	for mark in hurt_marks:
		mark[1] = float(mark[1]) - delta
	hurt_marks = hurt_marks.filter(func(m): return float(m[1]) > 0.0)

func _start_cinematic(seconds: float) -> void:
	if _local_presentation():
		cinematic_timer = seconds
		cinematic_total = seconds

# ---------------------------------------------------------------- Ultimate-Szenen
# Offline hält das Match an, während Angreifer und Ziel eine choreografierte Szene spielen
# (Ablauf in signature.gd). Positionen und Werte der Simulation bleiben unberührt.

# Online läuft das Match weiter: Angreifer und Ziel sind für die Dauer eingefroren und
# unverwundbar, beide sehen die Szene, alle anderen sehen die Ultimate von außen.
func _open_scene(f: Dictionary, phase: String, foe = null, damage := 0) -> bool:
	if net_mode == "":
		if not (bool(f.is_player) or (foe != null and bool(foe.is_player))) or not _start_scene(f, phase, foe):
			return false
		cine["damage"] = damage
		return true
	if net_mode != "host" or not (_is_human(f) or (foe != null and _is_human(foe))):
		return false
	var scene: Dictionary = Signature.scene_for(String(f.char), phase)
	if scene.is_empty():
		return false
	f.scene_time = float(scene.len)
	f.scene_phase = phase
	f.scene_foe = int(foe.id) if foe != null else -1
	f.scene_damage = damage
	f.scene_last = -0.01
	for who in [f, foe]:
		if who != null:
			who.freeze = float(scene.len)
			who.invuln = maxf(float(who.invuln), 0.4)
	_watch_scene(f)
	return true

# Spielt die Szene auf diesem Rechner ab, wenn der eigene Kämpfer beteiligt ist
func _watch_scene(f: Dictionary) -> void:
	var foe = _fighter_by_id(int(f.scene_foe)) if int(f.scene_foe) >= 0 else null
	if net_dedicated or not (bool(f.is_player) or (foe != null and bool(foe.is_player))):
		return
	if String(f.scene_phase) == "ult" and bool(f.is_player):
		_show_cutin(String(Roster.CHARACTERS[String(f.char)].overdrive.finisher), Color(f.color), String(f.char))
	if _start_scene(f, String(f.scene_phase), foe):
		cine["damage"] = int(f.scene_damage)

func _tick_online_scenes(delta: float) -> void:
	if cinematic_timer > 0.0:
		cinematic_timer = maxf(0.0, cinematic_timer - delta)
		_tick_scene(delta)
	for f in fighters:
		if float(f.scene_time) <= 0.0:
			continue
		var scene: Dictionary = Signature.scene_for(String(f.char), String(f.scene_phase))
		f.scene_time = maxf(0.0, float(f.scene_time) - delta)
		var t := float(scene.len) - float(f.scene_time)
		var last := float(f.scene_last)
		f.scene_last = maxf(last, t)
		if (not cine.is_empty() and int(cine.who) == int(f.id)) or not _near_player(f.pos, 20.0):
			continue
		for cue in scene.cues:
			if float(cue[0]) > last and float(cue[0]) <= t:
				Signature.fire(self, f, String(cue[1]))
		if scene.has("blast") and last < float(scene.blast) and t >= float(scene.blast):
			var foe = _fighter_by_id(int(f.scene_foe))
			_ult_blast(f, foe.pos if foe != null else f.pos + f.facing * 1.3, false)
			if foe != null:
				_spawn_popup(foe.pos, "%d!" % int(f.scene_damage), Color("#ffd24a"), 1.5)

func _start_scene(f: Dictionary, phase: String, foe = null) -> bool:
	if DisplayServer.get_name() == "headless" and not present_headless:
		return false
	var scene: Dictionary = Signature.scene_for(String(f.char), phase)
	if scene.is_empty():
		return false
	_close_stage()
	var dir: Vector3 = f.facing
	var origin := Vector3(float(f.pos.x), 0.0, float(f.pos.z))
	if foe != null:
		dir = _flat_dir(f.pos, foe.pos)
		if _flat_dist(f.pos, foe.pos) < 0.2:
			dir = f.facing
		origin = Vector3(float(foe.pos.x), 0.0, float(foe.pos.z)) - dir * 1.3
	cine = {"who": int(f.id), "foe": int(foe.id) if foe != null else -1, "phase": phase, "scene": scene, "origin": origin, "dir": dir, "last": -0.01, "blasted": false, "damage": 0,
		"color": BattleFx.energy_color(Color(f.color)), "stage": null, "floor": null, "hidden": []}
	cinematic_total = float(scene.len)
	cinematic_timer = cinematic_total
	if phase == "ult":
		if not bool(f.is_player):
			_show_cutin(String(Roster.CHARACTERS[String(f.char)].overdrive.finisher), Color(f.color), String(f.char))
		if DisplayServer.get_name() != "headless":
			var theme := int(Signature.SCENES[String(f.char)].theme)
			cine.stage = Signature.open_domain(self, origin + dir * 0.8, theme, cine.color)
			for entry in weapons.values() + pods.values():
				if entry.node.visible and _flat_dist(entry.node.position, origin) < 12.0:
					entry.node.visible = false
					cine.hidden.append(entry.node)
	return true

func cine_foe() -> Variant:
	return _fighter_by_id(int(cine.foe)) if cinematic_timer > 0.0 and not cine.is_empty() and int(cine.foe) >= 0 else null

func _tick_scene(delta: float) -> void:
	impact = maxf(0.0, impact - delta * 5.5)
	if cine.is_empty():
		return
	var t := cinematic_total - cinematic_timer
	var f = _fighter_by_id(int(cine.who))
	for cue in cine.scene.cues:
		if float(cue[0]) > float(cine.last) and float(cue[0]) <= t and t < cinematic_total:
			var before := punch
			Signature.fire(self, f, String(cue[1]))
			if punch > before + 0.05 and cine_foe() != null:
				VroidChar.AnimFSM.play(cine_foe().node, String(Signature.foe_at(cine.scene, t)[0]), true)
	cine.last = t
	if cine.phase == "ult":
		var blast := float(cine.scene.blast)
		if cine.stage != null:
			var open := smoothstep(0.0, 0.22, t) * (1.0 - smoothstep(blast + 0.10, blast + 0.55, t))
			for part in [cine.stage, cine.stage.get_child(0)]:
				part.material_override.set_shader_parameter("open", open)
				part.material_override.set_shader_parameter("clock", t)
				part.material_override.set_shader_parameter("burst", clampf(1.0 - absf(t - blast - 0.06) / 0.16, 0.0, 1.0) * 0.85)
			arena.visible = t < 0.22 or t > blast + 0.10
		if t >= blast and not bool(cine.blasted):
			_scene_blast()
	if cinematic_timer <= 0.0:
		_end_scene()

func _scene_blast() -> void:
	cine.blasted = true
	var spot: Vector3 = cine.origin + cine.dir * 1.3
	_ult_blast(_fighter_by_id(int(cine.who)), spot, true)
	var foe = _fighter_by_id(int(cine.foe))
	if foe is Dictionary:
		foe.flash = 1.0
		_spawn_popup(spot + Vector3.UP * 0.4, "%d!" % int(cine.damage), Color("#ffd24a"), 1.7)

func _end_scene() -> void:
	if cine.phase == "ult":
		if not bool(cine.blasted):
			_scene_blast()
		# Das Ziel fliegt dort weiter, wo die Szene es gelassen hat
		var foe = _fighter_by_id(int(cine.foe))
		if foe is Dictionary:
			var at: Vector3 = Signature.foe_at(cine.scene, cinematic_total)[1]
			foe.height = maxf(float(foe.height), minf(at.y, 1.6))
			foe.node.position = Vector3(float(foe.pos.x), float(foe.height), float(foe.pos.z))
		if net_mode == "":
			slowmo_timer = maxf(slowmo_timer, 0.35)
	_close_stage()
	cine = {}

func _close_stage() -> void:
	if cine.is_empty():
		return
	if cine.stage != null and is_instance_valid(cine.stage):
		cine.stage.queue_free()
	for node in cine.hidden:
		if is_instance_valid(node):
			node.visible = true
	cine.hidden = []
	cine.stage = null
	if arena != null:
		arena.visible = true

# Der große Einschlag einer Ultimate: Krater, Druckwelle, und alles ringsum geht zu Bruch
func _ult_blast(attacker: Dictionary, spot: Vector3, involved: bool) -> void:
	_impact(spot, 1.3, involved)
	if not involved and not _near_player(spot, 16.0):
		return
	var energy: Color = BattleFx.energy_color(Color(attacker.color))
	_sfx("ultimate", null if involved else spot)
	if involved and audio != null:
		audio.duck(0.9)
	BattleFx.hit(self, spot + Vector3.UP * 1.1, energy.lerp(Color.WHITE, 0.3), attacker.facing, 2.4)
	Signature.hit(self, attacker, spot + Vector3.UP * 1.1, attacker.facing, 2.0)
	Signature.flash(self, spot + Vector3.UP * 1.5, energy, 7.0, 13.0, 0.5)
	BattleFx.crater(self, spot, energy, 7.5, 26)
	Fx.shockwave(self, Vector3(spot.x, 0.07, spot.z), energy, 0.8, 7.0, 0.7)
	Fx.shockwave(self, Vector3(spot.x, 0.07, spot.z), Color.WHITE, 0.4, 4.5, 0.4)
	for ring in [1.6, 3.2, 4.8]:
		for i in range(10):
			var away := Vector3(sin(TAU * float(i) / 10.0), 0.0, cos(TAU * float(i) / 10.0))
			arena.strike(spot + away * float(ring) + Vector3.UP * 0.4, away * 13.0)
	for i in range(4):
		arena.leaf_burst(spot + Vector3(sin(TAU * i / 4.0), 0, cos(TAU * i / 4.0)) * 2.5, 1.5)
	if involved:
		impact_frame = 1.0
		if cine.is_empty():
			slowmo_timer = maxf(slowmo_timer, 0.9)

# Pose und Ort einer Figur während der Szene. false: normale Darstellung.
func _pose_scene(f: Dictionary, rig: Node3D, delta: float) -> bool:
	var t := cinematic_total - cinematic_timer
	var dir: Vector3 = cine.dir
	var yaw := atan2(dir.x, dir.z)
	var at := Vector3.ZERO
	var state := ""
	if int(f.id) == int(cine.who):
		state = "clip:Awaken" if cine.phase == "awaken" else "clip:Ult"
		rig.rotation = Vector3(0, yaw, 0)
	elif int(f.id) == int(cine.foe):
		var info: Array = Signature.foe_at(cine.scene, t)
		at = info[1]
		state = String(info[0])
		if punch > 0.1:
			at.x += sin(anim_time * 97.0) * 0.05 * punch
		var lean: float = {"launched": -0.75, "down": -1.5}.get(state, 0.0)
		rig.rotation = Vector3(lerp_angle(rig.rotation.x, lean, clampf(delta * 14.0, 0.0, 1.0)), yaw + PI, 0)
		if state == "down":
			at.y += 0.14
	else:
		rig.visible = false
		return true
	rig.visible = true
	rig.position = cine.origin + _scene_basis() * at
	for part in ["FootRing", "BlobShadow"]:
		var mark: Node3D = rig.find_child(part, true, false)
		if mark != null:
			mark.visible = false
	f.weapon_node.visible = false
	_update_fighter_fx(f, rig, delta)
	VroidChar.animate(rig, state, anim_time + float(f.id) * 0.37, 0)
	return true

func _scene_basis() -> Basis:
	var dir: Vector3 = cine.dir
	return Basis(Vector3.UP.cross(dir), Vector3.UP, dir)

func glitch(f: Dictionary, amount: float) -> void:
	if bool(f.is_player) or _near_player(f.pos, 4.0) or (not cine.is_empty() and int(cine.who) == int(f.id)):
		glitch_level = maxf(glitch_level, amount)

func _near_player(at: Vector3, dist: float) -> bool:
	return not player.is_empty() and _flat_dist(at, player.pos) < dist

# Kamerawackeln nach Entfernung; volle Bildschirmwucht nur, wenn der Spieler beteiligt ist.
func _impact(at: Vector3, strength: float, involved: bool) -> void:
	flash_at = Vector3(at.x, 1.3, at.z)
	if involved:
		impact = maxf(impact, strength)
		punch = maxf(punch, strength)
	elif not player.is_empty():
		impact = maxf(impact, strength * 0.35 * clampf(1.0 - _flat_dist(at, player.pos) / 9.0, 0.0, 1.0))

# Effekte auf dem Client aus dem bestätigten Zustand ableiten
func _client_feedback(f: Dictionary, old_hp: float, was_out: bool, old: Array) -> void:
	if net_mode != "client":
		return
	if bool(f.eliminated) and not was_out:
		f.ko_time = 1.5
		_sfx("ko", f.pos)
	# Was sich gegenüber dem letzten Stand geändert hat, wird hör- und sichtbar
	if String(f.move) != String(old[0]):
		match String(f.move):
			"Dash", "Homing":
				_sfx("dash", f.pos)
				BattleFx.dust(self, f.pos, 6, 0.8, 3.0, 0.5)
			"Vanish Strike":
				_sfx("vanish", f.pos)
				BattleFx.vanish(self, f.pos + Vector3.UP * float(f.height), Color(f.color))
	if float(f.guard_meter) < float(old[1]) - 5.0 and _near_player(f.pos, 14.0):
		_sfx("block", f.pos)
		BattleFx.sparks(self, f.pos + f.facing * 0.45 + Vector3.UP * 1.2, Color("#ffca65"), f.facing, 12, 9.0, 70.0, 0.25)
	if bool(f.blocking) and float(f.counter_stance) > float(old[2]) + 0.05 and _near_player(f.pos, 14.0):
		_sfx("parry", f.pos)
		BattleFx.hit(self, f.pos + f.facing * 0.5 + Vector3.UP * 1.25, Color("#69f6db"), f.facing, 1.1)
	if float(f.od_ticks) > 0.0 and float(old[3]) <= 0.0 and _near_player(f.pos, 18.0):
		_sfx("overdrive", f.pos)
		BattleFx.crater(self, f.pos, Color(f.color), 4.4, 16)
	if bool(f.charging) and not bool(old[4]) and _near_player(f.pos, 14.0):
		_sfx("charge", f.pos)
	if bool(old[5]) and not bool(f.flung) and not bool(f.eliminated) and _near_player(f.pos, 16.0):
		_sfx("crash", f.pos)
		BattleFx.crater(self, f.pos, Color(f.color), 2.6, 9)
	if float(f.hp) < old_hp - 25.0 and _near_player(f.pos, 14.0):
		f.flash = 1.0
		var strong := old_hp - float(f.hp) >= 75.0
		BattleFx.hit(self, f.pos + Vector3.UP * (1.2 + float(f.height)), Color("#ffb45a"), -f.facing, 1.0 if strong else 0.5)
		var source = _nearest_enemy(f, 3.5)
		if source != null and String(source.move) != "":
			Signature.hit(self, source, f.pos + Vector3.UP * (1.2 + float(f.height)), -f.facing, 1.0 if strong else 0.5)
		_sfx("hit_heavy" if strong else "hit", f.pos)
		if int(profile.data.dmg) > 0:
			_spawn_popup(f.pos + Vector3.UP * float(f.height), "%d" % int(old_hp - float(f.hp)), Color("#ffd24a") if strong else Color("#fff3d0"), 1.0 if strong else 0.7)
		if bool(f.is_player):
			if source != null:
				_mark_hurt(source.pos)
			punch = maxf(punch, 0.8 if strong else 0.4)

# ---- Zielerfassung

func _valid_lock(f) -> bool:
	return f is Dictionary and not bool(f.eliminated) and not bool(f.downed) and int(f.team) != int(player.team) and _flat_dist(f.pos, player.pos) < LOCK_RANGE + 3.0

func lock_target() -> Variant:
	if not lock_on or player.is_empty() or bool(player.eliminated):
		return null
	var current = _fighter_by_id(lock_id)
	if _valid_lock(current):
		return current
	var next = _nearest_enemy(player, LOCK_RANGE)
	lock_id = int(next.id) if next != null else -1
	return next

func _toggle_lock() -> void:
	lock_on = not lock_on
	lock_id = -1
	_notice("ZIELERFASSUNG AN" if lock_on else "ZIELERFASSUNG AUS")

func _cycle_lock() -> void:
	lock_on = true
	var options: Array = []
	for f in fighters:
		if _valid_lock(f):
			options.append(f)
	if options.is_empty():
		return
	options.sort_custom(func(a, b): return _flat_dist(a.pos, player.pos) < _flat_dist(b.pos, player.pos))
	var index := -1
	for i in range(options.size()):
		if int(options[i].id) == lock_id:
			index = i
	lock_id = int(options[(index + 1) % options.size()].id)

# Bevorzugtes Ziel: beim Spieler das erfasste, sonst der nächste Gegner
func _aim_target(f: Dictionary, max_dist: float) -> Variant:
	if bool(f.is_player):
		var locked = lock_target()
		if locked != null and _flat_dist(f.pos, locked.pos) < max_dist:
			return locked
	return _nearest_enemy(f, max_dist)

func _show_cutin(sub_title: String, color: Color, who := "") -> void:
	cutin_title = (player_char if who == "" else who).to_upper()
	cutin_sub = sub_title.to_upper()
	cutin_color = color
	cutin_timer = 1.25
	if speedlines != null:
		speedlines.material.set_shader_parameter("line_color", color.lightened(0.5))

func _burst(pos: Vector3, color: Color, count := 12, speed := 6.0, lifetime := 0.42) -> void:
	Fx.burst(self, pos, color, count, speed, lifetime)

func _spawn_popup(pos: Vector3, text: String, tint: Color, size := 1.0) -> void:
	if not _near_player(pos, 18.0):
		return
	var label := Label3D.new()
	label.text = text
	label.font = POPUP_FONT
	label.font_size = 80
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.pixel_size = 0.0042 * size
	label.modulate = tint
	label.outline_size = 20
	label.outline_modulate = Color("#121624")
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	add_child(label)
	# seitlich neben die Figur, damit der Kampf frei bleibt (randf: Bot-Zufall unberührt)
	var aside := Vector3.ZERO
	if camera != null and camera.is_inside_tree():
		aside = camera.global_transform.basis.x * (0.75 if randf() < 0.5 else -0.75)
	var base_y := 1.75 + float(pos.y) + randf_range(0.0, 0.35)
	label.position = Vector3(float(pos.x) + aside.x, base_y, float(pos.z) + aside.z)
	popups.append({"node": label, "life": 0.7, "height": 0.0, "base": base_y})

func _add_feed(text: String, tint: Color) -> void:
	feed.append([text, 6.0, tint])
	if feed.size() > 6:
		feed.pop_front()

func _rigged_anim_info(f: Dictionary, moving: bool) -> Array:
	var move_name := String(f.move)
	if bool(f.downed) or float(f.floor_time) > 0.14:
		return ["down", "Lie_Idle", 1.0]
	if float(f.scene_time) > 0.0:
		return ["clip:Awaken" if String(f.scene_phase) == "awaken" else "clip:Ult", "Cheer", 1.0]
	if match_over and int(f.team) == winner_team and not bool(f.flung):
		return ["clip:Win", "Cheer", 1.0]
	if bool(f.flung) or (bool(f.eliminated) and float(f.ko_time) > 0.0):
		return ["launched", "Hit_A", 1.0]
	if move_name != "":
		var clip := "Unarmed_Melee_Attack_Punch_A"
		match move_name:
			"Jab": clip = "Unarmed_Melee_Attack_Punch_A"
			"Cross": clip = "Unarmed_Melee_Attack_Punch_B"
			"Heavy": clip = "2H_Melee_Attack_Chop"
			"Launcher": clip = "2H_Melee_Attack_Spin"
			"Weapon Light": clip = "1H_Melee_Attack_Slice_Horizontal"
			"Weapon Heavy": clip = "2H_Melee_Attack_Chop"
			"Weapon Break": clip = "2H_Melee_Attack_Spin"
			"Sign Throw": clip = "Throw"
			"Dash", "Homing": clip = "Dodge_Forward"
			"Roundhouse", "Vanish Strike": clip = "Unarmed_Melee_Attack_Kick"
			"Smash": clip = "2H_Melee_Attack_Chop"
			"Relay Strike": clip = "Unarmed_Melee_Attack_Punch_B"
			"Slipstream": clip = "Unarmed_Melee_Attack_Punch_A"
			"Volt Upper": clip = "Unarmed_Melee_Attack_Kick"
			"Corner Rush": clip = "1H_Melee_Attack_Slice_Horizontal"
			"Chain Snare": clip = "1H_Ranged_Shoot"
			"Concrete Embrace": clip = "Throw"
			"Anchor Drop": clip = "2H_Melee_Attack_Chop"
			"Rising Heel": clip = "Unarmed_Melee_Attack_Kick"
			"Comet Step": clip = "Unarmed_Melee_Attack_Kick"
			"Orbit Break": clip = "2H_Melee_Attack_Spin"
			"False Start": clip = "Dodge_Backward"
			"Rubberneck": clip = "Dodge_Backward"
			"Wrong Way": clip = "Unarmed_Melee_Attack_Kick"
			"Palm Reversal": clip = "Block"
			"Fault Line": clip = "Unarmed_Melee_Attack_Kick"
			"Bodyguard": clip = "Block"
			"Redline Finish": clip = "2H_Melee_Attack_Spin"
			"Iron Cathedral": clip = "Throw"
			"Falling Constellation": clip = "2H_Melee_Attack_Spin"
			"Broken Panel": clip = "Unarmed_Melee_Attack_Punch_B"
			"Silent Frame": clip = "Unarmed_Melee_Attack_Punch_B"
		return ["move:" + move_name, clip, 1.25]
	if bool(f.blocking):
		return ["block", "Blocking", 1.0]
	if float(f.stagger) > 0.0:
		return ["hit", "Hit_A", 1.5]
	if bool(f.charging):
		return ["charge", "Blocking", 1.0]
	if moving:
		return ["run", "Running_A", 1.15]
	# Kampfhaltung, sobald ein Gegner in der Nähe ist
	if _nearest_enemy(f, 7.5) != null:
		return ["stance", "Unarmed_Idle", 1.0]
	return ["idle", "Unarmed_Idle", 1.0]

func _update_visuals(delta: float) -> void:
	anim_time += delta
	punch = maxf(0.0, punch - delta * 4.5)
	impact_frame = maxf(0.0, impact_frame - delta * 24.0)
	glitch_level = maxf(0.0, glitch_level - delta * 2.6)
	var paused := cinematic_timer > 0.0
	var scene_on := paused and not cine.is_empty()
	if speedlines != null:
		var speed_intensity := punch * 0.8 + (0.55 if paused and (not scene_on or cine.phase == "awaken") else 0.0)
		if not player.is_empty() and String(player.move) in ["Dash", "Homing"]:
			speed_intensity += 0.6
		speedlines.material.set_shader_parameter("intensity", clampf(speed_intensity, 0.0, 1.0))
		if cutin_timer <= 0.0:
			speedlines.material.set_shader_parameter("line_color", Color.WHITE)
	for f in fighters:
		var rig: Node3D = f.node
		if scene_on and bool(rig.get_meta("vroid", false)) and _pose_scene(f, rig, delta):
			continue
		if bool(f.eliminated):
			_animate_ko(f, rig, delta)
			continue
		rig.visible = true
		var target_pos := Vector3(float(f.pos.x), float(f.height), float(f.pos.z))
		var moved := 0.0
		if delta > 0.0:
			moved = _flat_dist(rig.position, target_pos)
			if moved > 0.002 and f.move == "":
				f.walk = float(f.walk) + moved * 6.0
			rig.position = rig.position.lerp(target_pos, minf(1.0, delta * (30.0 if bool(f.flung) or f.move != "" else 18.0)))
		else:
			rig.position = target_pos
		var yaw := atan2(float(f.facing.x), float(f.facing.z))
		rig.rotation.y = lerp_angle(rig.rotation.y, yaw, minf(1.0, delta * 22.0)) if delta > 0.0 else yaw
		var walking: bool = f.move == "" and not f.downed and not bool(f.flung) and moved > 0.012 and f.wish.length() > 0.05
		if net_mode == "client":
			walking = f.move == "" and not f.downed and not bool(f.flung) and moved > 0.012
		var hit_pose: bool = String(f.move) != "" and not bool(f.downed)
		_update_fighter_fx(f, rig, delta)
		if bool(rig.get_meta("vroid", false)):
			_lean_rig(f, rig, delta)
			var v_anim := _rigged_anim_info(f, walking)
			var timing := {"frozen": (float(f.freeze) > 0.0 and float(f.scene_time) <= 0.0) or (paused and net_mode == "" and not bool(f.is_player))}
			if String(f.move) != "":
				var md := _move_data(f, String(f.move))
				timing["startup"] = float(int(md[0]) + 1) / 60.0
				timing["total"] = float(int(md[0]) + int(md[1]) + int(md[2])) / 60.0
				timing["progress"] = float(f.frame) / float(maxi(int(md[0]) + int(md[1]), 1))
			var state := String(v_anim[0])
			if paused and bool(f.is_player):
				state = "charge"
			VroidChar.animate(rig, state, anim_time + float(f.id) * 0.37, int(f.frame), timing)
		elif bool(rig.get_meta("rigged", false)):
			rig.rotation.x = 0.0
			rig.rotation.z = 0.0
			var anim_info := _rigged_anim_info(f, walking)
			Rigged.play(rig, String(anim_info[0]), String(anim_info[1]), float(anim_info[2]))
		else:
			rig.rotation.x = -1.15 if f.downed else 0.0
			rig.rotation.z = sin(float(f.walk)) * 0.035 if walking else 0.0
			var swing := sin(float(f.walk)) * 0.55 if walking else 0.0
			var left_leg: Node3D = rig.find_child("LeftLeg", true, false)
			var right_leg: Node3D = rig.find_child("RightLeg", true, false)
			if left_leg != null:
				left_leg.rotation.x = swing if f.move == "" else -0.35
			if right_leg != null:
				right_leg.rotation.x = -swing if f.move == "" else 0.35
			var left_arm: Node3D = rig.find_child("LeftArm", true, false)
			var right_arm: Node3D = rig.find_child("RightArm", true, false)
			if left_arm != null:
				left_arm.rotation.x = 0.25 if hit_pose else -swing * 0.9
			if right_arm != null:
				right_arm.rotation.x = (-0.95 if int(f.frame) >= 4 else -0.25) if hit_pose else swing * 0.9
			var head_node: Node3D = rig.find_child("Head", true, false)
			if head_node != null and not bool(f.downed):
				head_node.rotation.x = 0.06 * sin(elapsed * 2.0 + float(f.id)) + (0.12 if hit_pose else 0.0)
				head_node.rotation.z = -swing * 0.16
			var glove: Node3D = rig.find_child("RightGlove", true, false)
			if glove != null:
				glove.position.z = 0.78 if hit_pose and int(f.frame) >= 5 else 0.30
		var foot: Node3D = rig.find_child("FootRing", true, false)
		if foot != null:
			var od_active: bool = float(f.od_ticks) > 0.0
			if foot.material_override is ShaderMaterial:
				foot.material_override.set_shader_parameter("pulse", 1.9 if od_active else 0.6)
			var ring_scale := (1.08 + 0.05 * sin(elapsed * 9.0 + float(f.id))) if od_active else 1.0
			foot.scale = Vector3(ring_scale, ring_scale, 1.0)
		var grounded: bool = float(f.height) < 0.3 and not bool(f.downed) and float(f.floor_time) <= 0.14
		foot.visible = grounded
		var blob: Node3D = rig.get_node_or_null("BlobShadow")
		if blob != null:
			blob.visible = grounded
		f.weapon_node.visible = String(f.weapon) != ""
	# Bounty-Markierung
	var bounty_fighter = null
	for f in fighters:
		if bool(f.bounty) and not f.eliminated:
			bounty_fighter = f
			break
	bounty_ring.visible = bounty_fighter != null
	if bounty_fighter != null:
		bounty_ring.position = Vector3(float(bounty_fighter.pos.x), 0.12, float(bounty_fighter.pos.z))
		var pulse := 0.85 + 0.15 * sin(elapsed * 6.0)
		bounty_ring.scale = Vector3(pulse, 1.0, pulse)
	# Schwebende, rotierende Buff-Kristalle
	var pod_i := 0
	for pod_key in pods.keys():
		var pod: Dictionary = pods[pod_key]
		if bool(pod.available) and pod.has("visual"):
			var vis: Node3D = pod.visual
			if is_instance_valid(vis):
				vis.rotation.y = vis.rotation.y + delta * 1.7 + 0.0001
				vis.position.y = 0.98 + sin(elapsed * 2.3 + float(pod_i) * 1.9) * 0.12
		pod_i += 1
	for light_entry in arena_lights:
		var lnode: OmniLight3D = light_entry.node
		if is_instance_valid(lnode):
			var lf := 0.86 + 0.10 * sin(elapsed * 7.0 + float(light_entry.phase)) + 0.05 * sin(elapsed * 15.0 + float(light_entry.phase) * 1.7)
			lnode.light_energy = float(light_entry.base) * lf
	# Storm-Ring
	storm_ring.position = Vector3(0.0, 6.0, 0.0)
	storm_ring.scale = Vector3(storm_radius, 1.0, storm_radius)
	storm_ring.material_override.set_shader_parameter("strength", clampf(0.3 + (START_RADIUS - storm_radius) * 0.12, 0.3, 1.0))
	_update_arena()
	# Comic-Schriftzüge bei harten Treffern
	var alive_popups: Array = []
	for entry in popups:
		var tag: Label3D = entry.node
		entry.life = float(entry.life) - delta
		if float(entry.life) <= 0.0 or not is_instance_valid(tag):
			if is_instance_valid(tag):
				tag.queue_free()
			continue
		entry.height = float(entry.height) + delta * 1.5
		tag.position.y = float(entry.base) + float(entry.height)
		var tint: Color = tag.modulate
		tint.a = clampf(float(entry.life) / 0.28, 0.0, 1.0)
		tag.modulate = tint
		var pop_scale := 1.0 + maxf(0.0, float(entry.life) - 0.58) * 9.0
		tag.scale = Vector3.ONE * pop_scale
		alive_popups.append(entry)
	popups = alive_popups
	_update_camera(delta)
	_update_screen_fx(delta)

# Gras weicht Kämpfern aus, der Himmel verfinstert sich mit jeder Sturmphase
func _update_arena() -> void:
	var pushers: Array = []
	for f in fighters:
		if not bool(f.eliminated):
			pushers.append(Vector4(float(f.pos.x), float(f.height), float(f.pos.z), clampf(1.0 - float(f.height) * 0.8, 0.0, 1.0)))
	arena.set_pushers(pushers)
	arena.set_tension(0.0 if match_over else float(storm_phase) / float(STORM_PHASES.size() - 1))

# Körperneigung: liegend, im Flug nach hinten gekippt, beim Sprint vorgebeugt
func _lean_rig(f: Dictionary, rig: Node3D, delta: float) -> void:
	var lean := 0.0
	if bool(f.downed) or float(f.floor_time) > 0.14:
		lean = -1.5
		rig.position.y = maxf(rig.position.y, 0.14)
	elif bool(f.flung):
		lean = -1.15 if float(f.vy) < 2.0 or f.kb.length() > 6.0 else -0.55
	rig.rotation.x = lerp_angle(rig.rotation.x, lean, minf(1.0, delta * 16.0)) if delta > 0.0 else lean
	rig.rotation.z = 0.0

# Besiegte fliegen noch ein Stück, schlagen auf und lösen sich in Energie auf (rein optisch).
func _animate_ko(f: Dictionary, rig: Node3D, delta: float) -> void:
	if float(f.ko_time) <= 0.0:
		rig.visible = false
		return
	f.ko_time = float(f.ko_time) - delta
	var aura: Node3D = f.aura
	BattleFx.set_aura(aura, 0.0, delta)
	if float(f.ko_time) <= 0.0:
		rig.visible = false
		if _near_player(rig.position, 20.0):
			BattleFx.vanish(self, rig.position, Color(f.color))
		return
	var in_air := rig.position.y > 0.14 or float(f.vy) > 0.0
	if in_air:
		f.vy = float(f.vy) - GRAVITY * 0.8 * delta
	rig.position += (f.kb + Vector3.UP * (float(f.vy) if in_air else 0.0)) * delta
	f.kb = f.kb * exp(-delta * (1.4 if in_air else 5.0))
	if f.kb.length() > 5.0:
		_break_scenery(rig.position, f.kb)
	if in_air and rig.position.y <= 0.14:
		f.vy = 0.0
		if _near_player(rig.position, 16.0):
			BattleFx.dust(self, rig.position, 9, 1.0, 2.8, 0.7)
	rig.position.y = maxf(rig.position.y, 0.14)
	rig.rotation.x = lerp_angle(rig.rotation.x, -1.5, minf(1.0, delta * 9.0))
	if bool(rig.get_meta("vroid", false)):
		VroidChar.animate(rig, "launched" if in_air else "down", anim_time + float(f.id) * 0.37, 0)

func _break_scenery(at: Vector3, velocity: Vector3) -> void:
	if arena.strike(at, velocity) and _near_player(at, 16.0):
		BattleFx.dust(self, at, 8, 0.9, 3.0, 0.7)
		_impact(at, 0.35, false)
		_sfx("break", at)

# Aura, Kampfspuren, Trefferblitz, Nachbilder und Staubspuren je Kämpfer
# Schritte und Landung, aus dem zurückgelegten Weg (gilt so auch für Mitspieler im Netz)
func _ground_sounds(f: Dictionary) -> void:
	var was: Vector3 = f.get("step_at", f.pos)
	var air: bool = float(f.height) > 0.15
	if bool(f.get("step_air", false)) and not air and not bool(f.eliminated) and _near_player(f.pos, 12.0):
		_sfx("land", f.pos)
	f.step_air = air
	f.step_at = f.pos
	if air or bool(f.downed) or bool(f.eliminated) or String(f.move) != "":
		return
	var way := _flat_dist(was, f.pos)
	if way > 1.0:      # versetzt, nicht gelaufen
		return
	f.step_way = float(f.get("step_way", 0.0)) + way
	if float(f.step_way) > 1.7:
		f.step_way = 0.0
		if _near_player(f.pos, 9.0):
			var sound := "step_" + String(arena.surface(float(f.pos.x), float(f.pos.z)))
			_sfx(sound, f.pos)

func _update_fighter_fx(f: Dictionary, rig: Node3D, delta: float) -> void:
	f.flash = maxf(0.0, float(f.flash) - delta * 9.0)
	if cinematic_timer <= 0.0:
		Signature.update(self, f)
		_ground_sounds(f)
	var od_active: bool = float(f.od_ticks) > 0.0
	var spending: bool = not f.spec.is_empty() and String(f.move) != ""
	var level := 0.0
	if bool(f.charging) or (cinematic_timer > 0.0 and (int(f.id) == int(cine.who) if not cine.is_empty() else bool(f.is_player))):
		level = 1.0
		if not cine.is_empty() and cine.phase == "ult":      # in der Szene zählen Figur und Effekte, nicht die Aura
			level = 0.22
	elif od_active:
		level = 0.72
	elif spending or String(f.move) == "Homing":
		level = 0.5
	var close_up := cinematic_timer > 0.0
	BattleFx.set_aura(f.aura, level, delta, 1.15 if od_active else 1.0, 0.2 if close_up else 1.0)
	var energy := float(f.aura.get_meta("level")) * (0.04 if close_up else 0.45)
	# Nahaufnahme: niemand steht zwischen Kamera und Hauptfigur
	if close_up and cine.is_empty() and not bool(f.is_player) and camera != null and _flat_dist(f.pos, camera.position) < 2.6:
		rig.visible = false
	var wear := clampf((780.0 - float(f.hp)) / 650.0, 0.0, 1.0)
	# Shader-Werte nur bei Änderung schreiben (12 Kämpfer × 13 Materialien)
	var look := Vector4(snappedf(energy, 0.02), snappedf(wear, 0.02), snappedf(float(f.flash), 0.05), 0.82 if close_up else 1.0)
	if look != f.look:
		f.look = look
		for mat in rig.get_meta("hero_mats", []):
			mat.set_shader_parameter("energy", look.x)
			mat.set_shader_parameter("wear", look.y)
			mat.set_shader_parameter("hit_flash", look.z)
			mat.set_shader_parameter("brightness", look.w)
	# Teamkante: eigenes Team Cyan, Gegner Rot; in Nahaufnahmen zählt das Gesicht, nicht die Farbe
	if bool(rig.get_meta("vroid", false)) and not player.is_empty():
		var own: bool = int(f.team) == int(player.team)
		var edge := 0.0
		if not close_up and not (match_over and int(f.team) == winner_team):
			edge = 0.4 if bool(f.is_player) else 0.75
			if bool(f.downed):
				edge *= 0.5
		VroidChar.set_team_edge(rig, own, edge)
	# Wer durch Zaun oder Laternen geschleudert wird, zerlegt sie
	if delta > 0.0 and bool(f.flung) and float(f.height) < 1.6 and f.kb.length() > 5.0:
		_break_scenery(f.pos + Vector3.UP * float(f.height), f.kb)
	# Spuren bei hohem Tempo
	f.trail = float(f.trail) - delta
	if float(f.trail) > 0.0 or not _near_player(f.pos, 16.0) or delta <= 0.0:
		return
	if String(f.move) in ["Dash", "Homing"] and int(f.frame) < 14:
		f.trail = 0.05
		BattleFx.afterimage(self, rig, BattleFx.energy_color(Color(f.color)), 0.24)
	elif bool(f.flung) and f.kb.length() > 9.0:
		f.trail = 0.06
		BattleFx.dust(self, rig.position + Vector3.UP * 0.3, 2, 0.55, 0.8, 0.5)
	elif float(f.height) <= 0.0 and f.kb.length() > 5.0:
		f.trail = 0.05
		BattleFx.dust(self, rig.position, 3, 0.6, 1.4, 0.55)
	elif bool(f.charging):
		f.trail = 0.28
		BattleFx.dust(self, rig.position, 4, 0.8, 3.0, 0.6)
		BattleFx.rocks(self, rig.position, 3, 3.5)

# ---------------------------------------------------------------- Kamera

func _update_camera(delta: float) -> void:
	if camera == null:
		return
	cam_free_timer = maxf(0.0, cam_free_timer - delta)
	var subject = player
	if bool(player.eliminated) and float(player.ko_time) <= 0.0:
		subject = null
		for f in fighters:
			if f.team == player.team and not f.eliminated:
				subject = f
				break
		if subject == null:
			return
	var body: Vector3 = subject.node.position
	var focus_pos := Vector3(body.x, 0.0, body.z)
	# Ultimate-Szene: Kameraplan des Kämpfers abfahren
	if cinematic_timer > 0.0 and not cine.is_empty():
		var shot: Array = Signature.shot_at(cine.scene, cinematic_total - cinematic_timer)
		var base := _scene_basis()
		var jolt := (impact * impact * 0.10 + punch * 0.035)
		var shaken := Vector3(sin(anim_time * 83.0), cos(anim_time * 71.0), sin(anim_time * 59.0)) * jolt
		camera.h_offset = 0.0
		camera.v_offset = 0.0
		camera.position = cine.origin + base * Vector3(shot[0]) + shaken
		camera.fov = float(shot[2]) - punch * 5.0
		cam_look = cine.origin + base * Vector3(shot[1]) + shaken * 0.5
		camera.look_at(cam_look, Vector3.UP)
		camera.rotate_object_local(Vector3.BACK, float(shot[3]))
		camera.set_meta("cut", true)
		if face_light == null:
			face_light = OmniLight3D.new()
			face_light.light_color = Color("#fff1e6")
			face_light.light_energy = 1.0
			face_light.omni_range = 9.0
			face_light.omni_attenuation = 0.6
			face_light.light_volumetric_fog_energy = 0.0
			add_child(face_light)
		face_light.visible = String(cine.get("phase", "")) == "ult"      # beim Aktivieren reicht das Tageslicht
		face_light.position = camera.position + Vector3.UP * 0.3
		return
	if face_light != null:
		face_light.visible = false
	# Siegerpose: Kamera kreist langsam vor dem Gewinner
	if match_over and winner_team == int(player.team) and not bool(player.eliminated) and not bool(player.downed):
		var around: Vector3 = Vector3(player.facing).rotated(Vector3.UP, -0.55 + win_time * 0.09)
		camera.position = focus_pos + around * lerpf(4.2, 3.1, smoothstep(0.0, 2.5, win_time)) + Vector3.UP * 1.0
		camera.fov = 46.0
		cam_look = focus_pos + Vector3.UP * 0.82
		camera.look_at(cam_look, Vector3.UP)
		return
	# Nahaufnahme von schräg vorn unten (Overdrive / Finisher)
	if cinematic_timer > 0.0:
		var u := 1.0 - cinematic_timer / maxf(cinematic_total, 0.01)
		var front: Vector3 = subject.facing.rotated(Vector3.UP, 0.55 - u * 0.35)
		camera.position = focus_pos + front * lerpf(3.0, 1.95, smoothstep(0.0, 1.0, u)) + Vector3.UP * (0.75 + body.y)
		camera.fov = 46.0
		cam_look = focus_pos + Vector3.UP * (1.22 + body.y)
		camera.look_at(cam_look, Vector3.UP)
		camera.rotate_object_local(Vector3.BACK, 0.10 - u * 0.06)
		camera.set_meta("cut", true)
		return
	var cut: bool = camera.has_meta("cut")      # harter Schnitt zurück ins Spiel
	if cut:
		camera.remove_meta("cut")
	var zoom := cam_distance / 6.6
	var foe = lock_target() if subject == player else null
	var desired: Vector3
	var look_target: Vector3
	var fov := 52.0
	if foe != null:
		# Duell-Kamera: tief hinter der Schulter, beide Kämpfer im Bild
		var foe_body: Vector3 = foe.node.position
		var gap := _flat_dist(focus_pos, foe_body)
		if cam_free_timer <= 0.0 and gap > 0.9:
			var behind := (-_flat_dir(focus_pos, foe_body)).rotated(Vector3.UP, 0.44)
			var turn := clampf(delta * (2.6 if String(player.move) == "" else 1.5), 0.0, 1.0)
			var angle := camera_heading.signed_angle_to(behind, Vector3.UP)
			camera_heading = camera_heading.rotated(Vector3.UP, angle * (1.0 if cut else turn)).normalized()
		var dist := (3.5 + clampf(gap, 0.0, 9.0) * 0.36) * zoom
		var high := maxf(body.y, foe_body.y)
		var mid := Vector3(lerpf(focus_pos.x, foe_body.x, 0.42), 0.0, lerpf(focus_pos.z, foe_body.z, 0.42))
		desired = focus_pos.lerp(mid, 0.35) + camera_heading * dist + Vector3.UP * (1.45 * zoom + 0.10 * gap + high * 0.35)
		look_target = mid + Vector3.UP * (1.0 + high * 0.55)
		fov = 54.0
	else:
		var forward := Vector3(-camera_heading.x, 0.0, -camera_heading.z).normalized()
		var side := forward.cross(Vector3.UP).normalized()
		desired = focus_pos + camera_heading * cam_distance * 0.86 + Vector3.UP * (cam_distance * 0.34 + body.y * 0.5) + side * 0.8
		look_target = focus_pos + forward * (cam_distance * 0.28) + Vector3.UP * (1.2 + body.y * 0.5) + side * 0.3
	if delta > 0.0 and not cut:
		camera.position = camera.position.lerp(desired, clampf(delta * 7.5, 0.0, 1.0))
		cam_look = cam_look.lerp(look_target, clampf(delta * 9.0, 0.0, 1.0))
	else:
		camera.position = desired
		cam_look = look_target
	camera.look_at(cam_look, Vector3.UP)
	if impact > 0.01:
		var shake := impact * impact * 0.16
		camera.h_offset = sin(anim_time * 83.0) * shake
		camera.v_offset = cos(anim_time * 71.0) * shake
	else:
		camera.h_offset = 0.0
		camera.v_offset = 0.0
	var rushing: bool = String(player.move) in ["Dash", "Homing"]
	var target_fov := fov - punch * 7.0 + (9.0 if rushing else 0.0)
	camera.fov = lerpf(camera.fov, target_fov, clampf(delta * 11.0, 0.0, 1.0)) if delta > 0.0 and not cut else target_fov

func _update_screen_fx(_delta: float) -> void:
	if screen_fx == null or player.is_empty():
		return
	var center := Vector2(0.5, 0.5)
	if punch > 0.05 and camera.is_inside_tree() and not camera.is_position_behind(flash_at):
		center = camera.unproject_position(flash_at) / get_viewport().get_visible_rect().size
	var rushing: bool = String(player.move) in ["Dash", "Homing"]
	screen_fx.set_shader_parameter("center", center.clamp(Vector2(0.1, 0.1), Vector2(0.9, 0.9)))
	screen_fx.set_shader_parameter("blur", clampf(maxf((punch - 0.35) * 1.1, 0.55 if rushing else 0.0), 0.0, 1.0))
	screen_fx.set_shader_parameter("fringe", clampf(punch - 0.3, 0.0, 1.0))
	screen_fx.set_shader_parameter("impact_frame", clampf(impact_frame, 0.0, 1.0))
	screen_fx.set_shader_parameter("glitch", clampf(glitch_level, 0.0, 1.0))
	screen_fx.set_shader_parameter("tint", cine.color if not cine.is_empty() else BattleFx.energy_color(Color(player.color)))
	var mood := 0.0
	if cinematic_timer > 0.0:
		mood = 0.25 if not cine.is_empty() and cine.phase == "ult" else 0.9
	elif float(player.od_ticks) > 0.0 and not bool(player.eliminated):
		mood = 0.5
	elif bool(player.charging):
		mood = 0.3
	var now := float(screen_fx.get_meta("mood", 0.0))
	now = move_toward(now, mood, 0.06)
	screen_fx.set_meta("mood", now)
	screen_fx.set_shader_parameter("tint_amount", now)
