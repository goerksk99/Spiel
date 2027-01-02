extends SceneTree

# Online-Test mit echten Prozessen: ein Host und zwei Mitspieler über ENet auf localhost.
# Start über Tools/net/net_test.sh. Jeder Prozess prüft, was er selbst sieht.

var r
var role := ""
var ok := {}
var net

func arg(key: String, fallback := "") -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--%s=" % key):
			return a.substr(key.length() + 3)
	return fallback

func _initialize() -> void:
	call_deferred("run")

func check(id: String, value: bool) -> void:
	ok[id] = value
	print("%s %s %s" % [role, "OK  " if value else "FAIL", id])

# Wartet höchstens so viele Sekunden, bis die Bedingung gilt
func until(seconds: float, cond: Callable) -> bool:
	var end := Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < end:
		if cond.call():
			return true
		await physics_frame
	return cond.call()

func run() -> void:
	role = arg("role")
	net = root.get_node("Net")
	r = load("res://royale.tscn").instantiate()
	root.add_child(r)
	r.present_headless = true
	r.profile.select_char(arg("hero", "Kai"))
	if role == "host":
		await host()
	else:
		await client()
	var bad := ok.values().count(false)
	print("%s fertig: %d/%d" % [role, ok.size() - bad, ok.size()])
	quit(1 if bad > 0 else 0)

func host() -> void:
	check("beide_da", await until(25.0, func(): return r.net_heroes.size() == 2))
	check("figuren", String(r.fighters[1].char) == "Yuna" and String(r.fighters[2].char) == "Ren")
	for f in r.fighters:
		if int(f.id) > 2:
			r._eliminate(f, null, "Test")
	var a: Dictionary = r.fighters[1]
	var b: Dictionary = r.fighters[2]
	r.player.pos = Vector3(5, 0, 0)
	a.pos = Vector3(0, 0, 0.7)
	b.pos = Vector3(0, 0, -0.7)
	a.facing = Vector3(0, 0, -1)
	a.od_charge = 100
	r.storm_phase = 0
	r.storm_clock = 0.0
	var bytes: int = r.net_bytes
	var t0: int = r.sim_tick
	var seen := {"scene": false, "own": false}
	check("ultimate_laeuft", await until(20.0, func():
		b.pos = a.pos + a.facing * 1.4 if float(b.scene_time) <= 0.0 and float(b.freeze) <= 0.0 else b.pos
		b.stagger = maxf(float(b.stagger), 0.3)
		b.invuln = 0.0
		if float(a.scene_time) > 0.0 and String(a.scene_phase) == "ult":
			seen.scene = true
		seen.own = seen.own or r.cinematic_timer > 0.0
		return seen.scene and float(a.scene_time) <= 0.0))
	check("host_ohne_szene", not seen.own)
	check("host_lief_weiter", r.sim_tick - t0 > 200)
	check("treffer", float(b.hp) < 850.0)
	print("host Daten: %.1f KB/s je Mitspieler" % [(r.net_bytes - bytes) / 1024.0 / maxf((r.sim_tick - t0) / 60.0, 0.1)])
	r._eliminate(r.player, null, "Test")
	check("laeuft_ohne_host", not r.match_over)
	await create_timer(1.0).timeout
	r._eliminate(b, a, "Test")
	check("ende", await until(3.0, func(): return r.match_over and r.winner_team == int(a.team)))
	r.win_time = r.NET_RESTART - 3.0
	check("neustart", await until(6.0, func(): return not r.match_over))
	check("figuren_bleiben", String(r.fighters[1].char) == "Yuna" and String(r.fighters[2].char) == "Ren")
	await create_timer(3.0).timeout
	# Abbruch: Host verschwindet kurz und kommt wieder, die Mitspieler verbinden sich von selbst neu
	var old: Array = r.net_peer_slots.keys()
	net.close()
	for id in old:
		r._on_net_peer_left(id)
	await create_timer(2.5).timeout
	check("host_zurueck", net.host_game(int(arg("port", "7777"))))
	check("alle_wieder_da", await until(20.0, func(): return r.net_heroes.size() == 2))
	check("ping", net.ping_ms() >= 0)
	await create_timer(3.0).timeout

func client() -> void:
	var first := role == "c1"
	var slot := 1 if first else 2
	check("platz", await until(25.0, func(): return int(net.my_slot) == slot and int(r.player.id) == slot))
	check("figuren", await until(5.0, func(): return String(r.fighters[1].char) == "Yuna" and String(r.fighters[1].body) == "Yuna" and String(r.fighters[2].body) == "Ren"))
	var saw := {"awaken": false, "ult": false, "wait": 0}
	check("ultimate_gesehen", await until(25.0, func():
		if first and r.cinematic_timer <= 0.0:
			saw.wait += 1
			if int(saw.wait) % 30 == 0 and (int(r.player.od_charge) >= 100 or float(r.player.od_ticks) > 0.0):
				r.net_pending_cmds.append("overdrive")
		if not r.cine.is_empty():
			saw[String(r.cine.phase)] = true
		return saw.ult and r.cinematic_timer <= 0.0))
	check("aktivierung_nur_eigene", saw.awaken == first)
	check("schaden", await until(3.0, func(): return float(r.fighters[2].hp) < 850.0))
	if first:
		check("kombozaehler", int(r.player.run) > 0)
	check("ende", await until(10.0, func(): return r.match_over))
	check("platzierung", int(r.player.place) == (0 if first else 2))
	check("ergebnis", not r.last_rewards.is_empty())
	check("neustart", await until(8.0, func(): return not r.match_over and r.sim_tick < 600))
	check("noch_am_platz", int(r.player.id) == slot and String(r.player.body) == ("Yuna" if first else "Ren"))
	check("warnung", await until(12.0, func(): return r.net_warning().contains("VERLOREN")))
	check("neu_verbunden", await until(20.0, func(): return r.net_warning() == "" and net.is_connected_to_host() and r.net_quiet < 0.5))
	check("ping", net.ping_ms() >= 0)
	await create_timer(6.0).timeout      # dableiben, bis der Host beide gezählt hat
