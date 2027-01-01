extends Node3D

# Startup, active, recovery, damage, hit stop.
const MOVES := {
	"Jab": [7, 3, 14, 45, 2],
	"Cross": [9, 3, 17, 55, 2],
	"Launcher": [18, 3, 27, 75, 4],
	"Air Light": [8, 3, 15, 40, 2],
	"Heavy": [20, 4, 28, 120, 4],
	"Dash": [0, 0, 24, 0, 0],
}
const TOON = preload("res://toon.gdshader")
var fighter: Node3D
var dummy: Node3D
var glove: MeshInstance3D
var flash: MeshInstance3D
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
	box(self, Vector3(0, -0.15, 0), Vector3(19, 0.3, 14), Color("#273457"))
	for x in range(-9, 10):
		box(self, Vector3(x, 0.005, 0), Vector3(0.025, 0.01, 14), Color("#526698"))
	for z in range(-7, 8):
		box(self, Vector3(0, 0.005, z), Vector3(19, 0.01, 0.025), Color("#526698"))
	for side in [-1, 1]:
		box(self, Vector3(side * 9.5, 0.08, 0), Vector3(0.12, 0.16, 14), Color("#47e7ff"))
		box(self, Vector3(0, 0.08, side * 7), Vector3(19, 0.16, 0.12), Color("#ff5287"))
	fighter = robot(Color("#47e7ff"))
	dummy = robot(Color("#ff5287"))
	glove = box(fighter, Vector3(0.5, 1.0, 0), Vector3(0.42, 0.36, 0.42), Color("#efffff"))
	flash = box(self, Vector3.ZERO, Vector3(0.55, 0.55, 0.55), Color("#ffc950"))
	camera = Camera3D.new()
	add_child(camera)
	camera.position = Vector3(0, 10, 12)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 17
	camera.look_at(Vector3(0, 0, 0))
	camera.make_current()
	var overlay := CanvasLayer.new()
	add_child(overlay)
	hud = Label.new()
	hud.position = Vector2(28, 22)
	hud.add_theme_font_size_override("font_size", 20)
	overlay.add_child(hud)
	reset_lab()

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

func robot(color: Color) -> Node3D:
	var model := Node3D.new()
	add_child(model)
	box(model, Vector3(0, 1.05, 0), Vector3(0.75, 0.8, 0.52), color)
	box(model, Vector3(0, 1.68, 0), Vector3(0.46, 0.46, 0.44), color)
	for side in [-1, 1]:
		box(model, Vector3(side * 0.22, 0.35, 0), Vector3(0.29, 0.7, 0.36), color.darkened(0.18))
	return model

func reset_lab() -> void:
	fighter.position = Vector3(-1.25, 0, 0)
	dummy.position = Vector3(0.4, 0, 0)
	start("")
	freeze = 0
	flow = 100
	hp = 1000
	combo = 0
	air_ticks = 0
	buffer_ticks = 0
	facing = Vector3.RIGHT
	draw_state()

func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	match event.physical_keycode:
		KEY_J: queue("light")
		KEY_K: queue("Heavy")
		KEY_I: queue("Launcher")
		KEY_SHIFT: queue("Dash")
		KEY_R: reset_lab()

func queue(command: String) -> void:
	buffer = command
	buffer_ticks = 6

func _physics_process(delta: float) -> void:
	var direction := Vector3(
		float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A)),
		0,
		float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W))
	).normalized()
	simulate(direction, delta)
	draw_state()

func start(next: String) -> void:
	move = next
	frame = 0
	hit = false

func consume(direction: Vector3) -> bool:
	var light_cancel := hit and move in ["Jab", "Cross", "Air Light"]
	if buffer == "Dash" and (move.is_empty() or light_cancel):
		var cost := 25 if light_cancel else 20
		if flow < cost:
			return false
		flow -= cost
		dash_direction = direction if direction != Vector3.ZERO else -facing
		combo = 0
		start("Dash")
		return true
	if move.is_empty():
		match buffer:
			"light": start("Jab")
			"Heavy", "Launcher": start(buffer)
			_: return false
		return true
	if hit:
		if move == "Jab" and buffer == "light":
			start("Cross")
		elif move == "Cross" and buffer == "Launcher":
			start("Launcher")
		elif move == "Launcher" and buffer == "light" and air_ticks > 0:
			start("Air Light")
		else:
			return false
		return true
	return false

func simulate(direction: Vector3, delta: float) -> void:
	if freeze > 0:
		freeze -= 1
		return
	if move.is_empty():
		if direction != Vector3.ZERO:
			facing = direction
		flow = mini(100, flow + int(Engine.get_physics_frames() % 10 == 0))
	if buffer_ticks > 0:
		buffer_ticks = 0 if consume(direction) else buffer_ticks - 1
	if air_ticks > 0:
		air_ticks -= 1
	dummy.position.y = sin(PI * float(air_ticks) / 42.0) * 1.4
	fighter.position.y = dummy.position.y if move == "Air Light" else 0.0
	if move.is_empty():
		fighter.position += direction * delta * 5.5
	elif move == "Dash" and frame < 12:
		fighter.position += dash_direction * delta * 20.0
	fighter.position.x = clampf(fighter.position.x, -9.0, 9.0)
	fighter.position.z = clampf(fighter.position.z, -6.5, 6.5)
	if move.is_empty():
		return
	var data: Array = MOVES[move]
	frame += 1
	var offset := dummy.position - fighter.position
	var flat := Vector3(offset.x, 0, offset.z)
	if not hit and hp > 0 and frame > data[0] and frame <= data[0] + data[1]:
		if flat.length() <= 2.0 and flat.dot(facing) >= 0.0 and absf(offset.y) < 0.85:
			hit = true
			var scale := 100 - combo * 10 if combo < 3 else maxi(30, 70 - (combo - 3) * 5)
			hp = maxi(0, hp - floori(float(data[3] * scale) / 100.0))
			combo += 1
			flow = mini(100, flow + (8 if data[4] == 4 else 4))
			freeze = data[4]
			if move == "Launcher":
				air_ticks = 41
	if frame >= data[0] + data[1] + data[2]:
		start("")
		combo = 0

func draw_state() -> void:
	var reach := 0.45
	if not move.is_empty() and move != "Dash":
		var data: Array = MOVES[move]
		reach = 1.25 if frame > data[0] and frame <= data[0] + data[1] else 0.45
	glove.position = facing * reach + Vector3.UP
	flash.visible = freeze > 0
	flash.position = dummy.position + Vector3.UP
	hud.text = "NEON BREAKERS  /  COMBAT LAB\nFlow %03d   Dummy %04d HP   Kombo %d\n%s   Frame %02d   Hit-Stop %d\n\nWASD Bewegung   J Light   I Launcher   K Heavy   Shift Dash   R Reset" % [
		flow, hp, combo, move if not move.is_empty() else "Neutral", frame, freeze
	]
