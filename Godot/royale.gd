extends Node3D

# NEON BREAKERS – Battle Royale „Kurogane Junction“ (12 Kämpfer, Solo / Duos / Trios)
# Vereinfachter, eigenständiger Modus auf Basis der GDD-Regeln:
# Glitch-Storm, Team-Wiederbelebung (durch Schaden beschleunigt),
# Loot-Waffen, Map-Buffs, Blutrausch, Bounty-Jackpot, Umwelt-K.O. (Storm).

const Roster = preload("res://roster.gd")
const TOON = preload("res://toon.gdshader")
const RoyaleHUD = preload("res://royale_hud.gd")
const ProfileScript = preload("res://profile.gd")
const Fx = preload("res://fx.gd")
const Rigged = preload("res://rigged_character.gd")
const VroidChar = preload("res://vroid_character.gd")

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
var flash: Node3D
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
# Anime-Präsentation
var speedlines: ColorRect = null
var cutin_title := ""
var cutin_sub := ""
var cutin_color := Color.WHITE
var cutin_timer := 0.0
var last_od_ticks := 0.0
var arena_crystals: Array = []
var arena_flames: Array = []
var arena_lights: Array = []
var nature_cache: Dictionary = {}
var slowmo_timer := 0.0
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
	audio = get_node_or_null("/root/Audio")
	if audio != null:
		audio.start_music()
	if showcase:
		_setup_showcase()
		return
	Fx.add_environment(self)
	build_arena()
	build_loot()
	flash = Node3D.new()
	add_child(flash)
	for index in range(8):
		var angle := TAU * index / 8.0
		var spark := box(flash, Vector3(cos(angle), sin(angle), 0.1) * 0.42, Vector3(0.4, 0.045, 0.045), Color("#ffd577"))
		spark.rotation.z = angle
		spark.material_override = Fx.toon_material(Color("#ffe08a"), 1.6, 0.0)
	var ring := TorusMesh.new()
	ring.inner_radius = 0.76
	ring.outer_radius = 0.86
	ring.rings = 24
	ring.ring_segments = 8
	bounty_ring = solid(self, ring, Vector3.ZERO, Color("#ffca65"))
	bounty_ring.material_override = Fx.toon_material(Color("#ffca65"), 1.2, 0.2)
	bounty_ring.visible = false
	var storm_shape := TorusMesh.new()
	storm_shape.inner_radius = 0.985
	storm_shape.outer_radius = 1.0
	storm_shape.rings = 64
	storm_ring = solid(self, storm_shape, Vector3.UP * 0.05, Color("#f24592"))
	storm_ring.material_override = Fx.toon_material(Color("#f24592"), 1.25, 0.3)
	camera = Camera3D.new()
	add_child(camera)
	camera.fov = 50.0
	camera.make_current()
	var overlay := CanvasLayer.new()
	add_child(overlay)
	Fx.add_vignette(overlay, 0.58)
	speedlines = Fx.add_speedlines(overlay)
	hud.royale = self
	overlay.add_child(hud)
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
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
	if net_mode == "client":
		mode_select.disabled = true
		char_select.disabled = true
		restart_btn.disabled = true
	start_match()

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
			KEY_TAB:
				menu_bar.visible = not menu_bar.visible
			KEY_ESCAPE:
				_leave_net()
				get_tree().change_scene_to_file("res://menu.tscn")
				return
		if cmd != "":
			net_pending_cmds.append(cmd)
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
		KEY_TAB: menu_bar.visible = not menu_bar.visible
		KEY_R: start_match()
		KEY_ESCAPE:
			_leave_net()
			get_tree().change_scene_to_file("res://menu.tscn")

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
	var orbit := float(Input.is_physical_key_pressed(KEY_RIGHT)) - float(Input.is_physical_key_pressed(KEY_LEFT))
	if orbit != 0.0:
		camera_heading = camera_heading.rotated(Vector3.UP, -orbit * delta * 2.4).normalized()
	var direction := _camera_relative(axes)
	tick(direction, delta, Input.is_physical_key_pressed(KEY_L))

# ---------------------------------------------------------------- Hero-Spotlight (Hauptmenü)
# Baut nur die Arena + Kamera + Licht. Der Kämpfer wird über
# set_showcase_character() ausgetauscht und in _process im Idle animiert.

func _setup_showcase() -> void:
	var env_node := Fx.add_environment(self)
	if env_node != null and env_node.environment != null:
		var env := env_node.environment
		env.fog_density = 0.0046
		env.volumetric_fog_density = 0.0040
		env.tonemap_exposure = 0.86
		env.ambient_light_energy = 0.40
	build_arena()
	camera = Camera3D.new()
	camera.name = "ShowcaseCamera"
	add_child(camera)
	camera.fov = 30.0
	camera.make_current()
	# Leichte Tiefenunschärfe für den Hintergrund (Tempel/Bäume)
	var attrs := CameraAttributesPractical.new()
	attrs.dof_blur_far_enabled = true
	attrs.dof_blur_far_distance = 6.8
	attrs.dof_blur_far_transition = 9.0
	attrs.dof_blur_amount = 0.05
	camera.attributes = attrs
	camera.position = Vector3(1.90, 1.20, 4.25)
	camera.look_at(Vector3(-1.00, 0.88, 0.0), Vector3.UP)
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
	# Helle Texturen (z. B. Kais Hoodie) im Spotlight leicht dimmen/entsättigen,
	# damit im warmen Key-Licht nichts ausbrennt.
	for node in showcase_node.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = node
		for s in range(mi.get_surface_override_material_count()):
			var mat = mi.get_surface_override_material(s)
			if mat is ShaderMaterial:
				mat.set_shader_parameter("brightness", 0.64)
				mat.set_shader_parameter("saturation", 0.84)
				mat.set_shader_parameter("rim_strength", 0.8)
				mat.set_shader_parameter("rim_color", tint.lightened(0.25))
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
	# Arena-Leben (Kristalle, Flammen, Laternen) weiterlaufen lassen
	for crystal in arena_crystals:
		var cnode: Node3D = crystal.node
		if is_instance_valid(cnode):
			cnode.position.y = float(crystal.base_y) + sin(elapsed * 1.9 + float(crystal.phase)) * 0.22
			cnode.rotation.y = cnode.rotation.y + delta * 0.9
	for flame_entry in arena_flames:
		var fnode: Node3D = flame_entry.node
		if is_instance_valid(fnode):
			var flicker := 1.0 + 0.14 * sin(elapsed * 9.0 + float(flame_entry.phase)) + 0.06 * sin(elapsed * 17.0 + float(flame_entry.phase) * 2.0)
			fnode.scale = Vector3(1.0, flicker, 1.0)
			fnode.position.y = float(flame_entry.base_y) + (flicker - 1.0) * 0.35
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
	var slot := net_next_slot
	while slot < 12 and (used.has(slot) or (slot == 0 and not net_dedicated)):
		slot += 1
	if slot >= 12:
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
		net.push_snapshot.rpc(_encode_snapshot())

func _on_net_peer_left(peer_id: int) -> void:
	var slot: int = int(net_peer_slots.get(peer_id, -1))
	if slot >= 0:
		net_peer_slots.erase(peer_id)
		net_controlled.erase(slot)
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
	remote_inputs[slot] = {"dir": dir, "block": bool(payload.get("block", false))}
	var cmds: Array = payload.get("cmds", [])
	if not cmds.is_empty():
		for f in fighters:
			if int(f.id) == slot and not bool(f.eliminated) and not bool(f.downed):
				f.buffer = String(cmds[cmds.size() - 1])
				f.buffer_ticks = 8
				break

func _on_net_snapshot(snapshot: Array) -> void:
	if net_mode == "client":
		if not net_first_snapshot_logged:
			net_first_snapshot_logged = true
			print("NET: Erster Snapshot empfangen (%d Kämpfer, Tick %d)" % [int(snapshot[17].size()) if snapshot.size() > 17 else 0, int(snapshot[0]) if snapshot.size() > 0 else 0])
		_apply_snapshot(snapshot)

func _on_net_slot_assigned(fighter_id: int) -> void:
	if net_mode == "client" and fighter_id >= 0 and fighter_id < fighters.size():
		player = fighters[fighter_id]
		player_char = String(player.char)
		print("NET: Client steuert Slot %d (%s)" % [fighter_id, String(player.label)])
		_notice("ONLINE — DU STEUERST %s (SLOT %d)" % [String(player.label), fighter_id + 1])

func _on_net_server_closed() -> void:
	if net_mode == "client":
		net_mode = ""
		get_tree().change_scene_to_file("res://menu.tscn")

func _on_net_connection_failed() -> void:
	if net_mode == "client":
		net_mode = ""
		get_tree().change_scene_to_file("res://menu.tscn")

func _net_client_frame(delta: float) -> void:
	var axes := Vector2(
		float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A)),
		float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W))
	).normalized()
	var orbit := float(Input.is_physical_key_pressed(KEY_RIGHT)) - float(Input.is_physical_key_pressed(KEY_LEFT))
	if orbit != 0.0:
		camera_heading = camera_heading.rotated(Vector3.UP, -orbit * delta * 2.4).normalized()
	var direction := _camera_relative(axes)
	if net != null and net.is_connected_to_host():
		var payload := {"dir": [direction.x, direction.z], "block": Input.is_physical_key_pressed(KEY_L), "cmds": net_pending_cmds}
		net_pending_cmds = []
		net.send_input.rpc_id(1, payload)
	impact = maxf(0.0, impact - delta * 5.5)
	if cutin_timer > 0.0:
		cutin_timer = maxf(0.0, cutin_timer - delta)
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
	sim_tick = int(snap[0])
	elapsed = float(snap[1])
	mode = int(snap[2]) as Mode
	storm_phase = int(snap[3])
	storm_clock = float(snap[4])
	storm_radius = float(snap[5])
	match_over = bool(snap[6])
	winner_team = int(snap[7])
	player_place = int(snap[8])
	notice = String(snap[9])
	notice_timer = float(snap[10])
	player_combo = int(snap[11])
	player_combo_timer = float(snap[12])
	impact = float(snap[13])
	flash_at = Vector3(float(snap[14]), float(snap[15]), float(snap[16]))
	var fdata: Array = snap[17]
	for i in range(mini(fdata.size(), fighters.size())):
		var d: Array = fdata[i]
		if d.size() < 51:
			continue
		var f: Dictionary = fighters[i]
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
	last_rewards = snap[21].duplicate() if snap[21] is Dictionary else {}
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
		# Client zeigt nur den vom Host bestätigten Zustand, ohne eigene Simulation.
		# Treffer-Feedback-Blitz läuft lokal über impact/flash_at aus dem Snapshot.

# ---------------------------------------------------------------- Aufbau

# PBR-Material aus den Poly-Haven-Sets in res://art/pbr/ (wood / stone).
# triplanar = true nutzt Weltkoordinaten (für Kisten, Pfosten, Stufen, Felsen).
func pbr_material(kind: String, uv_scale := Vector3.ONE, triplanar := false, tint := Color.WHITE, rough_mult := 1.0, normal_scale := 1.0) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	if kind == "wood":
		mat.albedo_texture = load("res://art/pbr/wood/japanese_wooden_wall_diff_2k.jpg")
		mat.normal_texture = load("res://art/pbr/wood/japanese_wooden_wall_nor_gl_2k.png")
		mat.roughness_texture = load("res://art/pbr/wood/japanese_wooden_wall_rough_2k.png")
	else:
		mat.albedo_texture = load("res://art/pbr/stone/stone_tiles_diff_2k.jpg")
		mat.normal_texture = load("res://art/pbr/stone/stone_tiles_nor_gl_2k.png")
		mat.roughness_texture = load("res://art/pbr/stone/stone_tiles_rough_2k.png")
	mat.albedo_color = tint
	mat.normal_enabled = true
	mat.normal_scale = normal_scale
	mat.roughness = rough_mult
	mat.metallic = 0.0
	mat.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
	mat.uv1_scale = uv_scale
	if triplanar:
		mat.uv1_triplanar = true
		mat.uv1_world_triplanar = true
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return mat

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

func neon_box(at: Vector3, size: Vector3, color: Color, emission := 1.15) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	var shape := BoxMesh.new()
	shape.size = size
	part.mesh = shape
	part.material_override = Fx.toon_material(color, emission, 0.2)
	add_child(part)
	part.position = at
	return part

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

func ring_disc(radius: float, height: float, y: float, color: Color) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 48
	return solid(self, mesh, Vector3(0, y, 0), color)

func _nature_cache(name: String) -> PackedScene:
	if not nature_cache.has(name):
		var path := "res://models/nature/%s.gltf" % name
		nature_cache[name] = load(path) if ResourceLoader.exists(path) else null
	return nature_cache[name]

func _nature_bounds(inst: Node3D) -> Array:
	var min_y := 1e9
	var max_y := -1e9
	for mi in inst.find_children("*", "MeshInstance3D", true, false):
		var node: MeshInstance3D = mi
		if node.mesh == null:
			continue
		var xf := Transform3D.IDENTITY
		var cur: Node = node
		while cur != inst and cur is Node3D:
			xf = (cur as Node3D).transform * xf
			cur = cur.get_parent()
		var gb: AABB = xf * node.mesh.get_aabb()
		min_y = minf(min_y, gb.position.y)
		max_y = maxf(max_y, gb.position.y + gb.size.y)
	if min_y > max_y:
		return [0.0, 1.0]
	return [min_y, max_y]

func _place_nature(name: String, at: Vector3, target_height: float, rot_y: float) -> Node3D:
	var packed := _nature_cache(name)
	if packed == null:
		return null
	var inst: Node3D = packed.instantiate()
	add_child(inst)
	var b := _nature_bounds(inst)
	var raw_h: float = maxf(float(b[1]) - float(b[0]), 0.05)
	var factor := target_height / raw_h
	inst.scale = Vector3.ONE * factor
	inst.position = at + Vector3(0.0, -float(b[0]) * factor, 0.0)
	inst.rotation.y = rot_y
	return inst

func make_tree(at: Vector3, s: float, variant: int) -> void:
	# Echte stilisierte Bäume aus dem Quaternius "Ultimate Stylized Nature"-Pack (CC0):
	# Maple (rot/orange) und Birch (grün), Höhe ~ 5,6 * s.
	var maples := ["MapleTree_1", "MapleTree_2", "MapleTree_3", "MapleTree_4", "MapleTree_5"]
	var birches := ["BirchTree_1", "BirchTree_2", "BirchTree_3", "BirchTree_4", "BirchTree_5"]
	var name: String = birches[variant % birches.size()]
	if variant % 2 == 1:
		name = maples[variant % maples.size()]
	elif variant % 5 == 0:
		name = maples[(variant + 2) % maples.size()]
	_place_nature(name, at, 5.6 * s, float(variant) * 1.37)

func make_rock(at: Vector3, s: float, variant: int) -> void:
	# Kantige Felsen aus 5-seitigen Säulen/Prismen
	for k in range(2):
		var cm := CylinderMesh.new()
		cm.top_radius = (0.36 - float(k) * 0.12) * s
		cm.bottom_radius = (0.68 - float(k) * 0.1) * s
		cm.height = (1.15 - float(k) * 0.3) * s
		cm.radial_segments = 5
		cm.rings = 1
		var rock := solid(self, cm, at + Vector3((float(k) - 0.5) * 0.55 * s, (0.55 - float(k) * 0.14) * s, (float(k) - 0.5) * 0.25 * s), Color("#6f7480") if (variant + k) % 2 == 0 else Color("#5d6270"))
		rock.rotation = Vector3(0.16 * float(variant + k), float(variant) * 1.3 + float(k), 0.12 * float(k))
	if variant % 3 == 0:
		var moss := CylinderMesh.new()
		moss.top_radius = 0.0
		moss.bottom_radius = 0.42 * s
		moss.height = 0.28 * s
		moss.radial_segments = 5
		solid(self, moss, at + Vector3(0.08 * s, 1.12 * s, -0.05 * s), Color("#3e8a52"))

func make_bush(at: Vector3, s: float, variant: int) -> void:
	var names := ["Bush", "Bush_Flowers", "Bush_Large", "Bush_Large_Flowers", "Bush_Small", "Bush_Small_Flowers"]
	_place_nature(names[variant % names.size()], at, 1.5 * s, float(variant) * 1.9)

func make_ring_fence() -> void:
	# Holzpflöcke mit Seilen rund um die Kampfbühne (wie im Referenzbild)
	var post_col := Color("#7a5236")
	var post_dark := Color("#5a3a26")
	var rope_col := Color("#c9a06a")
	var n := 16
	var radius := 7.02
	var wood_pbr = get_meta("pbr_wood", null)
	for i in range(n):
		var a := TAU * float(i) / float(n)
		var px := cos(a) * radius
		var pz := sin(a) * radius
		var post := box(self, Vector3(px, 0.52, pz), Vector3(0.15, 1.04, 0.15), post_col)
		if wood_pbr != null:
			post.material_override = wood_pbr
		box(self, Vector3(px, 0.16, pz), Vector3(0.22, 0.14, 0.22), post_dark)
		box(self, Vector3(px, 1.08, pz), Vector3(0.22, 0.07, 0.22), post_dark)
		box(self, Vector3(px, 1.14, pz), Vector3(0.12, 0.06, 0.12), Color("#d9b26a"))
	# Seile zwischen den Pfosten
	for i in range(n):
		var a0 := TAU * float(i) / float(n)
		var a1 := TAU * float(i + 1) / float(n)
		var mid := (a0 + a1) * 0.5
		var chord := 2.0 * radius * sin(PI / float(n)) * 1.02
		var mr := radius * cos(PI / float(n))
		for h in [0.84, 0.58]:
			var rope := box(self, Vector3(cos(mid) * mr, float(h), sin(mid) * mr), Vector3(chord, 0.035, 0.035), rope_col)
			rope.rotation.y = -mid - PI / 2.0
			rope.material_override = Fx.toon_material(rope_col, 0.0, 0.2, Color("#ffe0a8"), false)

func make_stage_steps() -> void:
	# Flache Steinstufen auf der Südseite der Bühne
	var cols := [Color("#8a8792"), Color("#7b7884"), Color("#98949c")]
	for row in range(3):
		var radius := 7.42 + float(row) * 0.46
		var h := 0.16 - float(row) * 0.045
		var blocks := 9
		for i in range(blocks):
			var a := 0.95 + (2.19 - 0.95) * (float(i) + 0.5) / float(blocks)
			var w := radius * 1.24 / float(blocks) * 1.02
			var step := box(self, Vector3(cos(a) * radius, h * 0.5, sin(a) * radius), Vector3(w, h, 0.46), cols[(i + row) % 3])
			step.rotation.y = -a - PI / 2.0
			var stone_pbr = get_meta("pbr_stone", null)
			if stone_pbr != null:
				step.material_override = stone_pbr

func make_stone_path() -> void:
	# Gepflasterter Weg aus Steinplatten (PBR) vom Ring Richtung Torii im Norden
	var stone_pbr = get_meta("pbr_stone", null)
	var z := -6.95
	var i := 0
	while z > -23.4:
		var w := 2.15 + 0.16 * sin(float(i) * 1.7)
		var slab := box(self, Vector3(0.16 * sin(float(i) * 0.9), 0.032, z), Vector3(w, 0.07, 0.78), Color("#8a8792"))
		slab.rotation.y = 0.035 * sin(float(i) * 1.3)
		if stone_pbr != null:
			slab.material_override = stone_pbr
		z -= 0.87
		i += 1
	# Zwei kurze Steinplatten-Stichwege zu den Laternenpfählen neben dem Torii
	for side in [-1.0, 1.0]:
		for k in range(3):
			var pad := box(self, Vector3(side * (3.2 + float(k) * 0.95), 0.03, -21.6 - float(k) * 0.5), Vector3(0.86, 0.065, 0.66), Color("#8a8792"))
			pad.rotation.y = side * 0.16
			if stone_pbr != null:
				pad.material_override = stone_pbr

func make_mountains() -> void:
	# Weiche, organische Gebirgs-Silhouette (überlappende Felsmassive statt spitzer Pyramiden)
	var cols := [Color("#2a2f58"), Color("#333a68"), Color("#3b3f74"), Color("#2d2a56")]
	for i in range(14):
		var a := TAU * float(i) / 14.0 + 0.13
		var r := 68.0 + float((i * 7) % 5) * 4.5
		var h := 15.0 + float((i * 11) % 7) * 3.2
		var rad := 12.0 + float((i * 5) % 4) * 3.0
		var col: Color = cols[i % cols.size()]
		var base := Vector3(cos(a) * r, 0.0, sin(a) * r)
		var peak := SphereMesh.new()
		peak.radius = rad
		peak.height = h * 1.7
		peak.radial_segments = 12
		peak.rings = 6
		var m := solid(self, peak, base + Vector3(0, h * 0.42, 0), col)
		m.scale = Vector3(1.0, 1.0, 0.82)
		m.rotation = Vector3(0.07 * float(i % 3), float(i) * 0.7, 0.05 * float(i % 2))
		m.material_override = Fx.toon_material(col, 0.08, 0.22, Color("#ff9e8a"), false)
		# zweiter, niedrigerer Nebengipfel
		var side := SphereMesh.new()
		side.radius = rad * 0.72
		side.height = h * 1.15
		side.radial_segments = 10
		side.rings = 5
		var ang := float(i) * 1.3
		var m2 := solid(self, side, base + Vector3(cos(ang) * rad * 0.85, h * 0.3, sin(ang) * rad * 0.62), col.lightened(0.06))
		m2.scale = Vector3(1.0, 1.0, 0.85)
		m2.material_override = Fx.toon_material(col.lightened(0.06), 0.08, 0.22, Color("#ff9e8a"), false)
		# weiche Schneehaube
		var cap := SphereMesh.new()
		cap.radius = rad * 0.42
		cap.height = h * 0.5
		cap.radial_segments = 10
		cap.rings = 5
		var sc := solid(self, cap, base + Vector3(0, h * 1.0, 0), Color("#e8d9ee"))
		sc.scale = Vector3(1.0, 0.9, 0.85)
		sc.material_override = Fx.toon_material(Color("#e8d9ee"), 0.18, 0.35, Color("#ffb4a0"), false)

func make_lantern(at: Vector3) -> void:
	box(self, at + Vector3(0, 0.22, 0), Vector3(0.8, 0.44, 0.8), Color("#5c5f6b"))
	box(self, at + Vector3(0, 1.15, 0), Vector3(0.32, 1.5, 0.32), Color("#6d707c"))
	box(self, at + Vector3(0, 2.02, 0), Vector3(0.66, 0.2, 0.66), Color("#525562"))
	var lamp_box := box(self, at + Vector3(0, 2.5, 0), Vector3(0.62, 0.72, 0.62), Color("#ffd88a"))
	lamp_box.material_override = Fx.toon_material(Color("#ffd98a"), 1.7, 0.2, Color("#ffca65"), false)
	for side in [Vector3(0.34, 0, 0), Vector3(-0.34, 0, 0), Vector3(0, 0, 0.34), Vector3(0, 0, -0.34)]:
		var bar := box(self, at + Vector3(0, 2.5, 0) + side * 1.05, Vector3(0.08 if side.x != 0.0 else 0.68, 0.76, 0.08 if side.z != 0.0 else 0.68), Color("#3d3f49"))
		bar.position = at + Vector3(0, 2.5, 0) + side
	var roof := CylinderMesh.new()
	roof.top_radius = 0.0
	roof.bottom_radius = 0.72
	roof.height = 0.42
	roof.radial_segments = 4
	var cap := solid(self, roof, at + Vector3(0, 3.02, 0), Color("#4a4d59"))
	cap.rotation.y = PI / 4.0
	var finial := box(self, at + Vector3(0, 3.32, 0), Vector3(0.16, 0.26, 0.16), Color("#ffca65"))
	finial.material_override = Fx.toon_material(Color("#ffca65"), 1.2, 0.2)
	glow_sprite(at + Vector3(0, 2.5, 0), Color(1.0, 0.78, 0.42, 0.55), 2.6)
	var light := OmniLight3D.new()
	light.light_color = Color("#ffcf8a")
	light.light_energy = 2.2
	light.omni_range = 7.5
	light.omni_attenuation = 1.4
	light.shadow_enabled = false
	add_child(light)
	light.position = at + Vector3(0, 2.55, 0)
	arena_lights.append({"node": light, "base": 2.2, "phase": at.x * 0.7 + at.z * 0.3})

func make_torii(at: Vector3) -> void:
	var red := Color("#a12a40")
	var dark := Color("#74202f")
	for side in [-1.0, 1.0]:
		var pillar := CylinderMesh.new()
		pillar.top_radius = 0.34
		pillar.bottom_radius = 0.42
		pillar.height = 7.6
		pillar.radial_segments = 10
		solid(self, pillar, at + Vector3(side * 5.4, 3.8, 0), red)
		box(self, at + Vector3(side * 5.4, 0.35, 0), Vector3(1.1, 0.7, 1.1), Color("#2b2d36"))
	box(self, at + Vector3(0, 7.9, 0), Vector3(14.2, 0.62, 0.95), red)
	box(self, at + Vector3(0, 8.32, 0), Vector3(15.4, 0.34, 1.25), dark)
	box(self, at + Vector3(0, 6.65, 0), Vector3(11.6, 0.46, 0.7), red)
	var emblem := box(self, at + Vector3(0, 7.3, 0.42), Vector3(0.95, 0.85, 0.16), Color("#ffd98a"))
	emblem.material_override = Fx.toon_material(Color("#ffd98a"), 0.85, 0.2, Color("#ffca65"), false)
	glow_sprite(at + Vector3(0, 7.3, 0.6), Color(1.0, 0.82, 0.5, 0.22), 2.2)
	neon_box(at + Vector3(0, 7.9, 0.55), Vector3(9.6, 0.12, 0.1), Color("#ffca65"), 0.4)
	for side in [-1.0, 1.0]:
		neon_box(at + Vector3(side * 5.4, 4.8, 0.45), Vector3(0.16, 3.4, 0.1), Color("#ffca65"), 0.28)

func make_torii_lamp(at: Vector3) -> void:
	# Kleine hölzerne Laternenpfähle neben dem Torii (warmes, dezentes Licht)
	box(self, at + Vector3(0, 0.16, 0), Vector3(0.5, 0.32, 0.5), Color("#3a3c46"))
	box(self, at + Vector3(0, 0.95, 0), Vector3(0.16, 1.4, 0.16), Color("#4a3226"))
	box(self, at + Vector3(0, 1.68, 0), Vector3(0.52, 0.12, 0.52), Color("#2e2018"))
	var lamp := box(self, at + Vector3(0, 1.95, 0), Vector3(0.34, 0.42, 0.34), Color("#ffd48a"))
	lamp.material_override = Fx.toon_material(Color("#ffd48a"), 1.05, 0.05, Color("#ffca65"), false)
	for side in [Vector3(0.19, 0, 0), Vector3(-0.19, 0, 0), Vector3(0, 0, 0.19), Vector3(0, 0, -0.19)]:
		box(self, at + Vector3(0, 1.95, 0) + side * 1.05, Vector3(0.045 if side.x != 0.0 else 0.4, 0.46, 0.045 if side.z != 0.0 else 0.4), Color("#2b1d15"))
	var roof := CylinderMesh.new()
	roof.top_radius = 0.0
	roof.bottom_radius = 0.44
	roof.height = 0.26
	roof.radial_segments = 4
	var rp := solid(self, roof, at + Vector3(0, 2.3, 0), Color("#2e3f47"))
	rp.rotation.y = PI / 4.0
	glow_sprite(at + Vector3(0, 1.95, 0), Color(1.0, 0.76, 0.42, 0.35), 1.7)
	var light := OmniLight3D.new()
	light.light_color = Color("#ffc887")
	light.light_energy = 1.35
	light.omni_range = 6.5
	light.omni_attenuation = 1.5
	light.shadow_enabled = false
	add_child(light)
	light.position = at + Vector3(0, 2.0, 0)
	arena_lights.append({"node": light, "base": 1.35, "phase": at.x * 0.9 + 0.4})

func make_temple(at: Vector3) -> void:
	# Neo-Dojo: Steinsockel, rote Säulen, dunkle geschwungene Dächer, warme Fenster
	var roof_col := Color("#1f3a45")
	var roof_edge := Color("#2b5360")
	var red := Color("#93253a")
	var wall := Color("#8d7d6c")
	box(self, at + Vector3(0, 0.45, 0), Vector3(19.0, 0.9, 10.0), Color("#55525c"))
	box(self, at + Vector3(0, 1.0, 0), Vector3(17.6, 0.35, 8.8), Color("#6e6a74"))
	# Hauptgeschoss
	box(self, at + Vector3(0, 2.6, -0.6), Vector3(13.4, 3.0, 6.4), wall)
	for i in range(6):
		var px := -6.0 + float(i) * 2.4
		box(self, at + Vector3(px, 2.5, 2.65), Vector3(0.5, 3.2, 0.5), red)
		box(self, at + Vector3(px, 4.15, 2.65), Vector3(0.7, 0.25, 0.7), Color("#ffca65"))
	# Warme Fenster
	for i in range(3):
		var wx := -4.2 + float(i) * 4.2
		var win := box(self, at + Vector3(wx, 2.45, 2.66), Vector3(2.0, 1.55, 0.08), Color("#e8b96e"))
		win.material_override = Fx.toon_material(Color("#e6b468"), 0.55, 0.0, Color("#ffca65"), false)
	# Großes Dach (Pyramidenstumpf, 4-seitig)
	var roof := CylinderMesh.new()
	roof.top_radius = 5.2
	roof.bottom_radius = 10.8
	roof.height = 2.3
	roof.radial_segments = 4
	var roof_part := solid(self, roof, at + Vector3(0, 5.7, -0.4), roof_col)
	roof_part.rotation.y = PI / 4.0
	roof_part.scale = Vector3(1.0, 1.0, 0.62)
	var roof2 := CylinderMesh.new()
	roof2.top_radius = 0.6
	roof2.bottom_radius = 5.6
	roof2.height = 1.5
	roof2.radial_segments = 4
	var roof_part2 := solid(self, roof2, at + Vector3(0, 7.45, -0.4), roof_edge)
	roof_part2.rotation.y = PI / 4.0
	roof_part2.scale = Vector3(1.0, 1.0, 0.62)
	box(self, at + Vector3(0, 7.55, 2.9), Vector3(11.0, 0.28, 0.5), roof_col)
	box(self, at + Vector3(0, 8.35, -0.4), Vector3(1.8, 0.44, 1.8), Color("#c9964e"))
	neon_box(at + Vector3(0, 8.7, -0.4), Vector3(0.4, 0.7, 0.4), Color("#ffca65"), 0.6)
	for side in [-1.0, 1.0]:
		neon_box(at + Vector3(side * 5.2, 6.05, 3.1), Vector3(1.4, 0.16, 0.14), Color("#ff668a"), 0.45)
	# Seitliche kleine Schreine
	for side in [-1.0, 1.0]:
		box(self, at + Vector3(side * 9.2, 1.2, 1.5), Vector3(2.2, 2.4, 2.2), Color("#7a6a66"))
		var r2 := CylinderMesh.new()
		r2.top_radius = 0.2
		r2.bottom_radius = 1.9
		r2.height = 0.9
		r2.radial_segments = 4
		var cap := solid(self, r2, at + Vector3(side * 9.2, 2.85, 1.5), roof_col)
		cap.rotation.y = PI / 4.0
		glow_sprite(at + Vector3(side * 9.2, 2.1, 2.4), Color(1.0, 0.72, 0.45, 0.20), 1.3)
	glow_sprite(at + Vector3(0, 3.1, 2.8), Color(1.0, 0.78, 0.5, 0.14), 3.2)
	# Dezente warme Schrein-Lichter an den Fenstern
	for i in range(3):
		var lx := -4.2 + float(i) * 4.2
		var lamp := OmniLight3D.new()
		lamp.light_color = Color("#ffbf80")
		lamp.light_energy = 0.9
		lamp.omni_range = 6.0
		lamp.omni_attenuation = 1.6
		lamp.shadow_enabled = false
		add_child(lamp)
		lamp.position = at + Vector3(lx, 2.5, 3.6)
		arena_lights.append({"node": lamp, "base": 0.9, "phase": float(i) * 1.7})

func make_floating_island(at: Vector3, s: float, variant: int) -> void:
	# Schwebende Insel: Grasschicht + Felsenkegel nach unten + Baum + Leuchtpunkt
	var top := CylinderMesh.new()
	top.top_radius = 2.3 * s
	top.bottom_radius = 2.0 * s
	top.height = 0.7 * s
	top.radial_segments = 12
	solid(self, top, at, Color("#3f9a58"))
	var rock := CylinderMesh.new()
	rock.top_radius = 1.9 * s
	rock.bottom_radius = 0.25 * s
	rock.height = 3.6 * s
	rock.radial_segments = 8
	rock.rings = 3
	solid(self, rock, at + Vector3(0, -2.0 * s, 0), Color("#5d6270") if variant % 2 == 0 else Color("#4f5462"))
	make_tree(at + Vector3(0.1 * s, 0.3 * s, -0.1 * s), 0.72 * s, variant + 1)
	var glow := glow_sprite(at + Vector3(1.2 * s, 0.8 * s, 0.8 * s), Color(0.6, 1.0, 0.85, 0.5), 1.6 * s)
	if glow != null:
		pass

func build_arena() -> void:
	arena_crystals = []
	arena_flames = []
	arena_lights = []
	# --- Dunkler Waldboden außerhalb der Textur
	ring_disc(90.0, 0.4, -0.24, Color("#132318"))
	# --- Waldboden (Textur: Gras, Lichtung, Steinring, Blumen, glühende Adern)
	var ground_quad := PlaneMesh.new()
	ground_quad.size = Vector2(60.0, 60.0)
	var ground_mat := StandardMaterial3D.new()
	ground_mat.albedo_texture = load("res://art/arena/forest_albedo.png")
	ground_mat.roughness = 0.95
	ground_mat.metallic = 0.0
	ground_mat.emission_enabled = true
	ground_mat.emission = Color(0, 0, 0)
	ground_mat.emission_operator = BaseMaterial3D.EMISSION_OP_ADD
	ground_mat.emission_energy_multiplier = 0.6
	ground_mat.emission_texture = load("res://art/arena/forest_emission.png")
	ground_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var ground := MeshInstance3D.new()
	ground.mesh = ground_quad
	ground.material_override = ground_mat
	ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ground)
	ground.position = Vector3(0, 0.0, 0)
	# --- PBR-Kampfring (Holz + Stein aus Poly Haven, 2K-Albedo/Normal/Roughness + Runen-Emission)
	var stone_pbr := pbr_material("stone", Vector3(0.46, 0.46, 0.46), true, Color(0.92, 0.9, 0.92), 1.0, 1.15)
	var stone_pbr_flat := pbr_material("stone", Vector3(1.0, 1.0, 1.0), false, Color(0.9, 0.88, 0.9), 1.0, 1.1)
	var wood_pbr := pbr_material("wood", Vector3(0.62, 0.62, 0.62), true, Color(1.5, 1.2, 0.92), 1.0, 1.1)
	var ring_quad := PlaneMesh.new()
	ring_quad.size = Vector2(12.6, 12.6)
	var ring_mat := StandardMaterial3D.new()
	ring_mat.albedo_texture = load("res://art/arena/ring_pbr_albedo.png")
	ring_mat.normal_enabled = true
	ring_mat.normal_texture = load("res://art/arena/ring_pbr_normal.png")
	ring_mat.normal_scale = 1.15
	ring_mat.roughness_texture = load("res://art/arena/ring_pbr_rough.png")
	ring_mat.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
	ring_mat.roughness = 1.0
	ring_mat.metallic = 0.0
	ring_mat.uv1_scale = Vector3(1.0, 1.0, 1.0)
	ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ring_mat.emission_enabled = true
	ring_mat.emission = Color(0, 0, 0)
	ring_mat.emission_operator = BaseMaterial3D.EMISSION_OP_ADD
	ring_mat.emission_energy_multiplier = 0.85
	ring_mat.emission_texture = load("res://art/arena/ring_emission.png")
	ring_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var ring_plane := MeshInstance3D.new()
	ring_plane.mesh = ring_quad
	ring_plane.material_override = ring_mat
	ring_plane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ring_plane)
	ring_plane.position = Vector3(0, 0.012, 0)
	for i in range(28):
		var a := TAU * float(i) / 28.0
		var stone_col: Color = [Color("#8e8a94"), Color("#7c7984"), Color("#9a959b"), Color("#74717c")][i % 4]
		var curb := box(self, Vector3(cos(a) * 6.42, 0.045, sin(a) * 6.42), Vector3(1.34, 0.09, 0.5), stone_col)
		curb.rotation.y = -a - PI / 2.0
		curb.material_override = stone_pbr
		if i % 5 == 0:
			var moss := box(self, Vector3(cos(a) * 6.3, 0.1, sin(a) * 6.3), Vector3(0.5, 0.04, 0.18), Color("#5f9f6b"))
			moss.rotation.y = -a - PI / 2.0
	# Stein-Material für andere Arena-Bauteile (Stufen, Grenzsteine) merken
	set_meta("pbr_stone", stone_pbr)
	set_meta("pbr_stone_flat", stone_pbr_flat)
	set_meta("pbr_wood", wood_pbr)
	# Seilzaun & Steinstufen um die Bühne, Steinweg zum Torii
	make_ring_fence()
	make_stage_steps()
	make_stone_path()
	# Zarter Lichtschimmer über der Lichtung
	glow_sprite(Vector3(0, 0.25, 0), Color(0.45, 0.95, 0.75, 0.08), 20.0)
	# --- Grenzsteine um die Kampfzone (Radius ~20.75), Lücke im Norden für das Tor
	for i in range(18):
		var ra := TAU * float(i) / 18.0 + 0.12
		if absf(wrapf(ra - (-PI / 2.0), -PI, PI)) < 0.26:
			continue
		var rx := cos(ra) * 20.75
		var rz := sin(ra) * 20.75
		var sz := 0.55 + float(i % 3) * 0.28
		var stone := CylinderMesh.new()
		stone.top_radius = sz * 0.62
		stone.bottom_radius = sz
		stone.height = sz * 1.8
		stone.radial_segments = 5
		stone.rings = 1
		var rock := solid(self, stone, Vector3(rx, sz * 0.82, rz), Color("#6e7480") if i % 2 == 0 else Color("#5d6370"))
		rock.rotation = Vector3(0.12 * float(i % 3), ra * 2.0 + float(i), 0.1 * float(i % 2))
		rock.scale = Vector3(1.0, 1.0, 0.85)
		rock.material_override = stone_pbr
		if i % 3 == 0:
			var glow_mesh := SphereMesh.new()
			glow_mesh.radius = 0.12
			glow_mesh.height = 0.24
			glow_mesh.radial_segments = 6
			glow_mesh.rings = 3
			var gm := solid(self, glow_mesh, Vector3(rx, sz * 1.82, rz), Color("#69f6db"))
			gm.material_override = Fx.toon_material(Color("#69f6db"), 1.1, 0.2, Color("#69f6db"), false)
	# --- Erster Baumkranz rund um die Arena
	for i in range(26):
		var ta := TAU * float(i) / 26.0 + 0.07
		var gap := absf(wrapf(ta - (-PI / 2.0), -PI, PI))
		var rad := 23.2 + float((i * 7) % 5) * 1.4
		if gap < 0.52:
			rad += 8.5
		make_tree(Vector3(cos(ta) * rad, 0, sin(ta) * rad), 1.05 + float((i * 5) % 4) * 0.16, i)
	# --- Zweiter, dichter Baumkranz weiter außen
	for i in range(22):
		var ta2 := TAU * float(i) / 22.0 + 0.2
		var rad2 := 31.0 + float((i * 9) % 5) * 2.2
		make_tree(Vector3(cos(ta2) * rad2, 0, sin(ta2) * rad2), 1.5 + float((i * 3) % 3) * 0.3, i + 3)
	# --- Dritter, ferner Waldkranz fuer Tiefe
	for i in range(26):
		var ta3 := TAU * float(i) / 26.0 + 0.11
		var rad3 := 44.0 + float((i * 7) % 5) * 3.2
		make_tree(Vector3(cos(ta3) * rad3, 0, sin(ta3) * rad3), 1.9 + float((i * 5) % 4) * 0.35, i + 5)
	# --- Tempel, Torii & Riesen-Sakura im Norden (Neo-Dojō)
	make_temple(Vector3(0, 0, -34.5))
	make_torii(Vector3(0, 0, -24.8))
	make_torii_lamp(Vector3(-7.4, 0, -23.9))
	make_torii_lamp(Vector3(7.4, 0, -23.9))
	make_tree(Vector3(-16.8, 0, -31.0), 2.3, 1)
	make_tree(Vector3(16.8, 0, -32.0), 2.1, 4)
	# --- Ferne Gebirgs-Silhouette + Hintergrund-Torii
	make_mountains()
	make_torii(Vector3(-27.0, 0, -42.0))
	make_torii(Vector3(27.0, 0, -42.0))
	# --- Steinlaternen am Rand
	for i in range(6):
		var la := TAU * float(i) / 6.0 + PI / 6.0
		make_lantern(Vector3(cos(la) * 22.4, 0, sin(la) * 22.4))
	# --- Felsen, Büsche am Rand (außerhalb der Kampfzone, dichter)
	for i in range(36):
		var ba := TAU * float(i) / 36.0 + 0.15
		var br := 21.3 + float((i * 5) % 5) * 0.85
		if absf(wrapf(ba - (-PI / 2.0), -PI, PI)) < 0.24:
			continue
		var bp := Vector3(cos(ba) * br, 0, sin(ba) * br)
		if i % 3 == 0:
			make_rock(bp, 1.0 + float(i % 4) * 0.28, i)
			if i % 6 == 0:
				make_rock(bp + Vector3(0.95, 0, 0.4), 0.7, i + 1)
		elif i % 3 == 1:
			make_bush(bp, 1.05 + float(i % 3) * 0.25, i)
		else:
			make_bush(bp + Vector3(0.75, 0, 0.4), 0.9, i + 1)
			make_rock(bp + Vector3(-0.85, 0, -0.3), 0.65, i + 2)
	# --- Gras, Blumen & Unterholz (Quaternius Ultimate Stylized Nature, CC0)
	var grass_names := ["Grass_Large", "Grass_Large_Extruded", "Grass_Small"]
	for i in range(150):
		var ga := TAU * float(i * 37 % 150) / 150.0 * 2.0 + float(i) * 0.61
		var gr := 6.2 + float((i * 7) % 15) * 0.95
		_place_nature(grass_names[i % 3], Vector3(cos(ga) * gr, 0, sin(ga) * gr), 0.42 + float(i % 4) * 0.09, float(i) * 1.7)
	var flower_names := ["Flower_1_Clump", "Flower_2_Clump", "Flower_3_Clump", "Flower_4_Clump", "Flower_5_Clump"]
	for i in range(38):
		var fa := TAU * float(i) / 38.0 + float(i) * 0.37
		var fr := 6.8 + float((i * 5) % 12) * 1.1
		_place_nature(flower_names[i % 5], Vector3(cos(fa) * fr, 0, sin(fa) * fr), 0.52 + float(i % 3) * 0.1, float(i) * 2.1)
	# dichteres Gras & Blumen am äußeren Ring
	for i in range(110):
		var go := TAU * float(i * 53 % 110) / 110.0 * 2.0 + float(i) * 0.47
		var gro := 15.5 + float((i * 11) % 9) * 0.55
		_place_nature(grass_names[(i + 1) % 3], Vector3(cos(go) * gro, 0, sin(go) * gro), 0.55 + float(i % 4) * 0.12, float(i) * 1.3)
	for i in range(22):
		var fo := TAU * float(i) / 22.0 + float(i) * 0.61
		var fro := 16.2 + float((i * 7) % 7) * 0.55
		_place_nature(flower_names[(i + 2) % 5], Vector3(cos(fo) * fro, 0, sin(fo) * fro), 0.6 + float(i % 3) * 0.12, float(i) * 1.9)
	# --- Kleiner Teich außerhalb der Arena (Osten)
	var pond := CylinderMesh.new()
	pond.top_radius = 4.6
	pond.bottom_radius = 4.9
	pond.height = 0.08
	pond.radial_segments = 28
	var pond_part := solid(self, pond, Vector3(28.0, 0.02, 6.0), Color("#2f8fa8"))
	pond_part.material_override = Fx.toon_material(Color("#2f8fa8"), 0.55, 0.3, Color("#9ff4ff"), false)
	for i in range(5):
		var pa := float(i) * 1.3
		var lily := CylinderMesh.new()
		lily.top_radius = 0.45
		lily.bottom_radius = 0.45
		lily.height = 0.03
		lily.radial_segments = 10
		solid(self, lily, Vector3(28.0 + cos(pa) * 1.9, 0.09, 6.0 + sin(pa) * 1.6), Color("#4fae6a"))
		if i % 2 == 0:
			var bloom_s := SphereMesh.new()
			bloom_s.radius = 0.16
			bloom_s.height = 0.22
			bloom_s.radial_segments = 6
			bloom_s.rings = 3
			var bloom := solid(self, bloom_s, Vector3(28.0 + cos(pa) * 1.9, 0.2, 6.0 + sin(pa) * 1.6), Color("#ffb0d0"))
			bloom.material_override = Fx.toon_material(Color("#ffb0d0"), 0.8, 0.2)
	# --- Glühende Magiekristalle am Waldrand (Neon-Akzente)
	var crystal_colors := [Color("#69f6db"), Color("#ffca65"), Color("#ff668a"), Color("#c78bff")]
	for i in range(6):
		var ca := TAU * float(i) / 6.0 + 0.5
		var cr := 22.6
		var cn := Node3D.new()
		add_child(cn)
		cn.position = Vector3(cos(ca) * cr, 0.55, sin(ca) * cr)
		var gem := BoxMesh.new()
		gem.size = Vector3(0.34, 0.8, 0.34)
		var gpart := MeshInstance3D.new()
		gpart.mesh = gem
		var gcol2: Color = crystal_colors[i % crystal_colors.size()]
		gpart.material_override = Fx.toon_material(gcol2, 1.35, 0.2, gcol2.lightened(0.3))
		gpart.rotation = Vector3(0.4, 0.7, 0.35)
		cn.add_child(gpart)
		arena_crystals.append({"node": cn, "base_y": 0.55, "phase": float(i) * 0.9, "color": gcol2})
		glow_sprite(Vector3(cos(ca) * cr, 0.85, sin(ca) * cr), Color(gcol2.r, gcol2.g, gcol2.b, 0.35), 2.2)
	# --- Glühwürmchen + Pollen
	Fx.ambient_motes(self, Color("#d8ff9a"), 44, 8.0, 18.0)
	Fx.ambient_motes(self, Color("#ffb7d8"), 26, 10.0, 16.0)
	# --- Fallende Kirschblüten (GPUParticles3D)
	var petals := GPUParticles3D.new()
	petals.name = "SakuraPetals"
	petals.amount = 90
	petals.lifetime = 9.0
	petals.preprocess = 6.0
	petals.visibility_aabb = AABB(Vector3(-24, -3, -24), Vector3(48, 16, 48))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(19.0, 4.5, 19.0)
	pm.direction = Vector3(0.25, -1.0, 0.15)
	pm.spread = 25.0
	pm.initial_velocity_min = 0.35
	pm.initial_velocity_max = 0.85
	pm.gravity = Vector3(0.15, -0.25, 0.05)
	pm.angular_velocity_min = -70.0
	pm.angular_velocity_max = 70.0
	pm.scale_min = 0.5
	pm.scale_max = 1.0
	petals.process_material = pm
	var petal_mesh := BoxMesh.new()
	petal_mesh.size = Vector3(0.16, 0.02, 0.1)
	petal_mesh.material = Fx.toon_material(Color("#ffd0e6"), 0.8, 0.0, Color("#ffc4de"), false)
	petals.draw_pass_1 = petal_mesh
	add_child(petals)
	petals.position = Vector3(0, 5.5, 0)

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
		solid(node, plinth, Vector3(0, 0.08, 0), Color("#4c4658"))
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
		top_part.material_override = Fx.toon_material(tint.lightened(0.15), 1.0, 0.45, tint.lightened(0.5), true)
		var down := CylinderMesh.new()
		down.top_radius = 0.27
		down.bottom_radius = 0.0
		down.height = 0.48
		down.radial_segments = 6
		down.rings = 1
		var bot_part := solid(visual, down, Vector3(0, -0.24, 0), tint)
		bot_part.material_override = Fx.toon_material(tint.darkened(0.08), 0.9, 0.4, tint.lightened(0.5), true)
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
			shard.material_override = Fx.toon_material(tint.lightened(0.2), 1.0, 0.3, tint.lightened(0.45), true)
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
	player_in_storm = false
	notice = ""
	notice_timer = 0.0
	feed = []
	elapsed = 0.0
	storm_phase = 0
	storm_clock = 0.0
	storm_radius = START_RADIUS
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
	for slot in range(12):
		var team := slot / size_per_team
		var angle := -PI / 2.0 + TAU * float(slot) / 12.0
		var pos := Vector3(cos(angle) * 14.0, 0.0, sin(angle) * 14.0)
		var is_player := slot == 0
		var char_key := player_char
		var label := player_char.to_upper()
		if not is_player:
			char_key = Roster.CHARS[rng.randi() % Roster.CHARS.size()]
			label = bot_names.pop_front()
		var f := make_fighter(slot, team, char_key, label, pos, is_player)
		if is_player:
			player = f
	_update_bounty()
	_update_visuals(0.0)
	hud.queue_redraw()

func make_fighter(id: int, team: int, char_key: String, label: String, pos: Vector3, is_player: bool) -> Dictionary:
	var color := Color(Roster.CHARACTERS[char_key].color)
	if profile != null:
		color = profile.color(char_key) if is_player else profile.palette_color(char_key, rng.randi() % 3)
	var rig: Node3D
	if VroidChar.has_model(char_key) and not char_key == "":
		rig = VroidChar.build(char_key, color)
	else:
		rig = Rigged.build(char_key, color)
	add_child(rig)
	rig.position = pos
	var forward := -pos
	forward.y = 0.0
	forward = forward.normalized() if forward.length() > 0.01 else Vector3(0, 0, 1)
	var glove: Node3D = Rigged.find_weapon_anchor(rig, true)
	if glove == null:
		glove = rig.find_child("RightGlove", true, false)
	var wnode := box(glove, Vector3(0, 0.27, 0.06), Vector3(0.10, 0.78, 0.10), Color("#e8cb68"))
	wnode.rotation.x = 0.58
	wnode.visible = false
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
	}
	fighters.append(f)
	return f

# ---------------------------------------------------------------- Simulation

func tick(direction: Vector3, delta: float, block := false) -> void:
	if slowmo_timer > 0.0:
		slowmo_timer = maxf(0.0, slowmo_timer - delta)
		if DisplayServer.get_name() != "headless":
			delta *= 0.38
	if match_over:
		impact = maxf(0.0, impact - delta * 5.5)
		_update_visuals(delta)
		hud.queue_redraw()
		return
	sim_tick += 1
	elapsed += delta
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
	_update_storm(delta)
	for f in fighters:
		f.wish = Vector3.ZERO
		if f.eliminated or f.downed:
			_tick_downed(f, delta)
			continue
		_tick_fighter_timers(f, delta)
	if not player.eliminated and not player.downed and not net_dedicated and not net_controlled.has(int(player.id)):
		player.wish = direction
		_tick_player_input(player, delta, block)
	for f in fighters:
		if f.eliminated or f.downed:
			continue
		if net_controlled.has(int(f.id)):
			var inp: Dictionary = remote_inputs.get(int(f.id), {})
			f.wish = inp.get("dir", Vector3.ZERO)
			_tick_player_input(f, delta, bool(inp.get("block", false)))
			continue
		if f.is_player:
			if net_dedicated:
				_tick_bot(f, delta)
			continue
		_tick_bot(f, delta)
	for f in fighters:
		if f.eliminated or f.downed:
			continue
		_resolve_movement(f, delta)
	_separate_fighters()
	for f in fighters:
		if f.eliminated or f.downed:
			continue
		_resolve_attack(f, delta)
	_check_team_wipes()
	_check_match_end()
	if net_mode == "host" and net != null and not net_peer_slots.is_empty() and sim_tick % 3 == 0:
		net.push_snapshot.rpc(_encode_snapshot())
	_update_visuals(delta)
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
	if f.is_player:
		_notice("WIEDERBELEBT — 300 HP")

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
	if victim.is_player:
		_notice("AM BODEN — VERBÜNDETER MUSS WIEDERBELEBEN!")

func _eliminate(f: Dictionary, attacker, cause: String) -> void:
	if f.eliminated:
		return
	var had_bounty: bool = bool(f.bounty)
	_spawn_popup(f.pos, "K.O.!", Color("#ff668a"))
	if _flat_dist(f.pos, player.pos) < 16.0:
		_burst(f.pos + Vector3.UP * 1.1, Color("#ff668a"), 28, 9.5, 0.7)
	f.eliminated = true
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
			_sfx("ko")
		_update_bounty()
		if attacker.is_player:
			var text := "K.O. — BLUTRAUSCH x%d  +120 HP" % int(attacker.bloodrush)
			if had_bounty:
				text = "BOUNTY-JACKPOT!  +100 HP, +1 Stapel, Buff-Drop"
			_notice(text)
	else:
		_add_feed("%s  (%s)" % [String(f.label), cause], Color("#9fb3d1"))
		_update_bounty()
		if f.is_player:
			_notice("AUSGESCHIEDEN — Platz %d" % player_place)
	if f.is_player and player_place == 0:
		player_place = _alive_team_count() + 1
		_notice("AUSGESCHIEDEN — Platz %d" % player_place)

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
	if match_over:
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
	var won: bool = int(winner_team) == int(player.team) and int(player_place) in [0, 1]
	last_rewards = profile.record_match(won, place, int(player.kills), int(player.damage_dealt), player_char, mode_title())

# ---------------------------------------------------------------- Spieler & Aktionen

func _tick_player_input(f: Dictionary, delta: float, block := false) -> void:
	if int(f.buffer_ticks) > 0:
		f.buffer_ticks = int(f.buffer_ticks) - 1
		if int(f.buffer_ticks) <= 0:
			f.buffer = ""
	if bool(f.blocked):
		f.blocking = false
		return
	if f.move != "":
		f.blocking = false
	elif block:
		if not bool(f.blocking):
			f.guard_age = 0.0
		f.blocking = true
		f.guard_rest = 0.0
		var guard_foe = _nearest_enemy(f, 8.0)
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
			if _try_action(f, String(f.buffer), f.wish):
				f.buffer = ""
				f.buffer_ticks = 0
				return
		if f.wish.length() > 0.05:
			f.facing = f.wish.normalized()
		else:
			var foe = _nearest_enemy(f, 8.0)
			if foe != null:
				var toward: Vector3 = foe.pos - f.pos
				toward.y = 0.0
				if toward.length() > 0.05:
					f.facing = toward.normalized()
	elif String(f.buffer) != "":
		if f.move in ["Jab", "Cross"] and String(f.buffer) == "light":
			_start_move(f, "Cross")
			f.buffer = ""
			f.buffer_ticks = 0
		elif f.move == "Cross" and String(f.buffer) == "launcher":
			_start_move(f, "Launcher")
			f.buffer = ""
			f.buffer_ticks = 0

func _try_action(f: Dictionary, cmd: String, direction: Vector3) -> bool:
	match cmd:
		"light":
			f.invuln = 0.0
			_start_move(f, "Weapon Light" if f.weapon != "" and int(f.weapon_uses) > 0 else "Jab")
			return true
		"heavy":
			f.invuln = 0.0
			_start_move(f, "Weapon Heavy" if f.weapon != "" and int(f.weapon_uses) > 0 else "Heavy")
			return true
		"launcher":
			f.invuln = 0.0
			_start_move(f, "Launcher")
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
				_burst(f.pos + Vector3.UP * 0.7, Color("#69f6db"), 9, 3.2, 0.3)
			if f.is_player or _flat_dist(f.pos, player.pos) < 16.0:
				for g in range(3):
					var ghost_pos: Vector3 = f.pos + f.dash_dir * (0.9 + float(g) * 0.95)
					Fx.ghost_afterimage(self, ghost_pos, Color(f.color), Vector3(0.72, 1.8, 0.72), 0.2 + float(g) * 0.04)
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
		if f.is_player:
			_notice("RELAY BRAUCHT 20 FLOW")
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
	if f.is_player:
		_notice("RELAY STRIKE — KOMBO ÜBERNOMMEN")
	return true

func _try_overdrive(f: Dictionary) -> bool:
	var od: Dictionary = Roster.CHARACTERS[f.char].overdrive
	if float(f.od_ticks) > 0.0:
		if String(od.finisher) == "Silent Frame" and not bool(f.parry_ready):
			if f.is_player:
				_notice("SILENT FRAME — erst Treffer im Zeitfenster")
			return true
		f.od_ticks = 0.0
		f.parry_ready = false
		f.invuln = 0.0
		if f.is_player:
			_show_cutin(String(od.finisher), Color(Roster.CHARACTERS[String(f.char)].color))
			_sfx("overdrive")
			_burst(f.pos + Vector3.UP * 1.2, Color(Roster.CHARACTERS[String(f.char)].color), 26, 9.0, 0.6)
		_start_move(f, String(od.finisher), od)
		return true
	if int(f.od_charge) >= 100:
		f.od_charge = 0
		f.od_ticks = float(od.ticks) / 60.0
		f.parry_ready = String(od.finisher) == "Silent Frame"
		if f.is_player:
			_show_cutin(String(od.name), Color(Roster.CHARACTERS[String(f.char)].color))
			_sfx("overdrive")
			_burst(f.pos + Vector3.UP * 1.2, Color("#ffca65"), 24, 8.5, 0.6)
			Fx.shockwave(self, Vector3(float(f.pos.x), 0.07, float(f.pos.z)), Color(f.color), 0.8, 3.8, 0.55)
			_notice(String(od.name).to_upper() + " AKTIV")
		return true
	return false

func _start_move(f: Dictionary, move_name: String, spec: Dictionary = {}) -> void:
	f.move = move_name
	f.blocking = false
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

func _collect_weapon(f: Dictionary, key: String) -> void:
	var entry: Dictionary = weapons[key]
	entry.available = false
	entry.node.visible = false
	f.weapon = key
	f.weapon_uses = int(Roster.WEAPONS[key].durability)
	f.weapon_node.visible = true
	f.weapon_node.material_override.set_shader_parameter("ink", Color(Roster.WEAPONS[key].color))
	f.weapon_node.scale = weapon_scale(key)
	if f.is_player:
		_notice(String(Roster.WEAPONS[key].short).to_upper() + " AUFGEHOBEN")

func _activate_buff(f: Dictionary, key: String) -> void:
	pods[key].available = false
	pods[key].node.visible = false
	for other_key in f.buffs.keys():
		if other_key != key:
			f.buffs[other_key] = 0.0
	f.buffs[key] = float(Roster.BUFFS[key].duration)
	if key == "ghost":
		f.ghost_cd = 0.0
	if f.is_player:
		_notice(String(Roster.BUFFS[key].name).to_upper() + " AKTIV")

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
	pos.x = clampf(pos.x, -ARENA_LIMIT, ARENA_LIMIT)
	pos.z = clampf(pos.z, -ARENA_LIMIT, ARENA_LIMIT)
	f.pos = pos
	if float(f.buffs.magnet) > 0.0:
		_update_magnet(f, delta)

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
			if d2 >= 0.72 * 0.72:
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
		impact = 1.0
		flash_at = Vector3(float(f.pos.x) + float(f.facing.x) * 1.2, 1.0, float(f.pos.z) + float(f.facing.z) * 1.2)
	if kind == "crossup" and frame == startup + 1:
		var prey = _nearest_enemy(f, 4.5)
		if prey != null:
			var px: float = float(prey.pos.x) - float(prey.facing.x) * 1.25
			var pz: float = float(prey.pos.z) - float(prey.facing.z) * 1.25
			f.pos = Vector3(clampf(px, -ARENA_LIMIT, ARENA_LIMIT), 0.0, clampf(pz, -ARENA_LIMIT, ARENA_LIMIT))
			f.facing = -prey.facing
			impact = 1.0
			flash_at = Vector3(float(prey.pos.x), 1.3, float(prey.pos.z))
	if f.move == "Sign Throw" and frame == startup + 1:
		f.weapon_uses = 0
		f.weapon = ""
		f.weapon_node.visible = false
		impact = 1.0
		flash_at = Vector3(float(f.pos.x) + float(f.facing.x) * 1.4, 1.2, float(f.pos.z) + float(f.facing.z) * 1.4)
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
					impact = 1.0
					flash_at = Vector3(float(other.pos.x), 1.0, float(other.pos.z))
					if float(other.bleed) <= 0.0:
						_eliminate(other, f, "Finisher")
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
			attacker.freeze = maxf(float(attacker.freeze), 0.06)
			target.freeze = maxf(float(target.freeze), 0.06)
			attacker.combo_hits = 0
			attacker.combo_timer = 0.0
			impact = 1.0
			flash_at = Vector3(float(target.pos.x), 1.35, float(target.pos.z))
			if target.is_player or attacker.is_player or _flat_dist(target.pos, player.pos) < 8.0:
				_sfx("parry")
				_burst(target.pos + Vector3.UP * 1.2, Color("#69f6db"), 24, 8.5, 0.5)
			_spawn_popup(target.pos, "PARRY!", Color("#69f6db"))
			_add_feed("%s  PARRY!  (%s)" % [String(target.label), String(attacker.label)], Color("#69f6db"))
			if target.is_player:
				_notice("PARRY! — KONTER BEREIT")
			return
		if front_block:
			var guard_damage := 30.0 if heavy else 12.0
			if String(attacker.weapon) != "" and String(attacker.move) in ["Weapon Light", "Weapon Heavy"]:
				guard_damage *= float(Roster.WEAPONS[String(attacker.weapon)].guard_mult)
			target.guard_meter = maxf(0.0, float(target.guard_meter) - guard_damage)
			if String(target.char) == "Mora" and heavy:
				target.grab_bonus = 1
			impact = 0.55
			flash_at = Vector3(float(target.pos.x) + float(target.facing.x) * 0.5, 1.25, float(target.pos.z) + float(target.facing.z) * 0.5)
			if target.is_player or attacker.is_player or _flat_dist(target.pos, player.pos) < 8.0:
				_sfx("block")
				_burst(target.pos + Vector3.UP * 1.1, Color("#ffca65"), 9, 4.5, 0.3)
			attacker.freeze = float(data[4]) / 60.0
			if float(target.guard_meter) <= 0.0:
				target.blocking = false
				target.guard_rest = 0.0
				target.stagger = maxf(float(target.stagger), 36.0 / 60.0)
				_spawn_popup(target.pos, "GUARD BREAK!", Color("#ff668a"))
				_add_feed("%s  DECKUNG GEBROCHEN" % String(target.label), Color("#ff668a"))
				if target.is_player:
					_notice("DECKUNG GEBROCHEN — 36 FRAMES VERWUNDBAR")
			elif target.is_player:
				_notice("GEBLOCKT — GUARD %d" % int(ceilf(float(target.guard_meter))))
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
			if attacker.is_player:
				_notice("WAFFE ZERBROCHEN")
	# Knockback (E-Schläger Heavy) + Wandschaden
	if String(attacker.move) == "Weapon Heavy" and String(attacker.weapon) == "bat":
		var push_dir := Vector3(float(target.pos.x) - float(attacker.pos.x), 0.0, float(target.pos.z) - float(attacker.pos.z))
		push_dir = push_dir.normalized() if push_dir.length() > 0.05 else attacker.facing
		var before_x: float = float(target.pos.x)
		var before_z: float = float(target.pos.z)
		var dest_x := clampf(before_x + push_dir.x * 5.0, -ARENA_LIMIT, ARENA_LIMIT)
		var dest_z := clampf(before_z + push_dir.z * 5.0, -ARENA_LIMIT, ARENA_LIMIT)
		target.pos = Vector3(dest_x, 0.0, dest_z)
		if absf(dest_x - (before_x + push_dir.x * 5.0)) > 0.05 or absf(dest_z - (before_z + push_dir.z * 5.0)) > 0.05:
			var extra: int = mini(int(target.hp), 30)
			target.hp = int(target.hp) - extra
			actual += extra
			target.stagger = maxf(float(target.stagger), 0.7)
			if int(target.hp) > 0 and not bool(target.relay_used) and float(target.relay_window) <= 0.0:
				target.relay_window = 1.1
				target.relay_open_by = attacker.id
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
	var fin_now: bool = String(attacker.move) == String(Roster.CHARACTERS[String(attacker.char)].overdrive.finisher)
	attacker.freeze = maxf(float(data[4]) / 60.0, 0.06 if (heavy or fin_now) else 0.0)
	if heavy and kind not in ["rush", "multi"] and int(target.hp) > 0:
		target.freeze = maxf(float(target.freeze), 0.045)
	target.combo_hits = combo_hits + 1
	target.combo_timer = 3.0
	target.combo_team = attacker.team
	target.last_attacker_id = attacker.id
	target.last_hit_by = attacker.id
	target.last_hit_frame = sim_tick
	if attacker.is_player:
		player_combo = int(target.combo_hits)
		player_combo_timer = 3.0
	impact = 1.0
	flash_at = Vector3(float(target.pos.x), float(target.pos.y) + 1.3, float(target.pos.z))
	if attacker.is_player or target.is_player or _flat_dist(target.pos, player.pos) < 8.0:
		_sfx("heavy" if heavy else "punch")
		_burst(target.pos + Vector3.UP * 1.2, Color("#ff668a") if heavy else Color("#ffd577"), 20 if heavy else 11, 8.5 if heavy else 5.5, 0.48 if heavy else 0.36)
	# Anime-Slash-Bogen bei Schlägen, Spezialangriffen und Finishern
	var move_name := String(attacker.move)
	var is_finisher: bool = move_name == String(Roster.CHARACTERS[String(attacker.char)].overdrive.finisher)
	if heavy or is_finisher or kind not in ["", "counter"] or move_name in ["Jab", "Cross", "Weapon Light"]:
		var arc_color: Color = Color(attacker.color)
		var arc_radius := 1.2
		var arc_span := 130.0
		var arc_tilt := 16.0
		if is_finisher:
			arc_radius = 2.1
			arc_span = 220.0
			arc_tilt = 30.0
		elif heavy:
			arc_radius = 1.65
			arc_span = 185.0
			arc_tilt = 28.0
		elif kind == "aoe":
			arc_radius = 1.9
			arc_span = 310.0
			arc_tilt = 0.0
		Fx.slash_arc(self, Vector3(float(attacker.pos.x), 1.15, float(attacker.pos.z)) + attacker.facing * 0.55, attacker.facing, arc_color, arc_radius, arc_span, arc_tilt, 0.26 if (heavy or is_finisher) else 0.18)
		if heavy or is_finisher or kind == "aoe":
			Fx.shockwave(self, Vector3(float(target.pos.x), 0.07, float(target.pos.z)), arc_color, 0.5, 2.6 if is_finisher else 2.0, 0.42 if is_finisher else 0.32)
		if is_finisher and (attacker.is_player or target.is_player):
			slowmo_timer = maxf(slowmo_timer, 0.55)
	if kind == "chain_pull":
		Fx.beam(self, Vector3(float(attacker.pos.x), 1.2, float(attacker.pos.z)), Vector3(float(target.pos.x), 1.1, float(target.pos.z)), Color(attacker.color), 0.055, 0.24)
	if int(target.hp) > 0:
		var dmg_text := "%d" % actual
		if heavy or is_finisher:
			dmg_text += "\nCRITICAL!"
		_spawn_popup(target.pos, dmg_text, Color("#ffd24a") if (heavy or is_finisher) else Color("#fff3d0"))
	if int(target.hp) <= 0:
		_down_fighter(target, attacker, "KO")

# ---------------------------------------------------------------- Bots

func _tick_bot(f: Dictionary, delta: float) -> void:
	if String(f.move) != "" or bool(f.blocked):
		f.blocking = false
		return
	if bool(f.blocking):
		var held = _nearest_enemy(f, 8.0)
		if held != null:
			f.facing = _flat_dir(f.pos, held.pos)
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
	# Bot-Deckung: blockt (und parryt mit etwas Glück), wenn ein Gegner ausholt
	if dist < 2.9 and float(f.guard_meter) > 12.0 and String(target.move) != "":
		var tdata: Array = _move_data(target, String(target.move))
		var startup_end: int = int(tdata[0]) + int(tdata[1])
		if int(target.frame) <= startup_end and float(target.facing.dot(-dir)) > 0.1 and rng.randf() < bot_block_chance:
			f.blocking = true
			f.guard_age = 0.0
			f.guard_rest = 0.0
			f.ai.block_timer = rng.randf_range(0.30, 0.55)
			f.wish = Vector3.ZERO
			return
	if float(f.od_ticks) <= 0.0 and int(f.od_charge) >= 100 and dist < 3.0:
		if _try_overdrive(f):
			return
	var ai: Dictionary = f.ai
	ai.timer = float(ai.timer) - delta
	if dist > 2.05:
		if float(ai.timer) <= 0.0 and dist > 4.2 and float(f.flow) >= 22.0:
			ai.timer = rng.randf_range(1.6, 3.0)
			if _try_action(f, "dash", dir):
				return
		f.wish = dir
		if dist < 6.0 and float(f.flow) >= 30.0:
			var idx := _bot_pick_special(f, dist)
			if idx >= 0:
				_try_special(f, idx)
		return
	f.wish = Vector3.ZERO
	if float(ai.timer) > 0.0:
		return
	ai.timer = rng.randf_range(0.30, 0.66)
	if rng.randf() < 0.5:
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
			if d > storm_radius:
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

func _notice(text: String) -> void:
	notice = text
	notice_timer = 2.6

func _sfx(key: String) -> void:
	if audio != null:
		audio.play_sfx(key)

func _show_cutin(sub_title: String, color: Color) -> void:
	cutin_title = player_char.to_upper()
	cutin_sub = sub_title.to_upper()
	cutin_color = color
	cutin_timer = 1.25
	if speedlines != null:
		speedlines.material.set_shader_parameter("line_color", color.lightened(0.5))

func _burst(pos: Vector3, color: Color, count := 12, speed := 6.0, lifetime := 0.42) -> void:
	Fx.burst(self, pos, color, count, speed, lifetime)

func _spawn_popup(pos: Vector3, text: String, tint: Color) -> void:
	var label := Label3D.new()
	label.text = text
	label.font_size = 68
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.pixel_size = 0.008
	label.modulate = tint
	label.outline_size = 20
	label.outline_modulate = Color("#121624")
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	add_child(label)
	label.position = Vector3(float(pos.x) + rng.randf_range(-0.35, 0.35), 1.95, float(pos.z))
	label.rotation.z = rng.randf_range(-0.2, 0.2)
	popups.append({"node": label, "life": 0.6, "height": 0.0})

func _add_feed(text: String, tint: Color) -> void:
	feed.append([text, 6.0, tint])
	if feed.size() > 6:
		feed.pop_front()

func _rigged_anim_info(f: Dictionary, moving: bool) -> Array:
	var move_name := String(f.move)
	if bool(f.downed):
		return ["down", "Lie_Idle", 1.0]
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
			"Dash": clip = "Dodge_Forward"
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
	if moving:
		return ["run", "Running_A", 1.15]
	return ["idle", "Unarmed_Idle", 1.0]

func _update_visuals(delta: float) -> void:
	if speedlines != null:
		var speed_intensity := impact * 0.85 + (0.42 if cutin_timer > 0.0 else 0.0)
		if not player.is_empty() and String(player.move) == "Dash":
			speed_intensity += 0.28
		speedlines.material.set_shader_parameter("intensity", clampf(speed_intensity, 0.0, 1.0))
	for f in fighters:
		var rig: Node3D = f.node
		rig.visible = not bool(f.eliminated)
		if not rig.visible:
			continue
		var target_pos := Vector3(float(f.pos.x), 0.0, float(f.pos.z))
		var moved := 0.0
		if delta > 0.0:
			moved = _flat_dist(rig.position, target_pos)
			if moved > 0.002 and f.move == "":
				f.walk = float(f.walk) + moved * 6.0
			rig.position = rig.position.lerp(target_pos, minf(1.0, delta * 18.0))
		else:
			rig.position = target_pos
		rig.rotation.y = atan2(float(f.facing.x), float(f.facing.z))
		var walking: bool = f.move == "" and not f.downed and moved > 0.002
		var hit_pose: bool = String(f.move) != "" and not bool(f.downed)
		if bool(rig.get_meta("vroid", false)):
			if bool(f.downed):
				rig.rotation.x = -1.45
				rig.position.y = 0.42
			else:
				rig.rotation.x = 0.0
				rig.position.y = 0.0
			rig.rotation.z = 0.0
			var v_anim := _rigged_anim_info(f, walking)
			VroidChar.animate(rig, String(v_anim[0]), elapsed + float(f.id) * 0.37, int(f.frame))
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
		f.weapon_node.visible = String(f.weapon) != ""
	# Treffer-Blitz
	flash.visible = impact > 0.01
	if flash.visible:
		flash.position = flash_at
		flash.scale = Vector3.ONE * (0.7 + impact * 0.9)
		flash.rotation.z = elapsed * 9.0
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
	# Kolosseum: schwebende Magiekristalle + Flammen flackern
	for crystal in arena_crystals:
		var cnode: Node3D = crystal.node
		if is_instance_valid(cnode):
			cnode.position.y = float(crystal.base_y) + sin(elapsed * 1.9 + float(crystal.phase)) * 0.22
			cnode.rotation.y = cnode.rotation.y + delta * 0.9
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
	for flame_entry in arena_flames:
		var fnode: Node3D = flame_entry.node
		if is_instance_valid(fnode):
			var flicker := 1.0 + 0.14 * sin(elapsed * 9.0 + float(flame_entry.phase)) + 0.06 * sin(elapsed * 17.0 + float(flame_entry.phase) * 2.0)
			fnode.scale = Vector3(1.0, flicker, 1.0)
			fnode.position.y = float(flame_entry.base_y) + (flicker - 1.0) * 0.35
	for light_entry in arena_lights:
		var lnode: OmniLight3D = light_entry.node
		if is_instance_valid(lnode):
			var lf := 0.86 + 0.10 * sin(elapsed * 7.0 + float(light_entry.phase)) + 0.05 * sin(elapsed * 15.0 + float(light_entry.phase) * 1.7)
			lnode.light_energy = float(light_entry.base) * lf
	# Storm-Ring
	storm_ring.position = Vector3(0.0, 0.05, 0.0)
	storm_ring.scale = Vector3(storm_radius, 1.0, storm_radius)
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
		tag.position.y = 1.95 + float(entry.height)
		var tint: Color = tag.modulate
		tint.a = clampf(float(entry.life) / 0.28, 0.0, 1.0)
		tag.modulate = tint
		var pop_scale := 1.0 + maxf(0.0, float(entry.life) - 0.45) * 1.6
		tag.scale = Vector3.ONE * pop_scale
		alive_popups.append(entry)
	popups = alive_popups
	# Kamera folgt dem Spieler (oder dem Team)
	var focus_pos := Vector3.ZERO
	var has_focus := false
	if not bool(player.eliminated):
		focus_pos = Vector3(float(player.pos.x), 0.0, float(player.pos.z))
		has_focus = true
	else:
		for f in fighters:
			if f.team == player.team and not f.eliminated:
				focus_pos = Vector3(float(f.pos.x), 0.0, float(f.pos.z))
				has_focus = true
				break
	if has_focus and camera != null:
		# Action-Kamera wie im Dungeon-Brawler: nah, schräg hinter der Schulter,
		# Blick leicht nach vorn in den Kampf.
		var forward := Vector3(-camera_heading.x, 0.0, -camera_heading.z).normalized()
		var side := forward.cross(Vector3.UP).normalized()
		var desired := focus_pos + camera_heading * cam_distance + Vector3.UP * (cam_distance * 0.46) + side * 0.9
		if impact > 0.01:
			desired += Vector3(sin(elapsed * 83.0), cos(elapsed * 71.0), sin(elapsed * 59.0)) * impact * 0.22
		var look_target := focus_pos + forward * (cam_distance * 0.28) + Vector3.UP * 1.15 + side * 0.3
		if delta > 0.0:
			camera.position = camera.position.lerp(desired, clampf(delta * 7.0, 0.0, 1.0))
			cam_look = cam_look.lerp(look_target, clampf(delta * 8.0, 0.0, 1.0))
		else:
			camera.position = desired
			cam_look = look_target
		var target_fov := 50.0 - impact * 3.0 - (2.5 if cutin_timer > 0.0 else 0.0) - (1.5 if player_combo >= 3 else 0.0)
		camera.fov = lerpf(camera.fov, target_fov, clampf(delta * 9.0, 0.0, 1.0)) if delta > 0.0 else target_fov
		camera.look_at(cam_look, Vector3.UP)
