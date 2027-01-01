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
	lab.reset_lab()
	lab.fighter.position = lab.BAT_SPAWN
	lab.queue("Interact")
	advance(lab, 1)
	var pickup_ok: bool = lab.weapon_uses == 10 and not lab.weapon_available
	lab.fighter.position = Vector3(-1.25, 0, 0)
	lab.queue("light")
	advance(lab, 11)
	var weapon_hit_ok: bool = lab.hp == 940 and lab.weapon_uses == 9
	advance(lab, 24)
	lab.weapon_uses = 2
	lab.queue("Weapon Break")
	advance(lab, 39)
	var break_hit_ok: bool = lab.hp == 720 and lab.weapon_uses == 0
	lab.reset_lab()
	lab.weapon_uses = 2
	lab.dummy.position.x = 5.0
	lab.queue("Weapon Break")
	advance(lab, 39)
	var break_whiff_ok: bool = lab.hp == 1000 and lab.weapon_uses == 0
	lab.reset_lab()
	lab.fighter.position = lab.SHRINE_SPAWN
	lab.queue("Interact")
	advance(lab, 1)
	var shrine_ok: bool = lab.shrine_ticks == 1200 and not lab.shrine_available
	lab.reset_lab()
	lab.overdrive_charge = 100
	lab.queue("Overdrive")
	advance(lab, 1)
	var od_ok: bool = lab.overdrive_ticks == 480 and lab.overdrive_charge == 0
	lab.queue("Overdrive")
	advance(lab, 31)
	od_ok = od_ok and lab.hp == 820 and lab.overdrive_ticks == 0
	lab.mode = lab.Mode.STORM
	lab.reset_lab()
	lab.fighter.position.x = -9.0
	advance(lab, 30)
	var storm_ok: bool = lab.player_hp == 975
	lab.fighter.position.x = 0.0
	lab.storm_ticks = 600
	advance(lab, 60)
	storm_ok = storm_ok and lab.storm_radius < 8.5
	lab.mode = lab.Mode.COMBO
	lab.reset_lab()
	lab.fighter.position.x = 7.3
	lab.dummy.position.x = 8.9
	lab.weapon_uses = 10
	lab.queue("Heavy")
	advance(lab, 25)
	var wall_ok: bool = lab.hp == 840 and lab.wall_splat_ticks == 42 and is_equal_approx(lab.dummy.position.x, 9.0)
	lab.mode = lab.Mode.SURVIVAL
	lab.reset_lab()
	lab.player_hp = 500
	var rounds_ok: bool = lab.hp == 450
	for expected_hp in [650, 850, 1000]:
		lab.hp = 0
		advance(lab, 89)
		rounds_ok = rounds_ok and not lab.dummy.visible
		advance(lab, 1)
		rounds_ok = rounds_ok and lab.hp == expected_hp and lab.dummy.visible
	lab.hp = 0
	advance(lab, 180)
	rounds_ok = rounds_ok and lab.hp == 0 and lab.player_hp == 860
	lab.select_mode(lab.Mode.DUEL)
	lab.toggle_watch()
	for tick in range(600):
		lab.demo_step(1.0 / 60.0)
	var demo_ok: bool = lab.spectating and lab.hp < 1000
	lab.toggle_watch()
	demo_ok = demo_ok and not lab.spectating
	lab.select_mode(lab.Mode.DEFENSE)
	lab.guard_meter = 10
	advance(lab, 95)
	for tick in range(10):
		lab.simulate(Vector3.ZERO, 1.0 / 60.0, true)
	var guard_ok: bool = lab.guard_meter == 0 and lab.stun == 36
	lab.select_mode(lab.Mode.COMBO)
	lab.guarding = false
	lab.move = "Dash"
	lab.frame = 6
	lab.flow = 50
	lab.resolve_opponent_hit(Vector3.RIGHT)
	var dodge_ok: bool = lab.flow == 62 and lab.counter_window > 0 and lab.player_hp == 1000
	lab.select_mode(lab.Mode.MELEE)
	lab.fighter.position.x = -8
	advance(lab, 180)
	var melee_ok: bool = lab.hp + lab.reserve.hp < 2000 and lab.player_hp == 1000
	var old_hp: int = lab.hp
	lab.exchange_target()
	melee_ok = melee_ok and lab.dummy == lab.ren and lab.reserve.hp == old_hp
	lab.hp = 0
	advance(lab, 1)
	melee_ok = melee_ok and lab.dummy == lab.mora and not lab.ren.visible and lab.hp > 0
	lab.select_mode(lab.Mode.MELEE)
	lab.player_hp = 0
	advance(lab, 2400)
	melee_ok = melee_ok and mini(lab.hp, lab.reserve.hp) == 0 and maxi(lab.hp, lab.reserve.hp) > 0
	var results := [jab_ok, route_ok, dash_ok, whiff_ok, recovery_ok, attack_ok, parry_ok, block_ok, ramp_ok, counter_ok, duel_ok, special_ok, pickup_ok, weapon_hit_ok, break_hit_ok, break_whiff_ok, shrine_ok, od_ok, storm_ok, wall_ok, rounds_ok, demo_ok, guard_ok, dodge_ok, melee_ok]
	if not results.has(false):
		print("Combat lab smoke passed")
		quit(0)
	else:
		printerr("Combat lab smoke failed: ", results)
		quit(1)
