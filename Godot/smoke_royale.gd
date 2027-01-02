extends SceneTree

# Headless-Smoketest für den Battle-Royale-Modus (royale.gd).
# Aufruf: godot --headless --quit-after 1500 --path Godot --script smoke_royale.gd

const Roster = preload("res://roster.gd")

var results: Array = []

func _initialize() -> void:
	call_deferred("run")

func check(name: String, ok: bool) -> void:
	results.append(ok)
	if not ok:
		printerr("FAIL: ", name)

func advance(r, ticks: int, dir := Vector3.ZERO) -> void:
	for i in range(ticks):
		r.tick(dir, 1.0 / 60.0)

func isolate(r, keep: Array) -> void:
	for f in r.fighters:
		if not keep.has(f) and not f.eliminated:
			r._eliminate(f, null, "Setup")

func run() -> void:
	var r = load("res://royale.tscn").instantiate()
	root.add_child(r)
	r.set_physics_process(false)
	r.bot_block_chance = 0.0
	r.profile.save_enabled = false
	r.profile.data = r.profile._defaults()
	# 1) Solo-Aufbau
	check("solo_12", r.fighters.size() == 12 and r.team_count() == 12 and r.mode == r.Mode.SOLO)
	var rig_anim = r.player.node.get_meta("anim_player") if r.player.node.has_meta("anim_player") else null
	var rigged_ok: bool = bool(r.player.node.get_meta("rigged", false)) and rig_anim != null and rig_anim.has_animation("Unarmed_Idle") and rig_anim.has_animation("Unarmed_Melee_Attack_Punch_A") and r.player.node.find_child("RightGlove", true, false) != null
	var vroid_ok: bool = bool(r.player.node.get_meta("vroid", false)) and r.player.node.has_meta("vroid_cache") and r.player.node.find_child("RightGlove", true, false) != null and r.player.node.find_child("FootRing", true, false) != null
	if vroid_ok and r.player.node.has_meta("vroid_anim_player"):
		var vap: AnimationPlayer = r.player.node.get_meta("vroid_anim_player")
		vroid_ok = vap.has_animation("Idle") and vap.has_animation("Run") and vap.has_animation("Jab") and vap.has_animation("Heavy") and vap.has_animation("Kick")
	check("rigged_animations", rigged_ok or vroid_ok)
	var teams := {}
	for f in r.fighters:
		teams[f.team] = true
	check("solo_teams", teams.size() == 12)
	# 2) Duos / Trios
	r.select_mode(1)
	check("duos_6x2", r.fighters.size() == 12 and r.team_count() == 6 and r.mode == r.Mode.DUOS and r.mode_title() == "DUOS 6x2")
	var duo_sizes := {}
	for f in r.fighters:
		duo_sizes[f.team] = int(duo_sizes.get(f.team, 0)) + 1
	var duos_ok := true
	for t in duo_sizes:
		if int(duo_sizes[t]) != 2:
			duos_ok = false
	check("duos_sizes", duos_ok)
	r.select_mode(2)
	var trio_sizes := {}
	for f in r.fighters:
		trio_sizes[f.team] = int(trio_sizes.get(f.team, 0)) + 1
	var trios_ok := trio_sizes.size() == 4
	for t in trio_sizes:
		if int(trio_sizes[t]) != 3:
			trios_ok = false
	check("trios_4x3", trios_ok and r.mode_title() == "TRIOS 4x3")
	# 3) Charakterwahl
	r.select_character(3)
	check("char_select", r.player.char == "Jinx" and r.player.char == r.player_char)
	# 4) Bewegung + Angriff + Schaden (Solo, isoliert)
	r.select_character(0)
	r.select_mode(0)
	var foe = r._nearest_enemy(r.player, 100.0)
	isolate(r, [r.player, foe])
	r.player.pos = Vector3(0, 0, 0)
	foe.pos = Vector3(1.5, 0, 0)
	var hp_before: float = foe.hp
	r.player.facing = Vector3(1, 0, 0)
	r.queue("light")
	advance(r, 14)
	check("jab_hit", float(foe.hp) < hp_before and int(r.player.od_charge) > 0)
	# MMO-/Fortnite-Bewegung relativ zur Kamera
	r.camera_heading = Vector3(0, 0, 1)
	var mmo_fwd: Vector3 = r._camera_relative(Vector2(0, -1))
	var mmo_right: Vector3 = r._camera_relative(Vector2(1, 0))
	r.camera_heading = Vector3(1, 0, 0)
	var mmo_fwd2: Vector3 = r._camera_relative(Vector2(0, -1))
	var mmo_right2: Vector3 = r._camera_relative(Vector2(1, 0))
	check("mmo_movement", mmo_fwd.distance_to(Vector3(0, 0, -1)) < 0.01 and mmo_right.distance_to(Vector3(1, 0, 0)) < 0.01 and mmo_fwd2.distance_to(Vector3(-1, 0, 0)) < 0.01 and mmo_right2.distance_to(Vector3(0, 0, -1)) < 0.01)
	# Bewegung
	r.player.pos = Vector3(-5, 0, 0)
	var before_x: float = r.player.pos.x
	advance(r, 30, Vector3(1, 0, 0))
	check("movement", float(r.player.pos.x) > before_x + 1.5)
	# 5) Spezial + Cooldown + Flow-Kosten
	r.start_match()
	r.player.flow = 100.0
	var spec_ok: bool = r._try_special(r.player, 0)
	check("special_start", spec_ok and float(r.player.flow) == 80.0 and float(r.player.cds[0]) > 0.0 and r.player.move == "Slipstream")
	check("special_cd_block", not r._try_special(r.player, 0))
	# 6) Waffenaufnahme + Haltbarkeit
	r.start_match()
	var bat_node: Node3D = r.weapons["bat"].node
	r.player.pos = Vector3(bat_node.position.x, 0.0, bat_node.position.z)
	check("weapon_pickup", r._try_pickup(r.player) and r.player.weapon == "bat" and int(r.player.weapon_uses) == 10 and not bool(r.weapons["bat"].available))
	# 7) Buff-Pod
	var pod_node: Node3D = r.pods["ghost"].node
	r.player.pos = Vector3(pod_node.position.x, 0.0, pod_node.position.z)
	check("pod_pickup", r._try_pickup(r.player) and float(r.player.buffs.ghost) == 20.0 and not bool(r.pods["ghost"].available))
	# 8) Duos: Downed + Wiederbelebung
	r.select_mode(1)
	var mate = null
	var enemy = null
	var enemy_mate = null
	for f in r.fighters:
		if f.team == r.player.team:
			if f.id != r.player.id:
				mate = f
		elif enemy == null:
			enemy = f
		elif enemy_mate == null and f.team == enemy.team:
			enemy_mate = f
	isolate(r, [r.player, mate, enemy, enemy_mate])
	r.player.pos = Vector3(0, 0, 0)
	enemy.pos = Vector3(1.2, 0, 0)
	enemy.hp = 20.0
	enemy.flow = 0.0
	enemy_mate.pos = Vector3(-16.0, 0.0, -16.0)
	r.player.facing = Vector3(1, 0, 0)
	r._start_move(r.player, "Jab")
	advance(r, 12)
	check("enemy_downed", bool(enemy.downed) and not bool(enemy.eliminated) and float(enemy.bleed) > 20.0)
	var bleed_before: float = enemy.bleed
	r._start_move(r.player, "Jab")
	advance(r, 12)
	check("finish_pressure", bool(enemy.downed) and float(enemy.bleed) < bleed_before - 2.4)
	r._eliminate(enemy_mate, null, "Setup")
	r._down_fighter(mate, enemy, "KO")
	check("mate_downed", bool(mate.downed) and not bool(mate.eliminated))
	r.player.pos = Vector3(float(mate.pos.x) + 0.5, 0.0, float(mate.pos.z))
	advance(r, 150)
	check("revive_half", bool(mate.downed) and absf(float(mate.revive_meter) - 50.0) < 8.0)
	advance(r, 175)
	check("revive_ally", not bool(mate.downed) and not bool(mate.eliminated) and float(mate.hp) == 300.0 and float(mate.flow) >= 40.0)
	# Rettungsfortschritt durch Schaden: 150 Schaden = 0,5 s schneller (max 2 s)
	r._down_fighter(mate, enemy, "KO")
	r.player.pos = Vector3(0.0, 0.0, 0.0)
	enemy.pos = Vector3(1.2, 0.0, 0.0)
	enemy.hp = 1000.0
	enemy.downed = false
	enemy.invuln = 0.0
	enemy.combo_hits = 0
	enemy.combo_timer = 0.0
	mate.rescue_damage = 140.0
	r._start_move(r.player, "Jab")
	advance(r, 12)
	check("rescue_bonus", absf(float(mate.rescue_bonus) - 0.5) < 0.01 and float(mate.rescue_damage) < 150.0)
	# 8b) Block, Parry, Guard-Break, Mora-Gegengewicht
	r.start_match()
	r.select_mode(1)
	mate = null
	enemy = null
	enemy_mate = null
	for f in r.fighters:
		if f.team == r.player.team:
			if f.id != r.player.id:
				mate = f
		elif enemy == null:
			enemy = f
		elif enemy_mate == null and f.team == enemy.team:
			enemy_mate = f
	isolate(r, [r.player, mate, enemy, enemy_mate])
	mate.pos = Vector3(-16.0, 0.0, -16.0)
	enemy_mate.pos = Vector3(-16.0, 0.0, 16.0)
	r.player.pos = Vector3(0.0, 0.0, 0.0)
	enemy.pos = Vector3(1.2, 0.0, 0.0)
	enemy.move = ""
	enemy.facing = Vector3(-1, 0, 0)
	enemy.combo_hits = 0
	enemy.combo_timer = 0.0
	r.player.facing = Vector3(1, 0, 0)
	r.player.flow = 50.0
	r.player.guard_meter = 100.0
	r.player.parry_cd = 0.0
	r.player.blocking = false
	r._start_move(enemy, "Jab")
	# Spieler blockt rechtzeitig vor den aktiven Frames (außerhalb des Parry-Fensters)
	for i in range(4):
		r.tick(Vector3.ZERO, 1.0 / 60.0, true)
	for i in range(10):
		r.tick(Vector3.ZERO, 1.0 / 60.0, true)
	check("block_no_damage", float(r.player.hp) == 1000.0 and float(r.player.guard_meter) < 100.0 and int(enemy.od_charge) == 0)
	# Parry: Block beginnt in den ersten 4 Frames vor dem Einschlag
	r.player.guard_meter = 100.0
	r.player.flow = 50.0
	r.player.parry_cd = 0.0
	r.player.blocking = false
	r.player.hp = 1000.0
	r.player.stagger = 0.0
	r.player.combo_hits = 0
	r.player.counter_stance = 0.0
	enemy.hp = 1000.0
	enemy.move = ""
	enemy.stagger = 0.0
	enemy.freeze = 0.0
	enemy.facing = Vector3(-1, 0, 0)
	r._start_move(enemy, "Jab")
	for i in range(5):
		r.tick(Vector3.ZERO, 1.0 / 60.0, false)
	for i in range(4):
		r.tick(Vector3.ZERO, 1.0 / 60.0, true)
	check("parry", float(r.player.hp) == 1000.0 and enemy.move == "" and float(enemy.stagger) > 0.0 and float(r.player.counter_stance) > 0.0 and float(r.player.parry_cd) > 0.0 and float(r.player.flow) >= 61.0 and float(r.player.guard_meter) == 100.0)
	# Guard-Break: schwerer Treffer (30 Guard) bricht bei 10 Guard sofort
	r.player.blocking = false
	r.player.stagger = 0.0
	r.player.freeze = 0.0
	r.player.move = ""
	r.player.parry_cd = 0.0
	r.player.guard_meter = 10.0
	r.player.hp = 1000.0
	enemy.move = ""
	enemy.stagger = 0.0
	enemy.freeze = 0.0
	enemy.facing = Vector3(-1, 0, 0)
	r._start_move(enemy, "Heavy")
	r.tick(Vector3.ZERO, 1.0 / 60.0, true)
	r.tick(Vector3.ZERO, 1.0 / 60.0, true)
	for i in range(26):
		r.tick(Vector3.ZERO, 1.0 / 60.0, true)
	check("guard_break", float(r.player.guard_meter) == 0.0 and float(r.player.stagger) > 0.0 and not bool(r.player.blocking) and float(r.player.hp) == 1000.0)
	# Mora-Passiv: geblockter Heavy gibt nächstem Wurf +0,5 m Reichweite
	r.player.blocking = false
	r.player.stagger = 0.0
	r.player.freeze = 0.0
	r.player.move = ""
	r.player.guard_meter = 100.0
	r.player.parry_cd = 0.0
	r.player.char = "Mora"
	enemy.move = ""
	enemy.freeze = 0.0
	enemy.stagger = 0.0
	r._start_move(enemy, "Heavy")
	r.tick(Vector3.ZERO, 1.0 / 60.0, true)
	r.tick(Vector3.ZERO, 1.0 / 60.0, true)
	for i in range(26):
		r.tick(Vector3.ZERO, 1.0 / 60.0, true)
	check("mora_counterweight", int(r.player.grab_bonus) == 1 and float(r.player.guard_meter) == 70.0)
	# 8c) Tag-Relay: Launcher öffnet einmaliges Relay-Fenster (20 Flow, Skalierung bleibt)
	r.start_match()
	r.select_mode(1)
	mate = null
	enemy = null
	enemy_mate = null
	for f in r.fighters:
		if f.team == r.player.team:
			if f.id != r.player.id:
				mate = f
		elif enemy == null:
			enemy = f
		elif enemy_mate == null and f.team == enemy.team:
			enemy_mate = f
	isolate(r, [r.player, mate, enemy, enemy_mate])
	r.player.pos = Vector3(0.0, 0.0, 0.0)
	mate.pos = Vector3(0.4, 0.0, 0.6)
	enemy.pos = Vector3(1.4, 0.0, 0.0)
	enemy_mate.pos = Vector3(-16.0, 0.0, -16.0)
	enemy.hp = 1000.0
	enemy.combo_hits = 0
	enemy.combo_timer = 0.0
	enemy.relay_used = false
	enemy.relay_window = 0.0
	r.player.move = "Launcher"
	r.player.facing = Vector3(1, 0, 0)
	r._apply_hit(r.player, enemy, 75, true, "strike", r.MOVES["Launcher"], 1.3)
	var combo_at_launch: int = int(enemy.combo_hits)
	check("relay_window", float(enemy.relay_window) > 0.0 and int(enemy.relay_open_by) == int(r.player.id) and combo_at_launch == 1)
	mate.flow = 60.0
	mate.move = ""
	mate.facing = Vector3(1, 0, 0)
	var relay_ok: bool = r._try_relay(mate)
	check("relay_start", relay_ok and mate.move == "Relay Strike" and float(mate.flow) == 40.0 and bool(enemy.relay_used) and float(enemy.relay_window) == 0.0 and int(enemy.combo_hits) == combo_at_launch)
	mate.move = ""
	check("relay_once", not r._try_relay(mate))
	# 9) Eliminierung + Blutrausch + Bounty (Solo)
	r.select_mode(0)
	var victim = r._nearest_enemy(r.player, 100.0)
	isolate(r, [r.player, victim])
	r.player.pos = Vector3(0, 0, 0)
	victim.pos = Vector3(1.2, 0, 0)
	victim.hp = 30.0
	victim.flow = 0.0
	victim.kills = 3
	r.player.kills = 2
	r._update_bounty()
	var bounty_before: bool = bool(victim.bounty) and not bool(r.player.bounty)
	r.player.hp = 500.0
	r.player.bloodrush = 0
	r.player.facing = Vector3(1, 0, 0)
	r._start_move(r.player, "Jab")
	advance(r, 12)
	# Bounty-Ziel: +120 KO-Heilung, +100 Bounty-Heilung, +2 Blutrausch-Stapel (Basis + Bounty)
	check("elite_elim", bounty_before and bool(victim.eliminated) and int(r.player.kills) == 3 and int(r.player.bloodrush) == 2 and float(r.player.hp) == 720.0 and bool(r.player.bounty))
	var drop_near := false
	for key in r.pods.keys():
		var pnode: Node3D = r.pods[key].node
		if pnode.visible and Vector2(pnode.position.x - float(victim.pos.x), pnode.position.z - float(victim.pos.z)).length() < 0.5:
			drop_near = true
	check("bounty_drop", drop_near)
	# 10) Storm: Schaden außerhalb + Schrumpfung
	r.select_mode(0)
	var camper = r._nearest_enemy(r.player, 100.0)
	isolate(r, [r.player, camper])
	camper.pos = Vector3(-10.0, 0, 0)
	camper.ai.timer = 99.0
	r.player.pos = Vector3(19.9, 0, 0)
	r.player.hp = 1000.0
	r.storm_clock = 26.0
	var hp_storm: float = r.player.hp
	advance(r, 40)
	check("storm_damage", r.storm_radius < 20.0 and float(r.player.hp) < hp_storm)
	# 11) Match-Ende: alle Gegner eliminieren
	r.select_mode(0)
	r.profile.data = r.profile._defaults()
	for f in r.fighters:
		if f.team != r.player.team:
			r._eliminate(f, r.player, "Test")
	r._check_match_end()
	check("match_end", r.match_over and int(r.winner_team) == int(r.player.team) and int(r.player.kills) == 11)
	check("profile_match", not r.last_rewards.is_empty() and int(r.last_rewards.xp) > 0 and bool(r.last_rewards.won) and int(r.profile.data.matches) == 1)
	r._record_profile(1)
	check("profile_once", int(r.profile.data.matches) == 1)
	# 12) Bot-Kampf über längere Zeit (Trios)
	r.bot_block_chance = 0.42
	r.select_mode(2)
	advance(r, 2400, Vector3.ZERO)
	r.bot_block_chance = 0.0
	var any_hit := false
	var loot_taken := false
	for f in r.fighters:
		if int(f.kills) > 0 or float(f.hp) < 990.0 or int(f.od_charge) > 0 or float(f.od_ticks) > 0.0:
			any_hit = true
	for key in Roster.WEAPON_ORDER:
		if not bool(r.weapons[key].available):
			loot_taken = true
	check("bot_sim", any_hit and loot_taken and r.fighters.size() == 12)
	# 13) Spieler-Input via Buffer
	r.select_mode(0)
	var spacer = r._nearest_enemy(r.player, 100.0)
	isolate(r, [r.player, spacer])
	spacer.pos = Vector3(-18.0, 0, 0)
	r.player.pos = Vector3(18.0, 0, 0)
	r.queue("special0")
	advance(r, 1)
	check("input_buffer", r.player.move == String(Roster.CHARACTERS[r.player.char].specials[0].name))
	# 14) Overdrive + Finisher
	r.start_match()
	spacer = r._nearest_enemy(r.player, 100.0)
	isolate(r, [r.player, spacer])
	spacer.pos = Vector3(-18.0, 0, 0)
	r.player.pos = Vector3(18.0, 0, 0)
	r.player.od_charge = 100
	r.queue("overdrive")
	advance(r, 1)
	check("overdrive_on", float(r.player.od_ticks) > 0.0 and int(r.player.od_charge) == 0)
	r.queue("overdrive")
	advance(r, 1)
	check("overdrive_finisher", r.player.move == String(Roster.CHARACTERS[r.player.char].overdrive.finisher))
	# 15) Profil: Belohnungen, Persistenz, Palette & Meisterschaft
	var ProfileScript = load("res://profile.gd")
	var test_path := "user://neon_profile_smoke.json"
	if FileAccess.file_exists(test_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(test_path))
	var prof = ProfileScript.new(test_path, true)
	prof.reset()
	var rewards: Dictionary = prof.record_match(true, 1, 4, 900, "Kai", "SOLO 12")
	check("profile_rewards", int(rewards.xp) == 150 and int(rewards.level) == 2 and int(prof.data.matches) == 1 and int(prof.data.wins) == 1 and int(prof.data.kos) == 4 and FileAccess.file_exists(test_path))
	check("profile_palette_locked", not prof.palette_unlocked("Kai", 2) and prof.palette_index("Kai") == 0)
	var pal: int = prof.cycle_palette("Kai")
	check("profile_palette_cycle", pal == 1 and prof.palette_index("Kai") == 1 and prof.color("Kai") == Color("#ff5f8f"))
	prof.record_match(true, 1, 5, 1200, "Kai", "DUOS 6x2")
	check("profile_palette_unlock", prof.palette_unlocked("Kai", 2) and prof.level_of("Kai") >= 3)
	var prof2 = ProfileScript.new(test_path, false)
	check("profile_reload", int(prof2.data.matches) == 2 and int(prof2.data.wins) == 2 and int(prof2.data.kos) == 9 and prof2.palette_index("Kai") == 1)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(test_path))
	# 16) Netzwerk: Snapshot-Roundtrip + Remote-Steuerung auf dem Host
	r.start_match()
	r.profile.save_enabled = false
	r.player.pos = Vector3(2.0, 0.0, -3.0)
	r.player.hp = 777.0
	r.storm_radius = 12.5
	r.notice = "NET TEST"
	r.notice_timer = 2.0
	r.feed = [["TEST", 4.0, Color("#ff668a")]]
	r.weapons["bat"].available = false
	var snap: Array = r._encode_snapshot()
	var r2 = load("res://royale.tscn").instantiate()
	root.add_child(r2)
	r2.set_physics_process(false)
	r2.profile.save_enabled = false
	r2._apply_snapshot(snap)
	check("net_snapshot", is_equal_approx(float(r2.player.pos.x), 2.0) and is_equal_approx(float(r2.player.pos.z), -3.0) and float(r2.player.hp) == 777.0 and is_equal_approx(float(r2.storm_radius), 12.5) and r2.notice == "NET TEST" and r2.feed.size() == 1 and not bool(r2.weapons["bat"].available))
	r2.queue_free()
	# Simulierter Client an Slot 1 steuert den Kämpfer auf dem Host
	r.start_match()
	var remote_f = r._fighter_by_id(1)
	remote_f.pos = Vector3(0.0, 0.0, 6.0)
	r.net_mode = "host"
	r.net_controlled[1] = 2
	r.remote_inputs[1] = {"dir": Vector3(1, 0, 0), "block": false}
	var rx_before: float = remote_f.pos.x
	advance(r, 20)
	check("net_remote_input", float(remote_f.pos.x) > rx_before + 1.0)
	r.net_mode = ""
	r.net_controlled.clear()
	r.remote_inputs.clear()
	# 17) Arena-Brawler-Kampf: Wegschleudern, Landung, Verfolgung, String, Luftkombo, Aufladen
	var duel := func(gap: float) -> Dictionary:
		r.select_mode(0)
		var other: Dictionary = r._nearest_enemy(r.player, 100.0)
		isolate(r, [r.player, other])
		r.player.pos = Vector3.ZERO
		r.player.facing = Vector3(1, 0, 0)
		other.pos = Vector3(gap, 0, 0)
		other.ai.timer = 99.0
		other.flow = 100.0
		return other
	foe = duel.call(1.3)
	r.queue("heavy")
	advance(r, 32)
	check("knockback_flight", bool(foe.flung) and float(foe.height) > 0.2 and float(foe.pos.x) > 2.5 and float(r.player.chase_time) > 0.0)
	var flow_before: float = r.player.flow
	r.queue("dash")
	advance(r, 1)
	check("chase_teleport", r.player.move == "Vanish Strike" and float(r.player.pos.x) > float(foe.pos.x) and float(r.player.flow) < flow_before - 14.0)
	advance(r, 110)
	check("landing", float(foe.height) == 0.0 and not bool(foe.flung) and float(r.player.height) == 0.0)
	# J J J J läuft als String durch und endet mit dem Schmetterschlag
	foe = duel.call(1.3)
	var seen := {}
	for i in range(110):
		if String(r.player.buffer) == "" and not seen.has("Smash"):
			r.queue("light")
		r.tick(Vector3.ZERO, 1.0 / 60.0)
		seen[String(r.player.move)] = true
	check("light_string", seen.has("Jab") and seen.has("Cross") and seen.has("Roundhouse") and seen.has("Smash") and int(r.player.damage_dealt) >= 190)
	# Launcher, danach folgt der Angreifer in die Luft
	foe = duel.call(1.3)
	r.queue("launcher")
	advance(r, 20)
	r.queue("light")
	var air_hit := false
	for i in range(40):
		r.tick(Vector3.ZERO, 1.0 / 60.0)
		if int(foe.combo_hits) >= 2 and float(foe.height) > 0.5 and float(r.player.height) > 0.5:
			air_hit = true
	check("air_combo", air_hit)
	# Energie-Sprint auf Distanz
	foe = duel.call(6.0)
	r.queue("light")
	advance(r, 30)
	check("homing_attack", float(foe.hp) < 1000.0 and float(r.player.pos.x) > 3.0)
	# Wandeinschlag an der kreisrunden Arenagrenze
	foe = duel.call(1.3)
	r.player.pos = Vector3(15.5, 0, 0)
	foe.pos = Vector3(16.8, 0, 0)
	foe.stagger = 0.4      # bleibt stehen, statt Loot zu holen
	r.storm_radius = 20.0
	r.queue("heavy")
	advance(r, 45)
	check("wall_splat", float(foe.hp) <= 875.0 and Vector2(float(foe.pos.x), float(foe.pos.z)).length() <= 20.01)
	# Aufladen + Snapshot überträgt Flughöhe
	foe = duel.call(12.0)
	r.player.flow = 10.0
	foe.ai.timer = 99.0
	for i in range(30):
		r.tick(Vector3.ZERO, 1.0 / 60.0, false, true)
	check("charge", bool(r.player.charging) and float(r.player.flow) > 20.0 and int(r.player.od_charge) >= 3)
	r.player.height = 1.5
	check("net_height", is_equal_approx(float(r._encode_snapshot()[17][0][51]), 1.5))
	# Dash weicht einem aktiven Angriff aus
	foe = duel.call(1.2)
	foe.facing = Vector3(-1, 0, 0)
	r.player.flow = 50.0
	r._start_move(foe, "Heavy")
	foe.frame = 15
	r._start_move(r.player, "Dash")
	r.player.dash_dir = Vector3(0, 0, 1)
	advance(r, 3)
	check("perfect_dodge", float(r.player.hp) == 1000.0 and float(r.player.flow) >= 62.0)
	# Jinx' Finisher landet hinter dem Ziel und trifft
	r.select_character(3)
	foe = duel.call(2.0)
	foe.facing = Vector3(-1, 0, 0)
	r._start_move(r.player, "Broken Panel", Roster.CHARACTERS["Jinx"].overdrive)
	advance(r, 20)
	check("jinx_finisher_hits", float(foe.hp) <= 800.0)
	# Kais Clips dürfen fremde Frisuren nicht verbiegen; kleine Figuren stehen auf dem Boden
	var mora: Node3D = preload("res://vroid_character.gd").build("Mora", Color.RED)
	r.add_child(mora)
	var idle: Animation = mora.get_meta("vroid_anim_player").get_animation("Idle")
	var hair_tracks := 0
	var hip_y := 0.0
	for i in range(idle.get_track_count()):
		var bone := String(idle.track_get_path(i).get_concatenated_subnames())
		if bone.begins_with("J_Sec_"):
			hair_tracks += 1
		if bone == "J_Bip_C_Hips" and idle.track_get_type(i) == Animation.TYPE_POSITION_3D:
			hip_y = (idle.track_get_key_value(i, 0) as Vector3).y
	check("no_foreign_hair", hair_tracks == 0)
	check("feet_on_ground", hip_y > 0.8 and hip_y < 0.96)
	mora.queue_free()
	# 20) Arena: Kampffläche eben, Zaun und Laternen zerbrechen, neue Runde repariert sie
	var flat := true
	for i in range(64):
		var spot := Vector2.from_angle(TAU * i / 64.0) * (20.9 * float(i % 4 + 1) / 4.0)
		flat = flat and r.arena.height(spot.x, spot.y) == 0.0
	check("arena_flat", flat)
	r.select_mode(0)
	check("arena_intact", r.arena.broken_count() == 0)
	foe = r._nearest_enemy(r.player, 100.0)
	isolate(r, [r.player, foe])
	r.player.pos = Vector3(0, 0, -3)
	foe.pos = Vector3(3.5, 0, 3.5)
	foe.ai.timer = 99.0
	foe.flung = true
	foe.height = 0.6
	foe.kb = Vector3(14, 0, 14)
	advance(r, 30)
	check("arena_breaks", r.arena.broken_count() >= 1)
	r.select_mode(0)
	check("arena_repaired", r.arena.broken_count() == 0)
	r.rebuild_arena(0)
	advance(r, 2)
	check("arena_low_detail", r.arena.detail == 0 and r.arena_lights.size() > 5 and is_instance_valid(r.arena_lights[0].node))
	r.rebuild_arena(1)
	# 21) Jeder Kämpfer hat eigene Bewegungen und Effekte für alle Angriffe
	var Clips = preload("res://hero_clips.gd")
	var Sign = preload("res://signature.gd")
	var own_moves := true
	var own_cues := true
	var unique := true
	for name in Roster.CHARS:
		var table: Dictionary = Clips.table(name)
		var wanted: Array = ["Idle", "Stance", "Run", "Guard", "Charge", "Rush", "Jab", "Cross", "Roundhouse", "Smash", "Heavy", "Launcher", "Awaken", "Ult", "Win"]
		for spec in Roster.CHARACTERS[name].specials:
			wanted.append(String(spec.name))
			own_cues = own_cues and Sign.CUES.has(String(spec.name))
		wanted.append(String(Roster.CHARACTERS[name].overdrive.finisher))
		own_cues = own_cues and Sign.CUES.has(String(Roster.CHARACTERS[name].overdrive.finisher))
		for clip in wanted:
			own_moves = own_moves and table.has(clip)
		for other in Roster.CHARS:
			if other != name:
				unique = unique and str(Clips.table(other).Heavy.keys) != str(table.Heavy.keys) and str(Clips.table(other).Stance.keys) != str(table.Stance.keys)
	check("own_moves", own_moves and unique)
	check("own_effects", own_cues)
	# 22) Ultimates: Aktivierung und Finisher spielen ihre Szene ab, danach läuft das Match sauber weiter
	r.present_headless = true
	for slot in range(5):
		r.select_character(slot)
		foe = duel.call(1.4)
		r.player.od_charge = 100
		r.queue("overdrive")
		advance(r, 1)
		var awaken: bool = r.cinematic_timer > 0.0 and String(r.cine.get("phase", "")) == "awaken"
		var ticks_before: int = r.sim_tick
		advance(r, 90)
		var frozen: bool = r.sim_tick == ticks_before
		advance(r, 60)
		foe.pos = r.player.pos + r.player.facing * 1.4
		foe.kb = Vector3.ZERO
		foe.stagger = 9.0
		r.player.parry_ready = true
		r.queue("overdrive")
		var scene_seen := false
		var poses_ok := true
		for i in range(420):
			advance(r, 1)
			if not r.cine.is_empty() and r.cine.phase == "ult":
				scene_seen = true
				poses_ok = poses_ok and r.player.node.position.distance_to(r.cine.origin) < 0.01
		var total: int = 230 if slot == 2 else int(r._move_data(r.player, String(Roster.CHARACTERS[r.player.char].overdrive.finisher))[3])
		check("ultimate_%s" % r.player.char, awaken and frozen and scene_seen and poses_ok and r.cine.is_empty() and r.cinematic_timer <= 0.0 and r.arena.visible
			and float(foe.hp) <= 1000.0 - total and float(foe.hp) > 1000.0 - total - 60.0)
	# Szene abbrechen und neue Runde starten hinterlässt nichts
	foe = duel.call(1.4)
	r._start_scene(r.player, "ult", foe)
	advance(r, 20)
	r.start_match()
	check("scene_reset", r.cine.is_empty() and r.cinematic_timer == 0.0 and r.arena.visible)
	r.present_headless = false
	r.select_character(0)
	# 23) Alle im Code benutzten Klänge liegen als Datei vor
	var audio = root.get_node("Audio")
	var missing: Array = []
	var pattern := RegEx.create_from_string("(?:_sfx|play_sfx|_ui_sound|_announce)\\(\"([a-z_0-9]+)\"(?:, \"([a-z_0-9]+)\")?")
	for file in ["royale.gd", "lab.gd", "menu.gd", "signature.gd", "coach.gd"]:
		for hit in pattern.search_all(FileAccess.get_file_as_string("res://" + file)):
			var key := hit.get_string(2) if hit.get_string(2) != "" else hit.get_string(1)
			if not audio.has_sound(key) and not missing.has(key):
				missing.append(key)
	for key in Sign.SOUND.values():
		if not audio.has_sound(String(key)):
			missing.append(key)
	if not missing.is_empty():
		print("fehlende Sounds: ", missing)
	check("sounds_exist", missing.is_empty())
	audio.set_music_volume(0.0)
	var muted := AudioServer.is_bus_mute(AudioServer.get_bus_index("Music"))
	audio.set_music_volume(0.7)
	check("volume", muted and not AudioServer.is_bus_mute(AudioServer.get_bus_index("Music")))
	# 24) Teamfarbe: eigene Figur und Gegner bekommen verschiedene Kanten
	r.start_match()
	advance(r, 5)
	check("team_edge", r.hud.teal_of(r.player) != r.hud.teal_of(r.fighters[5]) and r.VroidChar.TEAM_OWN != r.VroidChar.TEAM_FOE)
	# Jede Technik hat ein eigenes Symbol, Waffen ebenso
	var icons_ok := true
	for name in Roster.CHARS:
		for key in ["1", "2", "3", "od"]:
			icons_ok = icons_ok and r.hud.icon("%s_%s" % [name.to_lower(), key]) != null
	for key in Roster.WEAPON_ORDER:
		icons_ok = icons_ok and r.hud.icon("weapon_" + key) != null
	check("skill_icons", icons_ok)
	# 25) Tipps im Match: erscheinen, lassen sich weiterschalten und abstellen
	r.profile.data.tips_left = 3
	r.start_match()
	var tip_first: String = String(r.coach.lesson().id)
	r.coach.skip()
	var tip_second: String = String(r.coach.lesson().id)
	r.coach.active = false
	check("tips", tip_first == "string" and tip_second == "air")
	# 26) Kombo-Trainer: jede Lektion ist mit den genannten Tasten schaffbar
	r.training = true
	r.start_match()
	check("trainer_start", r.fighters.size() == 2 and r.coach.lessons().size() == 8)
	var keys := {"string": ["light"], "air": ["launcher", "light"], "chase": ["heavy", "dash"], "homing": ["light"],
		"special": ["special0", "special1", "special2"], "overdrive": ["overdrive"]}
	for number in range(8):
		var id: String = String(r.coach.lesson().id)
		var step := 0
		for i in range(1500):
			if r.coach.index != number or r.coach.finished:
				break
			if r.coach.praise > 0.0:
				pass
			elif keys.has(id) and String(r.player.buffer) == "":
				var list: Array = keys[id]
				var cmd: String = list[mini(r.coach.got, list.size() - 1)]
				if id == "special":
					cmd = list[step % 3]
				if id == "overdrive" and r.coach.got == 1 and r._flat_dist(r.player.pos, r.fighters[1].pos) > 2.0:
					pass      # erst herankommen lassen
				elif String(r.player.move) == "" or (id in ["string", "air", "chase"] and int(r.player.hits_done) > 0):
					r.queue(cmd)
					step += 1
			r.tick(Vector3.ZERO, 1.0 / 60.0, id == "guard", id == "charge")
		check("trainer_%s" % id, r.coach.index == number + 1)
	check("trainer_done", r.coach.finished and not r.match_over)
	r.training = false
	r.start_match()
	# 26b) Freies Training: Partner, Schaden, Eingaben
	r.training = true
	r.start_match()
	r.coach.toggle_free()
	r.coach.next_dummy()
	r.fighters[1].pos = r.player.pos + Vector3(0, 0, -1.2)
	advance(r, 20)
	var guards: bool = bool(r.fighters[1].blocking)
	r.coach.next_dummy()
	var attacks := false
	for i in range(900):
		r.tick(Vector3.ZERO, 1.0 / 60.0)
		attacks = attacks or String(r.fighters[1].move) != ""
	r.coach.dummy_mode = 0
	r.coach.reset_places()
	advance(r, 2)
	for i in range(70):
		if String(r.player.move) == "" or int(r.player.hits_done) > 0:
			r.queue("light")
		r.tick(Vector3.ZERO, 1.0 / 60.0)
	check("free_dummy", guards and attacks)
	check("free_damage", r.coach.best_damage > 80 and r.coach.inputs.size() > 1 and float(r.player.flow) > 99.0)
	r.training = false
	r.start_match()
	# 26c) Tipps klappen nach der ersten geschafften Kombo ein und bleiben weg
	r.profile.data.tips_left = 3
	r.start_match()
	r.elapsed = 5.0
	r.coach.got = 99
	for i in range(120):
		r.coach.observe(1.0 / 60.0)
	check("tips_fold", not r.coach.active and int(r.profile.data.tips_left) == 0 and r.coach.folded > 0.0)
	# 26d) Pause: hält das Spiel an, Esc führt durch die Seiten zurück
	var esc := InputEventKey.new()
	esc.physical_keycode = KEY_ESCAPE
	esc.pressed = true
	r._unhandled_key_input(esc)
	var stopped: bool = r.pause.is_open() and paused
	r.pause._show("settings")
	r.pause._input(esc)
	var back: bool = r.pause.page == "main"
	r.pause._input(esc)
	check("pause", stopped and back and not r.pause.is_open() and not paused and r.hud.visible)
	# 26e) Einstellungen wirken sofort
	var panel = r.pause.pages.settings
	panel.toggle("bots")
	panel.toggle("hud")
	panel.toggle("cb")
	var wide: float = r.hud.size.x * r.hud.scale.x
	check("settings_apply", is_equal_approx(r.bot_block_chance, 0.62) and is_equal_approx(r.hud.scale.x, 1.15) and absf(wide - r.hud.get_viewport_rect().size.x) < 1.0 and r.Ui.color_blind)
	panel.toggle("cb")
	r.profile.data.hud = 1
	r.hud.fit()
	# 26f) Bots nutzen Overdrive, Ultimate, Techniken und Waffen
	r.profile.data.bots = 1
	r.apply_bot_level()
	r.net_dedicated = true
	var used_by_bots := {}
	for m in range(2):
		r.start_match()
		r.rng.seed = 100 + m
		for i in range(60 * 70):
			r.tick(Vector3.ZERO, 1.0 / 60.0)
			for f in r.fighters:
				if r.FINISHERS.has(String(f.move)):
					used_by_bots["ult"] = true
				elif String(f.move).begins_with("Weapon"):
					used_by_bots["weapon"] = true
				elif float(f.od_ticks) > 0.0:
					used_by_bots["od"] = true
				if int(f.parries) > 0:
					used_by_bots["parry"] = true
			if r.match_over:
				break
	check("bots_use_all", used_by_bots.size() == 4)
	r.net_dedicated = false
	r.bot_block_chance = 0.0
	r.start_match()
	# 26g) Aufheben-Hinweis, Trefferrichtung, Böden, Auswertung
	r.player.pos = r.weapons["bat"].node.position
	check("pickup_hint", String(r.near_item(r.player)[1]).contains("E-Schläger"))
	var hitter: Dictionary = r.fighters[3]
	hitter.pos = Vector3(0, 0, 1.0)
	r.player.pos = Vector3.ZERO
	r._apply_hit(hitter, r.player, 50, false, "strike", [0, 0, 0, 50, 2], 1.0)
	check("hurt_mark", r.hurt_marks.size() == 1 and int(hitter.best_run) == 1)
	check("surfaces", r.arena.surface(0, 0) == "wood" and r.arena.surface(6.5, 0) == "stone" and ["grass", "dirt"].has(r.arena.surface(-13, 13)))
	for ground in ["wood", "stone", "grass", "dirt", "wet"]:
		check("step_" + ground, audio.has_sound("step_" + ground))
	r._eliminate(r.player, hitter, "Test")
	check("result_stats", float(r.player.out_time) >= 0.0 and r.profile.record_match(false, 5, 1, 400, "Kai", "SOLO 12").has("bar_to"))
	# 27) Leistungstest: Auswertung stimmt
	var frames := PackedFloat32Array()
	for i in range(99):
		frames.append(0.01)
	frames.append(0.05)
	var bench: Dictionary = load("res://bench.gd").summary(frames)
	check("bench_summary", int(bench.mean) == 96 and int(bench.worst) == 20)
	# 28) Menü: Regler und Schalter
	var menu = load("res://menu.tscn").instantiate()
	root.add_child(menu)
	menu.settings.set_volume("music", 0.33)
	var stepped: bool = is_equal_approx(float(menu.profile.data.music_vol), 0.35)
	menu.toggle_mute()
	var silent: bool = float(menu.profile.data.music_vol) == 0.0
	menu.toggle_mute()
	check("menu_volume", stepped and silent and is_equal_approx(float(menu.profile.data.music_vol), 0.35))
	menu.settings.set_volume("music", 0.7)
	menu.profile.save()
	var fits := true
	for i in range(menu.ITEMS.size()):
		fits = fits and menu.button_rect(i).end.y < 660.0
	check("menu_fits", fits and menu.item_index("trainer") >= 0)
	menu.queue_free()
	await process_frame
	await process_frame
	var passed := 0
	for v in results:
		if v:
			passed += 1
	if passed == results.size():
		print("Royale smoke passed (", passed, " checks)")
		quit(0)
	else:
		var failed: Array = []
		for i in range(results.size()):
			if not results[i]:
				failed.append(i)
		printerr("Royale smoke failed at indices: ", failed, " of ", results.size())
		quit(1)
