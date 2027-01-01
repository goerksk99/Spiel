extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func advance(lab: Node3D, ticks: int) -> void:
	for tick in range(ticks):
		lab.simulate(Vector3.ZERO, 1.0 / 60.0)

func run() -> void:
	var lab = load("res://lab.tscn").instantiate()
	root.add_child(lab)
	lab.set_physics_process(false)
	lab.queue("light")
	advance(lab, 8)
	var jab_ok: bool = lab.hp == 955 and lab.freeze == 2
	lab.queue("light")
	advance(lab, 12)
	lab.queue("Launcher")
	advance(lab, 21)
	lab.queue("light")
	advance(lab, 13)
	var route_ok: bool = lab.hp == 818 and lab.combo == 4
	lab.queue("Dash")
	advance(lab, 3)
	var dash_ok: bool = lab.move == "Dash" and lab.flow == 75
	lab.reset_lab()
	lab.dummy.position.x = 5.0
	lab.queue("Heavy")
	advance(lab, 25)
	lab.queue("Dash")
	advance(lab, 26)
	var whiff_ok: bool = lab.move == "Heavy" and lab.frame == 51 and lab.hp == 1000
	advance(lab, 1)
	if jab_ok and route_ok and dash_ok and whiff_ok and lab.move.is_empty():
		print("Combat lab smoke passed")
		quit(0)
	else:
		printerr("Combat lab smoke failed: ", [jab_ok, route_ok, dash_ok, whiff_ok])
		quit(1)
