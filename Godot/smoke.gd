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
	# --- Roster: 5 Kämpfer mit Spezialskills, Passiven und Overdrives ---
	lab.select_mode(lab.Mode.COMBO)
	lab.select_enemy(1)
	lab.select_character(2)
	lab.queue_special(0)
	advance(lab, 16)
	var yuna_ok: bool = lab.hp == 920 and lab.air_ticks > 0 and lab.special_cds[0] > 0
	lab.reset_lab()
	lab.queue_special(2)
	advance(lab, 17)
	yuna_ok = yuna_ok and lab.hp == 910
	lab.reset_lab()
	lab.overdrive_charge = 100
	lab.queue("Overdrive")
	advance(lab, 1)
	lab.queue("Overdrive")
	advance(lab, 45)
	var fc_ok: bool = lab.hp == 767 and lab.hits_done == 3 and lab.move == "Falling Constellation"
	lab.select_character(2)
	lab.air_ticks = 30
	lab.air_dash_ready = true
	lab.flow = 50
	lab.queue("Dash")
	advance(lab, 1)
	var yuna_dash_ok: bool = lab.move == "Dash" and lab.flow == 40
	lab.select_character(1)
	lab.queue_special(1)
	advance(lab, 23)
	var mora_ok: bool = lab.hp == 855 and lab.flow == 78 and lab.special_cds[1] > 0
	lab.reset_lab()
	lab.dummy.position = Vector3(4.0, 0, 0)
	lab.queue_special(0)
	advance(lab, 17)
	var snare_ok: bool = lab.hp == 935 and absf(lab.dummy.position.x - (lab.fighter.position.x + 1.2)) < 0.05
	lab.reset_lab()
	lab.overdrive_charge = 100
	lab.queue("Overdrive")
	advance(lab, 1)
	var mora_od_ok: bool = lab.overdrive_ticks == 360
	lab.queue("Overdrive")
	advance(lab, 23)
	mora_od_ok = mora_od_ok and lab.move == "Iron Cathedral" and lab.hp == 780
	lab.select_character(3)
	var jinx_reach_short: float = lab.reach_for("Heavy")
	lab.queue_special(0)
	advance(lab, 1)
	var jinx_ok: bool = lab.jinx_stance and lab.flow == 85 and is_equal_approx(lab.reach_for("Heavy"), 2.5) and jinx_reach_short < 2.0
	lab.reset_lab()
	lab.overdrive_charge = 100
	lab.queue("Overdrive")
	advance(lab, 1)
	lab.queue("Overdrive")
	advance(lab, 25)
	jinx_ok = jinx_ok and lab.move == "Broken Panel" and lab.hp == 800 and lab.fighter.position.x > lab.dummy.position.x
	lab.select_character(4)
	lab.try_special(0)
	lab.resolve_opponent_hit(Vector3.RIGHT)
	var ren_ok: bool = lab.hp == 890 and lab.player_hp == 1000 and lab.flow == 83
	lab.reset_lab()
	lab.guard_meter = 50
	lab.try_special(2)
	ren_ok = ren_ok and lab.guard_meter == 74 and lab.flow == 70
	lab.reset_lab()
	lab.overdrive_charge = 100
	lab.queue("Overdrive")
	advance(lab, 1)
	lab.queue("Overdrive")
	advance(lab, 1)
	ren_ok = ren_ok and lab.overdrive_ticks > 0 and lab.move.is_empty()
	lab.guarding = true
	lab.guard_age = 0
	lab.parry_cooldown = 0
	lab.resolve_opponent_hit(Vector3.RIGHT)
	ren_ok = ren_ok and lab.parry_ready and lab.mark_ticks == 120 and lab.guard_meter == 100
	lab.queue("Overdrive")
	advance(lab, 22)
	ren_ok = ren_ok and lab.move == "Silent Frame" and lab.hp == 724
	lab.select_character(0)
	lab.flow = 30
	lab.queue("light")
	advance(lab, 8)
	lab.queue("light")
	advance(lab, 12)
	lab.queue("Launcher")
	advance(lab, 21)
	var rhythm_ok: bool = lab.hp == 846 and lab.rhythm_cd > 0 and lab.combo == 3
	lab.select_character(0)
	lab.queue_special(2)
	advance(lab, 35)
	var rush_ok: bool = lab.hits_done == 3 and lab.hp == 865
	lab.select_enemy(2)
	var enemy_ok: bool = lab.enemy_name() == "Yuna" and lab.enemy_color().to_html(false) == "c78bff"
	lab.select_enemy(1)
	# --- Waffen: alle 5 lootbar, eigene Werte ---
	lab.select_character(0)
	lab.fighter.position = lab.pickups["knuckles"].position
	lab.queue("Interact")
	advance(lab, 1)
	var knuckles_ok: bool = lab.weapon_type == "knuckles" and lab.weapon_uses == 14 and not lab.pickup_available["knuckles"]
	lab.fighter.position = Vector3(-1.25, 0, 0)
	lab.queue("light")
	advance(lab, 10)
	knuckles_ok = knuckles_ok and lab.hp == 950 and lab.weapon_uses == 13
	lab.reset_lab()
	lab.fighter.position = lab.pickups["lamp"].position
	lab.queue("Interact")
	advance(lab, 1)
	var lamp_ok: bool = lab.weapon_type == "lamp" and lab.weapon_uses == 6 and is_equal_approx(lab.current_speed(), 4.84)
	lab.fighter.position = Vector3(-1.25, 0, 0)
	lab.queue("Heavy")
	advance(lab, 29)
	lamp_ok = lamp_ok and lab.hp == 835 and lab.weapon_uses == 5
	lab.reset_lab()
	lab.fighter.position = lab.pickups["sign"].position
	lab.queue("Interact")
	advance(lab, 1)
	var throw_ok: bool = lab.weapon_type == "sign" and lab.weapon_uses == 10
	lab.fighter.position = Vector3(-6.0, 0, -1.0)
	lab.dummy.position = Vector3(0.5, 0, -1.0)
	lab.queue("Throw")
	advance(lab, 11)
	throw_ok = throw_ok and lab.hp == 910 and lab.weapon_uses == 0 and lab.weapon_type == ""
	# --- Map-Buffs: Ghost Steps, Iron Skin, Magnet-Aura ---
	lab.reset_lab()
	lab.fighter.position = lab.pods["ghost"].position
	lab.queue("Interact")
	advance(lab, 1)
	var ghost_ok: bool = lab.buff_ticks["ghost"] == 1200 and not lab.pod_available["ghost"]
	lab.flow = 50
	lab.queue("Dash")
	advance(lab, 1)
	ghost_ok = ghost_ok and lab.flow == 40 and not lab.ghost_ready and lab.ghost_cd_ticks == 300
	lab.reset_lab()
	lab.fighter.position = lab.pods["iron"].position
	lab.queue("Interact")
	advance(lab, 1)
	var iron_ok: bool = lab.buff_ticks["iron"] == 900
	lab.player_hp = 1000
	lab.resolve_opponent_hit(Vector3.RIGHT)
	iron_ok = iron_ok and lab.player_hp == 920
	lab.reset_lab()
	lab.fighter.position = lab.pods["magnet"].position
	lab.queue("Interact")
	advance(lab, 1)
	var magnet_ok: bool = lab.buff_ticks["magnet"] == 1800 and not lab.pod_available["magnet"]
	lab.fighter.position = Vector3(-3.5, 0, 3.0)
	advance(lab, 20)
	magnet_ok = magnet_ok and lab.weapon_type == "pipe" and lab.weapon_uses == 8 and not lab.pickup_available["pipe"]
	# --- Blutrausch: KO heilt 120 HP, Stapel erhoehen Schaden ---
	lab.reset_lab()
	lab.player_hp = 700
	lab.hp = 30
	lab.queue("light")
	advance(lab, 8)
	var blood_ok: bool = lab.hp == 0 and lab.bloodrush == 1 and lab.player_hp == 820
	lab.reset_lab()
	lab.bloodrush = 5
	lab.queue("light")
	advance(lab, 8)
	blood_ok = blood_ok and lab.hp == 950
	# --- Gegner-Specials in Duell-Modi ---
	lab.select_mode(lab.Mode.DUEL)
	lab.select_enemy(1)
	lab.reset_lab()
	lab.enemy_attack_count = 5
	lab.enemy_heavy = true
	var enemy_special_ok: bool = lab.enemy_special_name() == "Concrete Embrace"
	lab.enemy_attack_count = 2
	enemy_special_ok = enemy_special_ok and lab.enemy_special_name() == "Chain Snare" and lab.enemy_attack_damage() == 65
	lab.guarding = false
	lab.player_hp = 1000
	lab.stun = 0
	lab.resolve_opponent_hit(Vector3.RIGHT)
	enemy_special_ok = enemy_special_ok and lab.player_hp == 935
	# Command-Grab ist nicht blockbar
	lab.reset_lab()
	lab.enemy_attack_count = 5
	lab.enemy_heavy = true
	lab.player_hp = 1000
	lab.guarding = true
	lab.guard_age = 10
	lab.guard_meter = 100
	lab.parry_cooldown = 0
	lab.facing = Vector3.RIGHT
	lab.resolve_opponent_hit(Vector3.RIGHT)
	enemy_special_ok = enemy_special_ok and lab.player_hp == 855 and lab.guard_meter == 100 and lab.stun > 0
	lab.select_enemy(3)
	lab.reset_lab()
	lab.enemy_attack_count = 2
	lab.enemy_heavy = true
	enemy_special_ok = enemy_special_ok and lab.enemy_special_name() == "Rubberneck"
	lab.select_enemy(1)
	lab.select_mode(lab.Mode.COMBO)
	var results := [jab_ok, route_ok, dash_ok, whiff_ok, recovery_ok, attack_ok, parry_ok, block_ok, ramp_ok, counter_ok, duel_ok, special_ok, pickup_ok, weapon_hit_ok, break_hit_ok, break_whiff_ok, shrine_ok, od_ok, storm_ok, wall_ok, rounds_ok, demo_ok, guard_ok, dodge_ok, melee_ok, yuna_ok, fc_ok, yuna_dash_ok, mora_ok, snare_ok, mora_od_ok, jinx_ok, ren_ok, rhythm_ok, rush_ok, enemy_ok, knuckles_ok, lamp_ok, throw_ok, ghost_ok, iron_ok, magnet_ok, blood_ok, enemy_special_ok]
	if not results.has(false):
		print("Combat lab smoke passed")
		quit(0)
	else:
		var failed: Array = []
		for i in range(results.size()):
			if not results[i]:
				failed.append(i)
		printerr("Combat lab smoke failed at indices: ", failed, " of ", results.size())
		quit(1)
