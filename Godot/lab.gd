extends Node3D

const Roster = preload("res://roster.gd")
const Fx = preload("res://fx.gd")
const LabUi = preload("res://ui_theme.gd")
const CharRig = preload("res://char_rig.gd")

# Startup, active, recovery, damage, hit stop.
# Waffen-Moves (Weapon Light/Heavy/Break) holen ihre Werte aus roster.gd.
const MOVES := {
	"Jab": [7, 3, 14, 45, 2],
	"Cross": [9, 3, 17, 55, 2],
	"Launcher": [18, 3, 27, 75, 4],
	"Air Light": [8, 3, 15, 40, 2],
	"Air Spike": [17, 4, 24, 95, 4],
	"Heavy": [20, 4, 28, 120, 4],
	"Dash": [0, 0, 24, 0, 0],
	"Counter": [8, 3, 18, 135, 4],
	"Volt Upper": [13, 4, 25, 105, 4],
	"Weapon Light": [10, 4, 17, 60, 2],
	"Weapon Heavy": [24, 4, 29, 130, 4],
	"Weapon Break": [38, 4, 39, 220, 6],
	"Redline Finish": [30, 4, 32, 180, 6],
	# Roster-Specials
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
	"Sign Throw": [10, 4, 18, 90, 4],
	# Overdrive-Finisher
	"Iron Cathedral": [22, 2, 32, 220, 6],
	"Falling Constellation": [18, 18, 28, 87, 6],
	"Broken Panel": [24, 4, 30, 200, 6],
	"Silent Frame": [16, 4, 28, 240, 6],
}
const TOON = preload("res://toon.gdshader")
var fighter: Node3D
var dummy: Node3D
var glove: MeshInstance3D
var flash: Node3D
var locked := true
var impact := 0.0
var camera_heading := Vector3.RIGHT
var gait := 0.0
var stride := 0.0
var attack_damage := 0
enum Mode { COMBO, DEFENSE, DUEL, STORM, SURVIVAL, MELEE }
const ROUND_HP := [450, 650, 850, 1000]
var spectating := false
var replay_delay := 0
var selector := OptionButton.new()
var watch := Button.new()
var lab_bar: Array = []          # Bedienelemente, F3 blendet sie aus
var mora: Node3D
var ren: Node3D
var rival: Node3D
var reserve: Dictionary
const BOT_FIELDS := ["hp", "enemy_tick", "enemy_stagger", "enemy_attack_count", "enemy_heavy", "enemy_facing", "air_ticks", "wall_splat_ticks"]
var round_index := 0
var intermission := 0
var mode := Mode.COMBO
var counter_window := 0
var volt_cooldown := 0
var enemy_stagger := 0
var enemy_heavy := false
var enemy_attack_count := 0
var enemy_facing := Vector3.LEFT
var enemy_tick := 0
var player_hp := 1000
var stun := 0
var guarding := false
var guard_meter := 100
var guard_rest := 0
var guard_age := 0
var parry_cooldown := 0
var defense_notice := ""
var defense_ticks := 0
const BAT_SPAWN := Vector3(-2.2, 0.1, -2.0)
const SHRINE_SPAWN := Vector3(4.5, 0.73, -4.8)
var bat_pickup: Node3D
var bat_equipped: MeshInstance3D
var shrine: MeshInstance3D
var storm_ring: MeshInstance3D
var wall_splat_ticks := 0
var flash_at := Vector3.ZERO
var weapon_uses := 0
var weapon_available := true
var shrine_available := true
var shrine_ticks := 0
var overdrive_charge := 0
var overdrive_ticks := 0
var storm_ticks := 0
var storm_radius := 8.5
var warning_ring: MeshInstance3D
var camera: Camera3D
var hud := preload("res://combat_hud.gd").new()
var move := ""
var frame := 0
var freeze := 0
var buffer := ""
var buffer_ticks := 0
var flow := 100
var hp := 1000
var combo := 0
var hit := false
var air_ticks := 0
var dash_direction := Vector3.LEFT
var facing := Vector3.RIGHT
# Roster-Erweiterung
var char_name := "Kai"
var enemy_char := "Mora"
var weapon_type := ""
var char_select := OptionButton.new()
var enemy_select := OptionButton.new()
var special_cds: Array = [0, 0, 0]
var invuln_ticks := 0
var counter_stance_ticks := 0
var grab_bonus_ticks := 0
var parry_ready := false
var mark_ticks := 0
var air_dash_ready := false
var hits_done := 0
var last_hit_frame := 0
var rhythm_hits: Array = []
var rhythm_cd := 0
var jinx_stance := false
var feint_sign := 1.0
var sim_tick := 0
var anim_move := ""
# Waffen, Map-Buffs & Blutrausch
var pickups: Dictionary = {}
var pickup_home: Dictionary = {}
var pickup_available: Dictionary = {}
var pods: Dictionary = {}
var pod_home: Dictionary = {}
var pod_available: Dictionary = {}
var buff_ticks: Dictionary = {"ghost": 0, "iron": 0, "magnet": 0}
var ghost_ready := true
var ghost_cd_ticks := 0
var bloodrush := 0
var audio = null
var speedlines: ColorRect = null

func _ready() -> void:
	audio = get_node_or_null("/root/Audio")
	if audio != null:
		audio.start_music()
	# Die Halle hat einen ruhigen Abendhimmel; das HDRI beleuchtet weiter, blendet aber nicht mehr
	var env := Fx.add_environment(self).environment
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#3a2a52")
	build_courtyard()
	fighter = robot(Color("#49f0e2"), false, "Kai")
	dummy = robot(Color("#ff547e"), true, "Mora")
	mora = dummy
	ren = robot(Color("#ffbc53"), false, "Jinx")
	glove = fighter.find_child("RightGlove", true, false)
	flash = Node3D.new()
	add_child(flash)
	for index in range(10):
		var angle := TAU * index / 10.0
		var spark := box(flash, Vector3(cos(angle), sin(angle), 0.1) * 0.42,
			Vector3(0.42, 0.045, 0.045), Color("#ffd577"))
		spark.rotation.z = angle
	var ring := TorusMesh.new()
	ring.inner_radius = 0.76
	ring.outer_radius = 0.85
	ring.rings = 24
	ring.ring_segments = 8
	warning_ring = solid(self, ring, Vector3.ZERO, Color("#ff9a4f"))
	build_pickups()
	bat_equipped = box(glove, Vector3(0, 0.27, 0.06), Vector3(0.10, 0.78, 0.10), Color("#e8cb68"))
	bat_equipped.rotation.x = 0.58
	shrine = box(self, SHRINE_SPAWN + Vector3.UP * 0.45, Vector3(0.55, 0.9, 0.55), Color("#62e2b9"))
	label3d(self, SHRINE_SPAWN + Vector3.UP * 1.2, "ADRENALIN", Color("#62e2b9"), 26)
	build_pods()
	var storm_shape := TorusMesh.new()
	storm_shape.inner_radius = 0.985
	storm_shape.outer_radius = 1.0
	storm_shape.rings = 64
	storm_ring = solid(self, storm_shape, Vector3.UP * 0.045, Color("#f24592"))
	camera = Camera3D.new()
	add_child(camera)
	camera.fov = 58.0
	camera.make_current()
	var overlay := CanvasLayer.new()
	add_child(overlay)
	Fx.add_vignette(overlay, 0.55)
	speedlines = Fx.add_speedlines(overlay)
	hud.lab = self
	overlay.add_child(hud)
	LabUi.set_color_blind(int(hud.profile.data.cb) > 0)
	hud.fit()
	var column := VBoxContainer.new()      # Bedienleiste unten rechts, F3 blendet sie aus
	overlay.add_child(column)
	lab_bar.append(column)
	column.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	column.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	column.grow_vertical = Control.GROW_DIRECTION_BEGIN
	column.offset_right = -24.0
	column.offset_bottom = -20.0
	column.alignment = BoxContainer.ALIGNMENT_END
	column.add_theme_constant_override("separation", 8)
	var controls := HBoxContainer.new()
	controls.alignment = BoxContainer.ALIGNMENT_END
	controls.add_theme_constant_override("separation", 8)
	controls.add_child(selector)
	for title in ["Kombo", "Abwehr", "Duell", "Sturmduell", "Survival", "Free-for-All"]:
		selector.add_item(title)
	selector.item_selected.connect(select_mode)
	controls.add_child(watch)
	watch.pressed.connect(toggle_watch)
	var trainer := Button.new()
	trainer.text = "Kombo-Trainer"
	trainer.size_flags_horizontal = Control.SIZE_SHRINK_END
	trainer.focus_mode = Control.FOCUS_NONE
	trainer.pressed.connect(func() -> void:
		load("res://royale.gd").training_request = true
		get_tree().change_scene_to_file("res://royale.tscn"))
	column.add_child(trainer)
	column.add_child(controls)
	var roster_bar := HBoxContainer.new()
	overlay.add_child(roster_bar)
	lab_bar.append(roster_bar)
	roster_bar.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	roster_bar.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	roster_bar.offset_right = -24.0
	roster_bar.offset_top = 18.0
	roster_bar.add_theme_constant_override("separation", 8)
	for entry in Roster.CHARS:
		char_select.add_item(entry)
		enemy_select.add_item(entry)
	char_select.select(0)
	enemy_select.select(1)
	char_select.item_selected.connect(select_character)
	enemy_select.item_selected.connect(select_enemy)
	roster_bar.add_child(char_select)
	var versus := Label.new()
	versus.text = "VS"
	versus.add_theme_font_override("font", LabUi.GAME_FONT)
	roster_bar.add_child(versus)
	roster_bar.add_child(enemy_select)
	for button in [selector, watch, trainer, char_select, enemy_select]:
		LabUi.pill(button, 14, LabUi.CRIMSON if button == enemy_select else LabUi.CYAN_HI)
	reset_lab()
	if "--demo" in OS.get_cmdline_user_args():
		toggle_watch()

func select_mode(index: int) -> void:
	mode = index as Mode
	reset_lab()
	selector.release_focus()

func select_character(index: int) -> void:
	char_name = Roster.CHARS[index]
	reset_lab()
	char_select.release_focus()

func select_enemy(index: int) -> void:
	enemy_char = Roster.CHARS[index]
	reset_lab()
	enemy_select.release_focus()

func char_data() -> Dictionary:
	return Roster.CHARACTERS[char_name]

func enemy_name() -> String:
	if mode == Mode.MELEE:
		return "Ren" if dummy == ren else "Mora"
	return enemy_char

func enemy_color() -> Color:
	if mode == Mode.MELEE:
		return Color("#ffbc53") if dummy == ren else Color("#ff547e")
	return Color(Roster.CHARACTERS[enemy_char].color)

func toggle_watch() -> void:
	spectating = not spectating
	buffer_ticks = 0
	replay_delay = 0
	if spectating and not is_duel():
		select_mode(Mode.DUEL)
	watch.release_focus()
	draw_state()

func demo_step(delta: float) -> void:
	if (player_hp == 0 and (mode != Mode.MELEE or mini(hp, reserve.hp) == 0)) or (hp == 0 and (mode != Mode.MELEE or reserve.hp == 0) and (mode != Mode.SURVIVAL or round_index == ROUND_HP.size() - 1)):
		replay_delay += 1
		if replay_delay >= 120:
			reset_lab()
		return
	var offset := dummy.position - fighter.position
	offset.y = 0
	var direction := offset.normalized() if offset.length() > 1.65 else Vector3.ZERO
	var defend := enemy_tick >= (49 if enemy_heavy else 36) and enemy_tick < (52 if enemy_heavy else 39)
	if move.is_empty() and not defend and offset.length() < 1.95:
		var sp2: Dictionary = char_data().specials[1]
		var sp2_ready: bool = int(special_cds[1]) == 0 and flow >= int(sp2.cost)
		if counter_window > 0 or not sp2_ready:
			queue("light")
		else:
			queue_special(1)
	elif hit:
		if move in ["Jab", "Launcher", "Volt Upper"]:
			queue("light")
		elif move == "Cross":
			queue("Launcher")
	simulate(direction, delta, defend)


func box(parent: Node3D, at: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	var shape := BoxMesh.new()
	shape.size = size
	part.mesh = shape
	part.material_override = Fx.toon_material(color)
	parent.add_child(part)
	part.position = at
	return part

func build_courtyard() -> void:
	box(self, Vector3(0, -0.22, 0), Vector3(23, 0.4, 17), Color("#263045"))
	for x in range(-9, 10, 3):
		for z in range(-6, 7, 3):
			var tone := Color("#343d50") if (x + z) % 2 == 0 else Color("#30394c")
			box(self, Vector3(x, -0.045, z), Vector3(2.96, 0.09, 2.96), tone)
	for side in [-1, 1]:
		box(self, Vector3(0, 0.025, side * 6.85), Vector3(19, 0.05, 0.09), Color("#ff5279"))
		box(self, Vector3(side * 9.4, 0.025, 0), Vector3(0.09, 0.05, 14), Color("#42dacf"))
	for z in range(-6, 8, 3):
		box(self, Vector3(11, 1.65, z), Vector3(1.7, 3.3, 2.96), Color("#242843"))
		box(self, Vector3(10.03, 2.75, z), Vector3(0.14, 0.14, 2.5), Color("#ff5595"))
		box(self, Vector3(10.1, 1.45, z), Vector3(0.11, 1.7, 1.8), Color("#566181"))
	for index in range(17):
		var height := 4.0 + float((index * 17) % 9)
		var skyline_z := float(index * 3 - 25)
		box(self, Vector3(18, height / 2.0, skyline_z), Vector3(4, height, 2.65), Color("#303152"))
		for story in range(1, floori(height), 2):
			box(self, Vector3(15.96, story, skyline_z), Vector3(0.08, 0.12, 1.65), Color("#8570a3"))
	box(self, Vector3(6, 0.34, -4.8), Vector3(5, 0.68, 3.6), Color("#43465c"))
	var ramp := box(self, Vector3(2.25, 0.29, -4.8), Vector3(2.61, 0.14, 3.6), Color("#505774"))
	ramp.rotation.z = atan2(0.68, 2.5)
	box(self, Vector3(6, 0.69, -3.08), Vector3(5, 0.045, 0.08), Color("#6fe7d7"))
	var sign := Label3D.new()
	sign.text = "KUROGANE  /  TRAINING COURT"
	sign.font_size = 74
	sign.pixel_size = 0.007
	sign.modulate = Color("#ffc0db")
	sign.position = Vector3(10.0, 3.85, 0.0)
	sign.rotation.y = -PI / 2
	add_child(sign)

func ground_height(at: Vector3) -> float:
	if at.z < -6.6 or at.z > -3.0 or at.x > 8.5:
		return 0.0
	return clampf((at.x - 1.0) / 2.5, 0.0, 1.0) * 0.68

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

func robot(color: Color, armored: bool, char_key := "Kai") -> Node3D:
	var model := CharRig.build(char_key, color, armored)
	add_child(model)
	return model

func recolor_rig(model: Node3D, accent: Color) -> void:
	for part in model.find_children("*", "MeshInstance3D", true, false):
		if part.has_meta("accent"):
			part.material_override.set_shader_parameter("ink", accent)
		elif part.has_meta("accent_dark"):
			part.material_override.set_shader_parameter("ink", accent.darkened(0.38))

func label3d(parent: Node3D, at: Vector3, text: String, color: Color, size := 28) -> Label3D:
	var tag := Label3D.new()
	tag.text = text
	tag.font_size = size
	tag.pixel_size = 0.006
	tag.modulate = color
	tag.outline_size = 8
	tag.outline_modulate = Color("#0b1020")
	tag.position = at
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	parent.add_child(tag)
	return tag

func build_pickups() -> void:
	pickups = {}
	pickup_home = {}
	pickup_available = {}
	for index in range(Roster.WEAPON_SPOTS.size()):
		var spot: Array = Roster.WEAPON_SPOTS[index]
		var key: String = spot[0]
		var pos := Vector3(float(spot[1]), float(spot[2]), float(spot[3]))
		var data: Dictionary = Roster.WEAPONS[key]
		var tint := Color(data.color)
		var node := Node3D.new()
		add_child(node)
		node.position = pos
		var length := 0.9 if key != "lamp" else 1.6
		box(node, Vector3.ZERO, Vector3(length, 0.09, 0.12), tint)
		box(node, Vector3.DOWN * 0.055, Vector3(1.3, 0.08, 0.6), Color("#427078"))
		label3d(node, Vector3.UP * 0.55, String(data.short).to_upper(), tint, 26)
		pickups[key] = node
		pickup_home[key] = pos
		pickup_available[key] = true
	bat_pickup = pickups["bat"]
	weapon_available = true

func build_pods() -> void:
	pods = {}
	pod_home = {}
	pod_available = {}
	for spot in Roster.POD_SPOTS:
		var key: String = spot[0]
		var pos := Vector3(float(spot[1]), float(spot[2]), float(spot[3]))
		var tint := buff_color(key)
		var node := Node3D.new()
		add_child(node)
		node.position = pos
		box(node, Vector3.UP * 0.35, Vector3(0.5, 0.7, 0.5), tint)
		box(node, Vector3.UP * 0.04, Vector3(0.9, 0.08, 0.9), Color("#2c3346"))
		label3d(node, Vector3.UP * 1.05, String(Roster.BUFFS[key].name).to_upper(), tint, 24)
		pods[key] = node
		pod_home[key] = pos
		pod_available[key] = true

func buff_color(key: String) -> Color:
	match key:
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

func collect_weapon(key: String) -> void:
	pickup_available[key] = false
	pickups[key].visible = false
	if key == "bat":
		weapon_available = false
	weapon_type = key
	weapon_uses = int(Roster.WEAPONS[key].durability)
	defense_notice = String(Roster.WEAPONS[key].short).to_upper() + " AUFGEHOBEN"
	defense_ticks = 70

func activate_buff(key: String) -> void:
	pod_available[key] = false
	pods[key].visible = false
	buff_ticks[key] = roundi(float(Roster.BUFFS[key].duration) * 60.0)
	if key == "ghost":
		ghost_ready = true
	defense_notice = String(Roster.BUFFS[key].name).to_upper() + " AKTIV"
	defense_ticks = 70

func try_interact() -> bool:
	for key in Roster.WEAPON_ORDER:
		if not bool(pickup_available.get(key, false)):
			continue
		if fighter.position.distance_to(pickups[key].position) < 1.3:
			collect_weapon(key)
			return true
	if shrine_available and fighter.position.distance_to(SHRINE_SPAWN) < 1.3:
		shrine_available = false
		shrine_ticks = 1200
		defense_notice = "ADRENALIN 20 s"
		defense_ticks = 90
		return true
	for key in pods.keys():
		if bool(pod_available[key]) and fighter.position.distance_to(pods[key].position) < 1.3:
			activate_buff(key)
			return true
	return false

func update_magnet(delta: float) -> void:
	var chest := fighter.position + Vector3.UP * 0.9
	for key in Roster.WEAPON_ORDER:
		if not bool(pickup_available.get(key, false)):
			continue
		if fighter.position.distance_to(pickups[key].position) < 6.0:
			pickups[key].position = pickups[key].position.move_toward(chest, delta * 4.5)
			if chest.distance_to(pickups[key].position) < 0.8 and weapon_uses == 0:
				collect_weapon(key)
	for key in pods.keys():
		if not bool(pod_available[key]):
			continue
		if fighter.position.distance_to(pods[key].position) < 6.0:
			pods[key].position = pods[key].position.move_toward(chest, delta * 4.5)
			if chest.distance_to(pods[key].position) < 0.8:
				activate_buff(key)

func _sfx(key: String) -> void:
	if audio != null:
		audio.play_sfx(key)

func _burst(pos: Vector3, color: Color, count := 14, speed := 7.0, lifetime := 0.45) -> void:
	Fx.burst(self, pos, color, count, speed, lifetime)

func register_ko() -> void:
	_sfx("ko")
	_burst(dummy.position + Vector3.UP * 1.1, Color("#ff668a"), 26, 9.0, 0.65)
	bloodrush = mini(5, bloodrush + 1)
	player_hp = mini(1000, player_hp + 120)
	defense_notice = "BLUTRAUSCH x%d  +120 HP" % bloodrush
	defense_ticks = 110

func current_speed() -> float:
	var speed := 5.5
	if weapon_type == "lamp" and weapon_uses > 0:
		speed *= float(active_weapon().speed)
	return speed

func exchange_target() -> void:
	var previous := dummy
	dummy = rival
	rival = previous
	for field in BOT_FIELDS:
		var old = get(field)
		set(field, reserve[field])
		reserve[field] = old

func reset_lab() -> void:
	dummy = mora
	rival = ren
	ren.visible = mode == Mode.MELEE
	ren.position = Vector3(3.8, 0, 3.2)
	replay_delay = 0
	selector.select(mode)
	round_index = 0
	intermission = 0
	dummy.visible = true
	fighter.position = Vector3(-1.25, 0, 0)
	locked = true
	camera_heading = Vector3.RIGHT
	gait = 0.0
	stride = 0.0
	impact = 0.0
	attack_damage = 0
	player_hp = 1000
	enemy_tick = 0
	counter_window = 0
	volt_cooldown = 0
	wall_splat_ticks = 0
	weapon_uses = 0
	weapon_available = true
	for key in pickups.keys():
		pickup_available[key] = true
		pickups[key].position = pickup_home[key]
		pickups[key].visible = true
	for key in pods.keys():
		pod_available[key] = true
		pods[key].position = pod_home[key]
		pods[key].visible = true
	buff_ticks = {"ghost": 0, "iron": 0, "magnet": 0}
	ghost_ready = true
	ghost_cd_ticks = 0
	bloodrush = 0
	shrine_available = true
	shrine_ticks = 0
	overdrive_charge = 0
	overdrive_ticks = 0
	storm_ticks = 0
	storm_radius = 8.5
	enemy_stagger = 0
	enemy_heavy = false
	enemy_attack_count = 0
	enemy_facing = Vector3.LEFT
	stun = 0
	guarding = false
	guard_age = 0
	guard_meter = 100
	guard_rest = 0
	parry_cooldown = 0
	defense_ticks = 0
	dummy.position = Vector3(3.8 if is_duel() else 0.4, 0, 0)
	start("")
	freeze = 0
	flow = 100
	hp = ROUND_HP[0] if mode == Mode.SURVIVAL else 1000
	combo = 0
	air_ticks = 0
	buffer_ticks = 0
	facing = Vector3.RIGHT
	weapon_type = ""
	special_cds = [0, 0, 0]
	invuln_ticks = 0
	counter_stance_ticks = 0
	grab_bonus_ticks = 0
	parry_ready = false
	mark_ticks = 0
	air_dash_ready = false
	hits_done = 0
	last_hit_frame = 0
	rhythm_hits = []
	rhythm_cd = 0
	jinx_stance = false
	feint_sign = 1.0
	sim_tick = 0
	recolor_rig(fighter, Color(char_data().color))
	if mode == Mode.MELEE:
		recolor_rig(mora, Color("#ff547e"))
		recolor_rig(ren, Color("#ffbc53"))
	else:
		recolor_rig(mora, Color(Roster.CHARACTERS[enemy_char].color))
	reserve = {}
	for field in BOT_FIELDS:
		reserve[field] = get(field)
	draw_state()
	update_camera(1.0)

func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	match event.physical_keycode:
		KEY_J: queue("light")
		KEY_K: queue("Heavy")
		KEY_I: queue("Launcher")
		KEY_U: queue_special(1)
		KEY_1: queue_special(0)
		KEY_2: queue_special(1)
		KEY_3: queue_special(2)
		KEY_E: queue("Interact")
		KEY_G: queue("Throw")
		KEY_O: queue("Weapon Break")
		KEY_P: queue("Overdrive")
		KEY_SHIFT: queue("Dash")
		KEY_F1: hud.help = not hud.help
		KEY_F2: toggle_watch()
		KEY_F3:
			for part in lab_bar:
				part.visible = not part.visible
		KEY_Q:
			if mode == Mode.MELEE and reserve.hp > 0 and move.is_empty() and freeze == 0:
				exchange_target()
				counter_window = 0
		KEY_R: reset_lab()
		KEY_ESCAPE: get_tree().change_scene_to_file("res://menu.tscn")
		KEY_TAB: locked = not locked
		KEY_T:
			mode = ((int(mode) + 1) % Mode.size()) as Mode
			reset_lab()

func queue(command: String) -> void:
	buffer = command
	buffer_ticks = 6

func queue_special(index: int) -> void:
	queue("Special:%d" % index)

func _physics_process(delta: float) -> void:
	var axes := Vector2(
		float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A)),
		float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W))
	).normalized()
	if not locked:
		var orbit := float(Input.is_physical_key_pressed(KEY_RIGHT)) - float(Input.is_physical_key_pressed(KEY_LEFT))
		camera_heading = camera_heading.rotated(Vector3.UP, -orbit * delta * 2.4)
	var before := fighter.position
	var direction := camera_heading.cross(Vector3.UP) * axes.x - camera_heading * axes.y
	if spectating:
		demo_step(delta)
	else:
		simulate(direction, delta, Input.is_physical_key_pressed(KEY_L))
	var travel := Vector2(fighter.position.x - before.x, fighter.position.z - before.z).length()
	if freeze == 0:
		gait += travel * 7.0
		stride = move_toward(stride, 0.65 if travel > 0.003 and move.is_empty() else 0.0, delta * 6.0)
	draw_state()
	update_camera(delta)

func start(next: String) -> void:
	if next == "Dash":
		_sfx("dash")
	move = next
	frame = 0
	hit = false
	hits_done = 0
	last_hit_frame = 0

func buffered_special_index(cmd: String) -> int:
	if cmd.begins_with("Special:"):
		return int(cmd.substr(8))
	return special_index_by_name(cmd)

func try_special(index: int) -> bool:
	var specs: Array = char_data().specials
	if index < 0 or index >= specs.size():
		return false
	var spec: Dictionary = specs[index]
	if special_cds[index] > 0:
		return false
	var cost := int(spec.get("cost", 0))
	if flow < cost:
		return false
	flow -= cost
	var cd_ticks: int = roundi(float(spec.get("cooldown", 8.0)) * 60.0)
	special_cds[index] = cd_ticks
	if String(spec.name) == "Volt Upper":
		volt_cooldown = cd_ticks
	var kind: String = spec.get("kind", "")
	if kind == "guard_step":
		var bonus := int(spec.get("guard", 24))
		guard_meter = mini(100, guard_meter + bonus)
		defense_notice = "BODYGUARD +%d GUARD" % bonus
		defense_ticks = 70
	elif kind == "stance":
		counter_stance_ticks = int(spec.get("stance", 20))
	elif kind in ["slip_strike", "high_evade"]:
		invuln_ticks = int(spec.get("invuln", 0))
	if String(spec.name) == "False Start":
		feint_sign = -feint_sign
	if char_name == "Jinx":
		jinx_stance = not jinx_stance
	start(String(spec.name))
	return true

func consume(direction: Vector3) -> bool:
	var light_cancel := hit and move in ["Jab", "Cross", "Air Light", "Weapon Light"]
	if move.is_empty() and buffer == "Overdrive":
		var od: Dictionary = char_data().overdrive
		if overdrive_ticks > 0:
			if char_name == "Ren" and not parry_ready:
				defense_notice = "SILENT FRAME — erst Parry"
				defense_ticks = 70
				return true
			overdrive_ticks = 0
			parry_ready = false
			start(String(od.finisher))
			return true
		if overdrive_charge == 100:
			overdrive_charge = 0
			overdrive_ticks = int(od.ticks)
			parry_ready = false
			_sfx("overdrive")
			return true
	if move.is_empty() and buffer == "Interact":
		return true if try_interact() else false
	if move.is_empty() and buffer == "Throw" and weapon_type == "sign" and weapon_uses > 0:
		start("Sign Throw")
		return true
	if move.is_empty() and buffer == "Weapon Break" and weapon_uses in [1, 2]:
		start("Weapon Break")
		return true
	if buffer == "Dash" and (move.is_empty() or light_cancel):
		var cost := 25 if light_cancel else 20
		if char_name == "Yuna" and air_dash_ready and air_ticks > 0:
			cost = 10
			air_dash_ready = false
		if ghost_ready and int(buff_ticks.get("ghost", 0)) > 0:
			cost = maxi(0, cost - 10)
			ghost_ready = false
			ghost_cd_ticks = 300
		if flow < cost:
			return false
		flow -= cost
		dash_direction = direction if direction != Vector3.ZERO else -facing
		combo = 0
		start("Dash")
		return true
	var special_idx := buffered_special_index(buffer)
	if special_idx >= 0 and (move.is_empty() or (light_cancel and move != "Air Light")):
		return try_special(special_idx)
	if move.is_empty():
		match buffer:
			"light":
				if counter_window > 0:
					counter_window = 0
					start("Counter")
				else:
					start("Weapon Light" if weapon_uses > 0 else "Jab")
			"Heavy": start("Weapon Heavy" if weapon_uses > 0 else "Heavy")
			"Launcher": start(buffer)
			_: return false
		return true
	if hit:
		if move == "Jab" and buffer == "light":
			start("Cross")
		elif move == "Cross" and buffer == "Launcher":
			start("Launcher")
		elif move in ["Launcher", "Volt Upper", "Rising Heel"] and buffer == "light" and air_ticks > 0:
			start("Air Light")
		else:
			return false
		return true
	return false

func simulate(direction: Vector3, delta: float, block := false) -> void:
	if mode == Mode.MELEE:
		if hp <= 0 and reserve.hp > 0:
			dummy.hide()
			exchange_target()
			combo = 0
			counter_window = 0
		if reserve.hp <= 0:
			rival.hide()
		if hp <= 0:
			return
		if player_hp <= 0:
			if reserve.hp > 0:
				run_opponent(delta)
				exchange_target()
				run_opponent(delta)
				exchange_target()
			return
	if mode == Mode.SURVIVAL:
		if player_hp == 0:
			return
		if hp == 0:
			if round_index == ROUND_HP.size() - 1:
				return
			advance_round()
			return
	if mode in [Mode.STORM, Mode.SURVIVAL]:
		update_storm()
	if shrine_ticks > 0:
		shrine_ticks -= 1
	if overdrive_ticks > 0:
		overdrive_ticks -= 1
	if freeze > 0:
		freeze -= 1
		return
	if wall_splat_ticks > 0:
		wall_splat_ticks -= 1
	if counter_window > 0:
		counter_window -= 1
	if volt_cooldown > 0:
		volt_cooldown -= 1
	sim_tick += 1
	for cd_index in range(special_cds.size()):
		if special_cds[cd_index] > 0:
			special_cds[cd_index] -= 1
	if invuln_ticks > 0:
		invuln_ticks -= 1
	if counter_stance_ticks > 0:
		counter_stance_ticks -= 1
	if grab_bonus_ticks > 0:
		grab_bonus_ticks -= 1
	if mark_ticks > 0:
		mark_ticks -= 1
	if rhythm_cd > 0:
		rhythm_cd -= 1
	if rhythm_hits.size() > 0:
		var kept: Array = []
		for entry in rhythm_hits:
			if sim_tick - int(entry[1]) <= 240:
				kept.append(entry)
		rhythm_hits = kept
	for buff_key in buff_ticks.keys():
		if int(buff_ticks[buff_key]) > 0:
			buff_ticks[buff_key] = int(buff_ticks[buff_key]) - 1
	if ghost_cd_ticks > 0:
		ghost_cd_ticks -= 1
		if ghost_cd_ticks == 0:
			ghost_ready = true
	if parry_cooldown > 0:
		parry_cooldown -= 1
	if defense_ticks > 0:
		defense_ticks -= 1
	if stun > 0:
		stun -= 1
	var can_guard := block and move.is_empty() and stun == 0 and player_hp > 0
	if can_guard:
		guard_age = guard_age + 1 if guarding else 1
	guarding = can_guard
	if guarding:
		guard_rest = 0
	else:
		guard_rest += 1
		if guard_rest >= 90 and guard_rest % 3 == 0:
			guard_meter = mini(100, guard_meter + 1)
	if move.is_empty():
		var toward := dummy.position - fighter.position
		toward.y = 0.0
		if locked and toward.length_squared() > 0.01:
			facing = toward.normalized()
		elif direction != Vector3.ZERO:
			facing = direction
		flow = mini(100, flow + int(Engine.get_physics_frames() % 10 == 0))
	if buffer_ticks > 0:
		var allowed := not guarding and stun == 0 and player_hp > 0
		buffer_ticks = 0 if allowed and consume(direction) else buffer_ticks - 1
	if air_ticks > 0:
		air_ticks -= 1
	dummy.position.y = ground_height(dummy.position) + sin(PI * float(air_ticks) / 42.0) * 1.4
	fighter.position.y = dummy.position.y if move == "Air Light" else ground_height(fighter.position)
	if move.is_empty() and stun == 0 and player_hp > 0:
		fighter.position += direction * delta * (2.0 if guarding else current_speed())
	elif move == "Dash" and frame < 12:
		fighter.position += dash_direction * delta * 20.0
	elif not move.is_empty():
		var step_spec := special_info(move)
		if not step_spec.is_empty():
			var step_kind: String = step_spec.get("kind", "")
			var step_data: Array = move_data(move)
			var step_end: int = int(step_data[0]) + int(step_data[1])
			if step_kind == "feint" and frame < 8:
				fighter.position += facing.cross(Vector3.UP) * feint_sign * (1.4 / 8.0)
			elif step_kind in ["slip_strike", "roll_kick", "high_evade"] and frame < step_end:
				var lunge := float(step_spec.get("lunge", 2.0))
				fighter.position += facing * (lunge / float(maxi(step_end, 1)))
			elif step_kind == "rush" and frame < step_end:
				fighter.position += facing * (0.6 / float(maxi(step_end, 1)))
	fighter.position.x = clampf(fighter.position.x, -9.0, 9.0)
	fighter.position.z = clampf(fighter.position.z, -6.5, 6.5)
	var separation := fighter.position - dummy.position
	separation.y = 0.0
	if separation.length_squared() < 0.72 * 0.72:
		var outward := separation.normalized() if separation.length_squared() > 0.0001 else -facing
		fighter.position.x = dummy.position.x + outward.x * 0.72
		fighter.position.z = dummy.position.z + outward.z * 0.72
	if int(buff_ticks.get("magnet", 0)) > 0:
		update_magnet(delta)
	run_opponent(delta)
	if mode == Mode.MELEE and reserve.hp > 0 and player_hp > 0:
		exchange_target()
		if air_ticks > 0:
			air_ticks -= 1
		dummy.position.y = ground_height(dummy.position) + sin(PI * float(air_ticks) / 42.0) * 1.4
		run_opponent(delta)
		dummy.rotation.y = atan2(enemy_facing.x, enemy_facing.z)
		dummy.find_child("RightGlove", true, false).position.z = 0.9 if enemy_tick in range(39, 44) else 0.30
		exchange_target()
	if move.is_empty():
		return
	var data: Array = move_data(move)
	var spec := special_info(move)
	var kind: String = spec.get("kind", "")
	frame += 1
	if move == "Weapon Break" and frame == int(data[0]) + 1:
		weapon_uses = 0
		impact = 1.0
		flash_at = fighter.position + facing * 1.2 + Vector3.UP
	if kind == "crossup" and frame == int(data[0]) + 1 and hp > 0:
		var to_self := fighter.position - dummy.position
		to_self.y = 0.0
		if to_self.length() < 4.5:
			var side := to_self.normalized() if to_self.length() > 0.05 else -facing
			fighter.position = dummy.position - side * 1.25
			fighter.position.y = ground_height(fighter.position)
			facing = side
			impact = 1.0
			flash_at = dummy.position + Vector3.UP * 1.24
	if move == "Sign Throw" and frame == int(data[0]) + 1:
		weapon_uses = 0
		weapon_type = ""
		impact = 1.0
		flash_at = fighter.position + facing * 1.4 + Vector3.UP * 1.2
	var offset := dummy.position - fighter.position
	var flat := Vector3(offset.x, 0, offset.z)
	var multi: bool = kind == "rush" or (kind == "multi" and int(spec.get("hits", 1)) > 1)
	var active: bool = frame > int(data[0]) and frame <= int(data[0]) + int(data[1])
	var can_hit: bool = active and hp > 0 and int(data[3]) > 0
	if can_hit and multi:
		can_hit = hits_done < int(spec.get("hits", 1)) and (hits_done == 0 or frame - last_hit_frame >= int(spec.get("interval", 6)))
	elif can_hit:
		can_hit = not hit
	if can_hit:
		var in_range: bool = flat.length() <= reach_for(move) and absf(offset.y) < 0.85
		if kind != "aoe":
			in_range = in_range and flat.dot(facing) >= 0.0
		if in_range:
			hit = true
			hits_done += 1
			last_hit_frame = frame
			var base_damage := int(data[3])
			if kind == "multi" and spec.has("hit_damages"):
				var damages: Array = spec.hit_damages
				base_damage = int(damages[mini(hits_done - 1, damages.size() - 1)])
			if char_name == "Ren" and mark_ticks > 0:
				base_damage = int(round(float(base_damage) * 1.15))
			if char_name == "Jinx" and move == "Heavy" and jinx_stance:
				base_damage = int(round(float(base_damage) * 1.1))
			if bloodrush > 0:
				base_damage = int(round(float(base_damage) * (1.0 + 0.02 * bloodrush)))
			var scale := 100 - combo * 10 if combo < 3 else maxi(30, 70 - (combo - 3) * 5)
			attack_damage = mini(hp, floori(float(base_damage * scale) / 100.0))
			hp -= attack_damage
			if hp == 0:
				register_ko()
			impact = 1.0
			flash_at = dummy.position + Vector3.UP * 1.24
			_sfx("hit_heavy" if int(data[4]) >= 4 else "hit")
			_burst(dummy.position + Vector3.UP * 1.24, Color("#ff668a") if int(data[4]) >= 4 else Color("#ffd577"), 20 if int(data[4]) >= 4 else 11, 8.5 if int(data[4]) >= 4 else 5.5, 0.48 if int(data[4]) >= 4 else 0.36)
			enemy_tick = 0
			if kind not in ["rush", "multi"]:
				enemy_stagger = maxi(enemy_stagger, 14)
			combo += 1
			var gained := 8 if int(data[4]) >= 4 else 4
			if shrine_ticks > 0:
				gained += floori(float(gained) * 0.25)
			if overdrive_ticks > 0:
				if char_name == "Kai":
					gained += 3
			elif move != String(char_data().overdrive.finisher):
				overdrive_charge = mini(100, overdrive_charge + 12)
			if bloodrush > 0:
				gained += floori(float(gained) * 0.02 * bloodrush)
			flow = mini(100, flow + gained)
			if move in ["Weapon Light", "Weapon Heavy"]:
				weapon_uses -= 1
			if move == "Weapon Heavy" and float(active_weapon().knockback) > 0.0:
				knock_back_dummy(float(active_weapon().knockback))
			freeze = int(data[4])
			if move in ["Launcher", "Volt Upper"] or bool(spec.get("launcher", false)):
				air_ticks = 36 if move == "Rising Heel" else 41
			if char_name == "Kai":
				rhythm_hits.append([move, sim_tick])
				if rhythm_cd == 0 and rhythm_hits.size() >= 3:
					var distinct: Array = []
					for entry in rhythm_hits:
						if not distinct.has(entry[0]):
							distinct.append(entry[0])
					if distinct.size() >= 3:
						flow = mini(100, flow + 10)
						rhythm_cd = 360
						rhythm_hits = []
						defense_notice = "RHYTHMUS +10 Flow"
						defense_ticks = 50
			if char_name == "Yuna" and move in ["Air Light", "Air Spike"]:
				air_dash_ready = true
			if kind == "chain_pull":
				var pull_dir := flat.normalized() if flat.length() > 0.05 else facing
				var target_pos := fighter.position + pull_dir * 1.2
				dummy.position.x = clampf(target_pos.x, -9.0, 9.0)
				dummy.position.z = clampf(target_pos.z, -6.5, 6.5)
			if char_name == "Mora" and kind in ["grab", "chain_pull"]:
				grab_bonus_ticks = 0
	if int(frame) >= int(data[0]) + int(data[1]) + int(data[2]):
		start("")
		combo = 0

func advance_round() -> void:
	if intermission == 0:
		start("")
		combo = 0
		freeze = 0
		air_ticks = 0
		dummy.hide()
		player_hp = mini(1000, player_hp + 120)
		flow = mini(100, flow + 20)
	intermission += 1
	if intermission < 90:
		return
	round_index += 1
	intermission = 0
	hp = ROUND_HP[round_index]
	var spawn_direction := -Vector3(fighter.position.x, 0, fighter.position.z).normalized()
	if spawn_direction.length_squared() < 0.1:
		spawn_direction = Vector3.RIGHT
	dummy.position = spawn_direction * minf(storm_radius * 0.8, 4.0)
	dummy.position.y = ground_height(dummy.position)
	dummy.show()
	enemy_tick = 0
	enemy_attack_count = round_index
	enemy_heavy = round_index % 2 == 1
	enemy_stagger = 0
	wall_splat_ticks = 0
	counter_window = 0
	buffer_ticks = 0
	defense_ticks = 0

func knock_back_dummy(distance := 1.2) -> void:
	var destination := dummy.position + facing * distance
	dummy.position.x = clampf(destination.x, -9.0, 9.0)
	dummy.position.z = clampf(destination.z, -6.5, 6.5)
	if not is_equal_approx(dummy.position.x, destination.x) or not is_equal_approx(dummy.position.z, destination.z):
		wall_splat_ticks = 42
		enemy_stagger = maxi(enemy_stagger, wall_splat_ticks)
		var collision_damage := mini(hp, 30)
		hp -= collision_damage
		if hp == 0:
			register_ko()
		attack_damage += collision_damage
		flash_at = dummy.position + Vector3.UP * 1.24

func is_duel() -> bool:
	return mode in [Mode.DUEL, Mode.STORM, Mode.SURVIVAL, Mode.MELEE]

func special_info(move_name: String) -> Dictionary:
	for spec in char_data().specials:
		if String(spec.name) == move_name:
			return spec
	var od: Dictionary = char_data().overdrive
	if String(od.finisher) == move_name:
		return od
	return {}

func special_index_by_name(move_name: String) -> int:
	var specs: Array = char_data().specials
	for index in range(specs.size()):
		if String(specs[index].name) == move_name:
			return index
	return -1

func active_weapon() -> Dictionary:
	var key := weapon_type if weapon_type != "" else "bat"
	return Roster.WEAPONS[key]

func move_data(name: String) -> Array:
	if name == "Weapon Light":
		return active_weapon().light
	if name == "Weapon Heavy":
		return active_weapon().heavy
	if name == "Weapon Break":
		return active_weapon().finisher
	return MOVES[name]

func reach_for(attack: String) -> float:
	var spec := special_info(attack)
	if not spec.is_empty():
		var kind: String = spec.get("kind", "")
		if kind in ["stance", "feint", "guard_step"]:
			return 0.0
		var reach := float(spec.get("reach", 0.0))
		if reach > 0.0:
			if char_name == "Mora" and kind in ["grab", "chain_pull"] and grab_bonus_ticks > 0:
				reach += 0.5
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
		return float(active_weapon().reach)
	if attack == "Sign Throw":
		return 8.0
	if attack == "Redline Finish":
		return 2.65
	if attack == "Counter":
		return 2.45
	if attack in ["Heavy", "Launcher"] and char_name == "Jinx":
		return 2.5 if jinx_stance else 1.75
	return 2.0

func update_storm() -> void:
	if hp == 0 or player_hp == 0:
		return
	storm_ticks += 1
	storm_radius = lerpf(8.5, 2.1, clampf(float(storm_ticks - 600) / 2400.0, 0, 1))
	if storm_ticks % 30 != 0:
		return
	if Vector2(fighter.position.x, fighter.position.z).length() > storm_radius:
		player_hp = maxi(0, player_hp - (21 if int(buff_ticks.get("iron", 0)) > 0 else 25))
		if player_hp == 0:
			start("")
	if Vector2(dummy.position.x, dummy.position.z).length() > storm_radius:
		hp = maxi(0, hp - 25)

func enemy_specials() -> Array:
	var result: Array = []
	if not Roster.CHARACTERS.has(enemy_char):
		return result
	for spec in Roster.CHARACTERS[enemy_char].specials:
		var kind: String = spec.get("kind", "")
		if kind in ["stance", "feint", "guard_step"]:
			continue
		result.append(spec)
	return result

# Der dritte Angriff jedes Zyklus ist ein Charakter-Special des gewählten Gegners.
func enemy_special() -> Dictionary:
	if not is_duel() or not enemy_heavy:
		return {}
	var list := enemy_specials()
	if list.is_empty():
		return {}
	var idx := int(maxi(0, enemy_attack_count - 2) / 3) % list.size()
	return list[idx]

func enemy_special_name() -> String:
	var spec := enemy_special()
	return String(spec.name) if not spec.is_empty() else ""

func enemy_attack_damage() -> int:
	var spec := enemy_special()
	if not spec.is_empty() and MOVES.has(String(spec.name)):
		return int(MOVES[String(spec.name)][3])
	return 155 if enemy_heavy else 95

func run_opponent(delta: float) -> void:
	if mode == Mode.COMBO or hp == 0 or (player_hp == 0 and mode != Mode.MELEE) or air_ticks > 0:
		enemy_tick = 0
		return
	if enemy_stagger > 0:
		enemy_stagger -= 1
		return
	var prey := fighter
	if mode == Mode.MELEE and reserve.hp > 0 and (player_hp == 0 or dummy.position.distance_squared_to(rival.position) < dummy.position.distance_squared_to(fighter.position)):
		prey = rival
	var toward := dummy.position - prey.position
	var flat := Vector3(toward.x, 0, toward.z)
	var windup_start := 75
	var impact_tick := 105
	var recovery_end := 157
	if is_duel():
		windup_start = 18
		impact_tick = 52 if enemy_heavy else 39
		recovery_end = impact_tick + (47 if enemy_heavy else 31)
		if enemy_tick < windup_start and flat.length() > 1.86:
			enemy_tick = 0
			dummy.position -= flat.normalized() * minf(delta * 3.7, flat.length() - 1.85)
			return
	elif enemy_tick < windup_start and toward.length() > 2.45:
		enemy_tick = 0
		return
	if enemy_tick < windup_start and flat.length_squared() > 0.01:
		enemy_facing = -flat.normalized()
	enemy_tick += 1
	if enemy_tick == impact_tick:
		var in_arc := mode == Mode.DEFENSE or enemy_facing.dot(-flat.normalized()) > (0.5 if enemy_heavy else 0.72)
		var max_range := 2.45
		var special := enemy_special()
		if not special.is_empty():
			max_range = maxf(max_range, float(special.get("reach", 0.0)))
		if in_arc and flat.length() <= max_range and absf(toward.y) < 0.85:
			if prey == rival:
				reserve.hp = maxi(0, int(reserve.hp) - enemy_attack_damage())
				reserve.enemy_stagger = 12
			else:
				resolve_opponent_hit(toward)
	if enemy_tick >= recovery_end:
		enemy_tick = 0
		enemy_attack_count += 1
		enemy_heavy = is_duel() and enemy_attack_count % 3 == 2

func resolve_opponent_hit(toward: Vector3) -> void:
	if counter_stance_ticks > 0:
		counter_stance_ticks = 0
		start("")
		enemy_tick = 0
		enemy_stagger = maxi(enemy_stagger, 25)
		var counter_damage := mini(hp, 110)
		hp -= counter_damage
		attack_damage = counter_damage
		impact = 1.0
		flash_at = dummy.position + Vector3.UP * 1.24
		flow = mini(100, flow + 8)
		freeze = 4
		defense_notice = "PALM REVERSAL — Konter!"
		defense_ticks = 70
		return
	if invuln_ticks > 0:
		defense_notice = "AUSGEWICHEN"
		defense_ticks = 70
		return
	var special := enemy_special()
	var special_name := enemy_special_name()
	var unblockable := not special.is_empty() and String(special.get("kind", "")) == "grab"
	var front_block := guarding and not unblockable and toward.normalized().dot(facing) >= 0.34
	if front_block and guard_age <= 4 and parry_cooldown == 0:
		parry_cooldown = 24
		counter_window = 13
		enemy_stagger = 25
		enemy_tick = 0
		flow = mini(100, flow + 12)
		freeze = 4
		_sfx("parry")
		_burst(fighter.position + Vector3.UP * 1.2, Color("#69f6db"), 24, 8.5, 0.5)
		defense_notice = "PARRY — J für Konter"
		if char_name == "Ren":
			guard_meter = mini(100, guard_meter + 6)
			mark_ticks = 120
			if overdrive_ticks > 0:
				parry_ready = true
			defense_notice = "PARRY — KLARER BLICK"
	elif front_block:
		_sfx("block")
		_burst(fighter.position + Vector3.UP * 1.1, Color("#ffca65"), 9, 4.5, 0.3)
		guard_meter = maxi(0, guard_meter - (30 if enemy_heavy else 12))
		defense_notice = "GEBLOCKT — " + special_name if special_name != "" else "GEBLOCKT"
		if char_name == "Mora" and enemy_heavy:
			grab_bonus_ticks = 180
			defense_notice = "GEBLOCKT — GEGENGEWICHT"
		if guard_meter == 0:
			stun = 36
			guarding = false
			guard_rest = 0
			defense_notice = "DECKUNG GEBROCHEN"
	elif move == "Dash" and frame >= 4 and frame <= 11:
		if frame <= 7:
			flow = mini(100, flow + 12)
			counter_window = 13
			enemy_stagger = 24
			start("")
			defense_notice = "PERFEKT AUSGEWICHEN"
			if char_name == "Ren":
				guard_meter = mini(100, guard_meter + 6)
				mark_ticks = 120
		else:
			defense_notice = "AUSGEWICHEN"
	else:
		_sfx("hit_heavy" if enemy_heavy else "hit")
		var incoming := enemy_attack_damage()
		if int(buff_ticks.get("iron", 0)) > 0:
			incoming = floori(float(incoming) * 0.85)
		player_hp = maxi(0, player_hp - incoming)
		start("")
		stun = 29 if enemy_heavy else 21
		combo = 0
		defense_notice = "GETROFFEN — " + special_name if special_name != "" else "GETROFFEN"
	defense_ticks = 70

func update_camera(delta: float) -> void:
	var direction := dummy.position - fighter.position
	direction.y = 0.0
	if locked and direction.length_squared() > 0.05:
		var goal := direction.normalized()
		var angle := lerp_angle(atan2(camera_heading.x, camera_heading.z),
			atan2(goal.x, goal.z), minf(delta * 6.0, 1.0))
		camera_heading = Vector3(sin(angle), 0, cos(angle))
	var shoulder := camera_heading.cross(Vector3.UP)
	var center := fighter.position
	center.y = ground_height(center)
	var desired := center - camera_heading * 5.2 + shoulder * 1.45 + Vector3.UP * 3.25
	camera.position = camera.position.lerp(desired, minf(delta * 8.0, 1.0))
	impact = move_toward(impact, 0.0, delta * 5.5)
	var aim := center + camera_heading * 1.9 + Vector3.UP * 1.15
	aim += shoulder * sin(impact * 38.0) * impact * 0.075
	camera.look_at(aim)

func draw_state() -> void:
	watch.text = "Selbst spielen" if spectating else "Duell ansehen"
	for key in pickups.keys():
		pickups[key].visible = bool(pickup_available.get(key, false))
	for key in pods.keys():
		pods[key].visible = bool(pod_available.get(key, false))
	bat_equipped.visible = weapon_uses > 0
	if bat_equipped.visible:
		var color := Color("#ff852e") if weapon_uses <= 2 else Color(active_weapon().color)
		bat_equipped.material_override.set_shader_parameter("ink", color)
		bat_equipped.scale = weapon_scale(weapon_type if weapon_type != "" else "bat")
	shrine.visible = shrine_available
	storm_ring.visible = mode in [Mode.STORM, Mode.SURVIVAL]
	storm_ring.scale = Vector3(storm_radius, 1.0, storm_radius)
	var reach := 0.31
	var lift := 0.0
	if not move.is_empty() and move != "Dash":
		var data: Array = move_data(move)
		if frame <= data[0]:
			reach -= 0.16 * float(frame) / float(maxi(int(data[0]), 1))
		elif frame <= data[0] + data[1]:
			reach = 1.15
			lift = 0.45 if (move in ["Launcher", "Volt Upper"] or bool(special_info(move).get("launcher", false))) else 0.0
		else:
			reach += 0.48 * maxf(0.0, 1.0 - float(frame - data[0] - data[1]) / 8.0)
	fighter.rotation.y = atan2(facing.x, facing.z)
	fighter.find_child("LeftLeg", true, false).rotation.x = sin(gait) * stride
	fighter.find_child("RightLeg", true, false).rotation.x = -sin(gait) * stride
	var f_arm_r: Node3D = fighter.find_child("RightArm", true, false)
	var f_arm_l: Node3D = fighter.find_child("LeftArm", true, false)
	if f_arm_r != null:
		f_arm_r.rotation.x = (-0.95 if move != "" and frame >= 4 else (0.25 if move != "" else sin(gait) * stride * 0.9))
	if f_arm_l != null:
		f_arm_l.rotation.x = 0.25 if move != "" else -sin(gait) * stride * 0.9
	var f_head: Node3D = fighter.find_child("Head", true, false)
	if f_head != null:
		f_head.rotation.x = 0.05 * sin(sim_tick * 0.035) + (0.1 if move != "" else 0.0)
	dummy.rotation.y = atan2(fighter.position.x - dummy.position.x, fighter.position.z - dummy.position.z)
	var windup_start := 18 if is_duel() else 75
	var impact_tick := (52 if enemy_heavy else 39) if is_duel() else 105
	var windup := enemy_tick >= windup_start and enemy_tick < impact_tick
	if is_duel() and enemy_tick > 0:
		dummy.rotation.y = atan2(enemy_facing.x, enemy_facing.z)
	dummy.rotation.x = -impact * 0.18 + (0.20 if windup else 0.0)
	dummy.find_child("RightGlove", true, false).position.z = 0.12 if windup else (0.87 if enemy_tick >= impact_tick and enemy_tick < impact_tick + 5 else 0.30)
	warning_ring.visible = windup
	if windup:
		var color := Color("#ff5077") if enemy_heavy else Color("#ff9a4f")
		if not enemy_special().is_empty():
			color = enemy_color()
		warning_ring.material_override.set_shader_parameter("ink", color)
	warning_ring.position = Vector3(dummy.position.x, 0.04, dummy.position.z)
	warning_ring.scale = Vector3.ONE * (1.0 + float(maxi(enemy_tick - windup_start, 0)) * 0.012)
	glove.position = Vector3(-0.03, -0.09 + lift + (0.32 if guarding else 0.0), (reach if move != "Cross" else 0.31) - 0.02)
	var left: Node3D = fighter.find_child("LeftGlove", true, false)
	left.position = Vector3(0.03, 0.22 if guarding else -0.10, (reach if move == "Cross" else 0.30) - 0.02)
	flash.visible = impact > 0.05
	flash.position = flash_at
	flash.rotation.y = camera.rotation.y
	var dramatic := move in ["Weapon Break", "Redline Finish"] or not special_info(move).is_empty()
	flash.scale = Vector3.ONE * (1.45 - impact * 0.7) * (2.1 if dramatic else 1.0)
	camera.fov = lerpf(camera.fov, 55.0 if overdrive_ticks > 0 else 58.0, 0.12)
	if speedlines != null:
		var speed_intensity := impact * 0.85
		if not char_data().is_empty() and move == String(char_data().overdrive.finisher):
			speed_intensity += 0.35
		speedlines.material.set_shader_parameter("intensity", clampf(speed_intensity, 0.0, 1.0))
	var action := move if not move.is_empty() else ("Block" if guarding else "Neutral")
	var feedback := ""
	if player_hp == 0:
		feedback = "  ·  K.O. — R zum Neustart"
	elif intermission > 0:
		feedback = "  ·  Runde gewonnen! +120 HP"
	elif hp == 0:
		feedback = "  ·  SIEG — R zum Neustart"
	elif wall_splat_ticks > 0:
		feedback = "  ·  WANDTREFFER"
	elif defense_ticks > 0:
		feedback = "  ·  " + defense_notice
	elif impact > 0.05:
		feedback = "  ·  Treffer −%d" % attack_damage
	hud.notice = feedback.trim_prefix("  ·  ")
	if mode == Mode.MELEE and player_hp <= 0 and mini(hp, reserve.hp) == 0:
		hud.notice = "Sieg: %s" % ("Mora" if (dummy == mora) == (hp > 0) else "Ren")
	if mode == Mode.SURVIVAL and hud.notice.is_empty():
		hud.notice = "Runde %d / 4" % (round_index + 1)
	hud.queue_redraw()
