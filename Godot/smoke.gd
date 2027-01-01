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
	var recovery_ok: bool = lab.move.is_empty()
	lab.reset_lab()
	lab.mode = lab.Mode.DEFENSE
	advance(lab, 105)
	var attack_ok: bool = lab.player_hp == 905 and lab.stun > 0
	lab.reset_lab()
	advance(lab, 104)
	lab.simulate(Vector3.ZERO, 1.0 / 60.0, true)
	var parry_ok: bool = lab.player_hp == 1000 and lab.freeze == 4 and lab.defense_notice.begins_with("PARRY")
	lab.queue("light")
	advance(lab, 13)
	var counter_ok: bool = lab.move == "Counter" and lab.hp == 865
	lab.reset_lab()
	advance(lab, 95)
	for tick in range(10):
		lab.simulate(Vector3.ZERO, 1.0 / 60.0, true)
	var block_ok: bool = lab.player_hp == 1000 and lab.defense_notice == "GEBLOCKT"
	lab.reset_lab()
	lab.fighter.position = Vector3(3.0, 0, -4.8)
	advance(lab, 1)
	var ramp_ok: bool = lab.fighter.position.y > 0.5
	lab.mode = lab.Mode.DUEL
	lab.reset_lab()
	advance(lab, 120)
	var duel_ok: bool = lab.dummy.position.x < 1.0 and lab.player_hp < 1000
	lab.mode = lab.Mode.COMBO
	lab.reset_lab()
	lab.queue("Volt Upper")
	advance(lab, 14)
	var special_ok: bool = lab.hp == 895 and lab.flow == 83 and lab.air_ticks > 0 and lab.volt_cooldown > 0
	advance(lab, 60)
	lab.queue("Volt Upper")
	advance(lab, 8)
	special_ok = special_ok and lab.move.is_empty() and lab.hp == 895
	var results := [jab_ok, route_ok, dash_ok, whiff_ok, recovery_ok, attack_ok, parry_ok, block_ok, ramp_ok, counter_ok, duel_ok, special_ok]
	if not results.has(false):
		print("Combat lab smoke passed")
		quit(0)
	else:
		printerr("Combat lab smoke failed: ", results)
		quit(1)
