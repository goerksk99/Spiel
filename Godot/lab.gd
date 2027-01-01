extends Node3D

# Startup, active, recovery, damage, hit stop.
const MOVES := {
	"Jab": [7, 3, 14, 45, 2],
	"Cross": [9, 3, 17, 55, 2],
	"Launcher": [18, 3, 27, 75, 4],
	"Air Light": [8, 3, 15, 40, 2],
	"Heavy": [20, 4, 28, 120, 4],
	"Dash": [0, 0, 24, 0, 0],
	"Counter": [8, 3, 18, 135, 4],
	"Volt Upper": [13, 4, 25, 105, 4],
	"Bat Light": [10, 4, 17, 60, 2],
	"Bat Heavy": [24, 4, 29, 130, 4],
	"Weapon Break": [38, 4, 39, 220, 6],
	"Redline Finish": [30, 4, 32, 180, 6],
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
var hud: Label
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

func _ready() -> void:
	build_courtyard()
	fighter = robot(Color("#49f0e2"), false)
	dummy = robot(Color("#ff547e"), true)
	mora = dummy
	ren = robot(Color("#ffbc53"), false)
	glove = fighter.get_node("RightGlove")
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
	bat_pickup = Node3D.new()
	add_child(bat_pickup)
	bat_pickup.position = BAT_SPAWN
	box(bat_pickup, Vector3.ZERO, Vector3(0.9, 0.09, 0.12), Color("#e8cb68"))
	box(bat_pickup, Vector3.DOWN * 0.055, Vector3(1.3, 0.08, 0.6), Color("#427078"))
	bat_equipped = box(glove, Vector3(0, 0.27, 0.06), Vector3(0.10, 0.78, 0.10), Color("#e8cb68"))
	bat_equipped.rotation.x = 0.58
	shrine = box(self, SHRINE_SPAWN + Vector3.UP * 0.45, Vector3(0.55, 0.9, 0.55), Color("#62e2b9"))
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
	hud = Label.new()
	hud.position = Vector2(28, 22)
	hud.add_theme_font_size_override("font_size", 19)
	var panel := StyleBoxFlat.new()
	panel.bg_color = Color("#101424dd")
	panel.border_color = Color("#47c8c0")
	panel.border_width_left = 3
	panel.content_margin_left = 15
	panel.content_margin_right = 20
	panel.content_margin_top = 10
	panel.content_margin_bottom = 10
	hud.add_theme_stylebox_override("normal", panel)
	overlay.add_child(hud)
	var controls := HBoxContainer.new()
	overlay.add_child(controls)
	controls.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	controls.position = Vector2(28, 622)
	controls.add_child(selector)
	for title in ["Kombo", "Abwehr", "Duell", "Sturmduell", "Survival", "Free-for-All"]:
		selector.add_item(title)
	selector.item_selected.connect(select_mode)
	controls.add_child(watch)
	watch.pressed.connect(toggle_watch)
	reset_lab()
	if "--demo" in OS.get_cmdline_user_args():
		toggle_watch()

func select_mode(index: int) -> void:
	mode = index as Mode
	reset_lab()
	selector.release_focus()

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
		queue("light" if counter_window > 0 or volt_cooldown > 0 or flow < 25 else "Volt Upper")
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
	var material := ShaderMaterial.new()
	material.shader = TOON
	material.set_shader_parameter("ink", color)
	part.material_override = material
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
	var material := ShaderMaterial.new()
	material.shader = TOON
	material.set_shader_parameter("ink", color)
	part.material_override = material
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

func robot(color: Color, armored: bool) -> Node3D:
	var model := Node3D.new()
	add_child(model)
	var cloth := Color("#223049") if not armored else Color("#422a40")
	var skin := Color("#d49c79") if not armored else Color("#897291")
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
	return model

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
		KEY_U: queue("Volt Upper")
		KEY_E: queue("Interact")
		KEY_O: queue("Weapon Break")
		KEY_P: queue("Overdrive")
		KEY_SHIFT: queue("Dash")
		KEY_F2: toggle_watch()
		KEY_Q:
			if mode == Mode.MELEE and reserve.hp > 0 and move.is_empty() and freeze == 0:
				exchange_target()
				counter_window = 0
		KEY_R: reset_lab()
		KEY_TAB: locked = not locked
		KEY_T:
			mode = ((int(mode) + 1) % Mode.size()) as Mode
			reset_lab()

func queue(command: String) -> void:
	buffer = command
	buffer_ticks = 6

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
	move = next
	frame = 0
	hit = false

func consume(direction: Vector3) -> bool:
	var light_cancel := hit and move in ["Jab", "Cross", "Air Light", "Bat Light"]
	if move.is_empty() and buffer == "Overdrive":
		if overdrive_ticks > 0:
			overdrive_ticks = 0
			start("Redline Finish")
			return true
		if overdrive_charge == 100:
			overdrive_charge = 0
			overdrive_ticks = 480
			return true
	if move.is_empty() and buffer == "Interact":
		if weapon_available and fighter.position.distance_to(BAT_SPAWN) < 1.3:
			weapon_available = false
			weapon_uses = 10
			return true
		if shrine_available and fighter.position.distance_to(SHRINE_SPAWN) < 1.3:
			shrine_available = false
			shrine_ticks = 1200
			return true
	if move.is_empty() and buffer == "Weapon Break" and weapon_uses in [1, 2]:
		start("Weapon Break")
		return true
	if buffer == "Dash" and (move.is_empty() or light_cancel):
		var cost := 25 if light_cancel else 20
		if flow < cost:
			return false
		flow -= cost
		dash_direction = direction if direction != Vector3.ZERO else -facing
		combo = 0
		start("Dash")
		return true
	if buffer == "Volt Upper" and (move.is_empty() or (light_cancel and move != "Air Light")):
		if flow < 25 or volt_cooldown > 0:
			return false
		flow -= 25
		volt_cooldown = 480
		start("Volt Upper")
		return true
	if move.is_empty():
		match buffer:
			"light":
				if counter_window > 0:
					counter_window = 0
					start("Counter")
				else:
					start("Bat Light" if weapon_uses > 0 else "Jab")
			"Heavy": start("Bat Heavy" if weapon_uses > 0 else "Heavy")
			"Launcher": start(buffer)
			_: return false
		return true
	if hit:
		if move == "Jab" and buffer == "light":
			start("Cross")
		elif move == "Cross" and buffer == "Launcher":
			start("Launcher")
		elif move in ["Launcher", "Volt Upper"] and buffer == "light" and air_ticks > 0:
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
		fighter.position += direction * delta * (2.0 if guarding else 5.5)
	elif move == "Dash" and frame < 12:
		fighter.position += dash_direction * delta * 20.0
	fighter.position.x = clampf(fighter.position.x, -9.0, 9.0)
	fighter.position.z = clampf(fighter.position.z, -6.5, 6.5)
	var separation := fighter.position - dummy.position
	separation.y = 0.0
	if separation.length_squared() < 0.72 * 0.72:
		var outward := separation.normalized() if separation.length_squared() > 0.0001 else -facing
		fighter.position.x = dummy.position.x + outward.x * 0.72
		fighter.position.z = dummy.position.z + outward.z * 0.72
	run_opponent(delta)
	if mode == Mode.MELEE and reserve.hp > 0 and player_hp > 0:
		exchange_target()
		if air_ticks > 0:
			air_ticks -= 1
		dummy.position.y = ground_height(dummy.position) + sin(PI * float(air_ticks) / 42.0) * 1.4
		run_opponent(delta)
		dummy.rotation.y = atan2(enemy_facing.x, enemy_facing.z)
		dummy.get_node("RightGlove").position.z = 0.9 if enemy_tick in range(39, 44) else 0.31
		exchange_target()
	if move.is_empty():
		return
	var data: Array = MOVES[move]
	frame += 1
	if move == "Weapon Break" and frame == data[0] + 1:
		weapon_uses = 0
		impact = 1.0
		flash_at = fighter.position + facing * 1.2 + Vector3.UP
	var offset := dummy.position - fighter.position
	var flat := Vector3(offset.x, 0, offset.z)
	if not hit and hp > 0 and frame > data[0] and frame <= data[0] + data[1]:
		if flat.length() <= reach_for(move) and flat.dot(facing) >= 0.0 and absf(offset.y) < 0.85:
			hit = true
			var scale := 100 - combo * 10 if combo < 3 else maxi(30, 70 - (combo - 3) * 5)
			attack_damage = mini(hp, floori(float(data[3] * scale) / 100.0))
			hp -= attack_damage
			impact = 1.0
			flash_at = dummy.position + Vector3.UP * 1.24
			enemy_tick = 0
			enemy_stagger = maxi(enemy_stagger, 14)
			combo += 1
			var gained := 8 if data[4] >= 4 else 4
			if shrine_ticks > 0:
				gained += floori(float(gained) * 0.25)
			if overdrive_ticks > 0:
				gained += 3
			elif move != "Redline Finish":
				overdrive_charge = mini(100, overdrive_charge + 12)
			flow = mini(100, flow + gained)
			if move in ["Bat Light", "Bat Heavy"]:
				weapon_uses -= 1
			if move == "Bat Heavy":
				knock_back_dummy()
			freeze = data[4]
			if move in ["Launcher", "Volt Upper"]:
				air_ticks = 41
	if frame >= data[0] + data[1] + data[2]:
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

func knock_back_dummy() -> void:
	var destination := dummy.position + facing * 1.2
	dummy.position.x = clampf(destination.x, -9.0, 9.0)
	dummy.position.z = clampf(destination.z, -6.5, 6.5)
	if not is_equal_approx(dummy.position.x, destination.x) or not is_equal_approx(dummy.position.z, destination.z):
		wall_splat_ticks = 42
		enemy_stagger = maxi(enemy_stagger, wall_splat_ticks)
		var collision_damage := mini(hp, 30)
		hp -= collision_damage
		attack_damage += collision_damage
		flash_at = dummy.position + Vector3.UP * 1.24

func is_duel() -> bool:
	return mode in [Mode.DUEL, Mode.STORM, Mode.SURVIVAL, Mode.MELEE]

func reach_for(attack: String) -> float:
	if attack in ["Weapon Break", "Redline Finish"]:
		return 2.65
	if attack in ["Counter", "Bat Light", "Bat Heavy"]:
		return 2.45
	return 2.0

func update_storm() -> void:
	if hp == 0 or player_hp == 0:
		return
	storm_ticks += 1
	storm_radius = lerpf(8.5, 2.1, clampf(float(storm_ticks - 600) / 2400.0, 0, 1))
	if storm_ticks % 30 != 0:
		return
	if Vector2(fighter.position.x, fighter.position.z).length() > storm_radius:
		player_hp = maxi(0, player_hp - 25)
		if player_hp == 0:
			start("")
	if Vector2(dummy.position.x, dummy.position.z).length() > storm_radius:
		hp = maxi(0, hp - 25)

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
		if in_arc and flat.length() <= 2.45 and absf(toward.y) < 0.85:
			if prey == rival:
				reserve.hp = maxi(0, int(reserve.hp) - (155 if enemy_heavy else 95))
				reserve.enemy_stagger = 12
			else:
				resolve_opponent_hit(toward)
	if enemy_tick >= recovery_end:
		enemy_tick = 0
		enemy_attack_count += 1
		enemy_heavy = is_duel() and enemy_attack_count % 3 == 2

func resolve_opponent_hit(toward: Vector3) -> void:
	var front_block := guarding and toward.normalized().dot(facing) >= 0.34
	if front_block and guard_age <= 4 and parry_cooldown == 0:
		parry_cooldown = 24
		counter_window = 13
		enemy_stagger = 25
		enemy_tick = 0
		flow = mini(100, flow + 12)
		freeze = 4
		defense_notice = "PARRY — J für Konter"
	elif front_block:
		guard_meter = maxi(0, guard_meter - (30 if enemy_heavy else 12))
		defense_notice = "GEBLOCKT"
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
		else:
			defense_notice = "AUSGEWICHEN"
	else:
		player_hp = maxi(0, player_hp - (155 if enemy_heavy else 95))
		start("")
		stun = 29 if enemy_heavy else 21
		combo = 0
		defense_notice = "GETROFFEN"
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
	bat_pickup.visible = weapon_available
	bat_equipped.visible = weapon_uses > 0
	if bat_equipped.visible:
		var color := Color("#ff852e") if weapon_uses <= 2 else Color("#e8cb68")
		bat_equipped.material_override.set_shader_parameter("ink", color)
	shrine.visible = shrine_available
	storm_ring.visible = mode in [Mode.STORM, Mode.SURVIVAL]
	storm_ring.scale = Vector3(storm_radius, 1.0, storm_radius)
	var reach := 0.31
	var lift := 0.0
	if not move.is_empty() and move != "Dash":
		var data: Array = MOVES[move]
		if frame <= data[0]:
			reach -= 0.16 * float(frame) / float(data[0])
		elif frame <= data[0] + data[1]:
			reach = 1.15
			lift = 0.45 if move in ["Launcher", "Volt Upper"] else 0.0
		else:
			reach += 0.48 * maxf(0.0, 1.0 - float(frame - data[0] - data[1]) / 8.0)
	fighter.rotation.y = atan2(facing.x, facing.z)
	fighter.get_node("LeftLeg").rotation.x = sin(gait) * stride
	fighter.get_node("RightLeg").rotation.x = -sin(gait) * stride
	dummy.rotation.y = atan2(fighter.position.x - dummy.position.x, fighter.position.z - dummy.position.z)
	var windup_start := 18 if is_duel() else 75
	var impact_tick := (52 if enemy_heavy else 39) if is_duel() else 105
	var windup := enemy_tick >= windup_start and enemy_tick < impact_tick
	if is_duel() and enemy_tick > 0:
		dummy.rotation.y = atan2(enemy_facing.x, enemy_facing.z)
	dummy.rotation.x = -impact * 0.18 + (0.20 if windup else 0.0)
	dummy.get_node("RightGlove").position.z = 0.12 if windup else (0.87 if enemy_tick >= impact_tick and enemy_tick < impact_tick + 5 else 0.31)
	warning_ring.visible = windup
	if windup:
		var color := Color("#ff5077") if enemy_heavy else Color("#ff9a4f")
		warning_ring.material_override.set_shader_parameter("ink", color)
	warning_ring.position = Vector3(dummy.position.x, 0.04, dummy.position.z)
	warning_ring.scale = Vector3.ONE * (1.0 + float(maxi(enemy_tick - windup_start, 0)) * 0.012)
	glove.position = Vector3(0.30, 1.25 + lift + (0.32 if guarding else 0.0), reach if move != "Cross" else 0.31)
	var left: Node3D = fighter.get_node("LeftGlove")
	left.position.z = reach if move == "Cross" else 0.31
	left.position.y = 1.56 if guarding else 1.24
	flash.visible = impact > 0.05
	flash.position = flash_at
	flash.rotation.y = camera.rotation.y
	var dramatic := move in ["Weapon Break", "Redline Finish"]
	flash.scale = Vector3.ONE * (1.45 - impact * 0.7) * (2.1 if dramatic else 1.0)
	camera.fov = lerpf(camera.fov, 55.0 if overdrive_ticks > 0 else 58.0, 0.12)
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
	hud.text = """NEON BREAKERS   /   TRAINING
KAI %04d HP    FLOW %03d    GUARD %03d    ZIEL %04d HP
%s  ·  F%02d  ·  Kombo %d%s

WASD  ·  J Light  ·  I Launcher  ·  K Heavy  ·  Shift Dash
L Block  ·  Tab %s  ·  T %s  ·  R Reset
U Volt Upper  ·  %s
E Aufheben  ·  Schläger %s  ·  O Waffenbruch%s
P Overdrive  ·  %s""" % [
		player_hp, flow, guard_meter, hp, action, frame, combo, feedback,
		"Fixiert" if locked else "Kamera ← →", ["Kombo", "Abwehr", "Duell", "Sturmduell", "Survival %d/4" % (round_index + 1), "Free-for-All"][int(mode)],
		"bereit (25 Flow)" if volt_cooldown == 0 else "%.1f s" % (float(volt_cooldown) / 60.0),
		"%d/10" % weapon_uses if weapon_uses > 0 else "—",
		"  ·  Adrenalin %.0f s" % ceilf(float(shrine_ticks) / 60.0) if shrine_ticks > 0 else "",
		"aktiv %.1f s" % (float(overdrive_ticks) / 60.0) if overdrive_ticks > 0 else "%d%%" % overdrive_charge
	]

	if mode == Mode.MELEE:
		hud.text += "\nQ Zielwechsel  ·  %s  ·  Zweiter Gegner %d HP" % ["Mora" if dummy == mora else "Ren", reserve.hp]
		if player_hp <= 0 and mini(hp, reserve.hp) == 0:
			hud.text += "\nSieg: %s" % ("Mora" if (dummy == mora) == (hp > 0) else "Ren")
