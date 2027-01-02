extends SceneTree

# Belastungstest: ein Host und viele echte Mitspieler, die ununterbrochen laufen und schlagen.
# Start über Tools/net/stress.sh. Gemessen wird, was bei jedem Mitspieler wirklich ankommt.

var got := 0
var last := 0
var worst := 0
var bytes_from := 0

func arg(key: String, fallback := "") -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--%s=" % key):
			return a.substr(key.length() + 3)
	return fallback

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var net = root.get_node("Net")
	var r = load("res://royale.tscn").instantiate()
	root.add_child(r)
	r.profile.save_enabled = false
	var seconds := float(arg("seconds", "15"))
	var clients := int(arg("clients", "5"))
	var hosting: bool = arg("role") == "host"
	var wait_end := Time.get_ticks_msec() + 45000
	while Time.get_ticks_msec() < wait_end and not (r.net_heroes.size() >= clients if hosting else r.net_first_snapshot_logged):
		await physics_frame
	if hosting:
		r.start_match()
		var t0 := Time.get_ticks_msec()
		var ticks: int = r.sim_tick
		bytes_from = r.net_bytes
		while Time.get_ticks_msec() - t0 < seconds * 1000.0:
			for f in r.fighters:      # niemand scheidet aus, sonst endet die Last
				f.hp = maxf(float(f.hp), 600.0)
			r.storm_clock = 0.0
			await physics_frame
		var present: int = r.net_heroes.size()
		var ping: int = net.ping_ms()
		var span := (Time.get_ticks_msec() - t0) / 1000.0
		print("STRESS host: %d von %d Mitspielern, %.0f Ticks/s (Soll 60), %.1f KB/s je Mitspieler, schlechtester Ping %d ms" % [
			present, clients, (r.sim_tick - ticks) / span, (r.net_bytes - bytes_from) / 1024.0 / span, ping])
		await create_timer(4.0).timeout
		quit(0 if present == clients else 1)
		return
	net.snapshot_received.connect(func(_s):
		var now := Time.get_ticks_msec()
		if last > 0:
			worst = maxi(worst, now - last)
		last = now
		got += 1)
	await create_timer(4.0).timeout
	got = 0
	worst = 0
	var start := Time.get_ticks_msec()
	while Time.get_ticks_msec() - start < (seconds - 5.0) * 1000.0 and net.is_connected_to_host():
		r.net_pending_cmds.append(["light", "heavy", "dash", "special0", "launcher"][randi() % 5])
		for i in range(8):
			await physics_frame
	var span2 := maxf((Time.get_ticks_msec() - start) / 1000.0, 0.1)
	print("STRESS %s: %.1f Stände/s (Soll 20), längste Lücke %d ms, Ping %d ms" % [arg("role"), got / span2, worst, net.ping_ms()])
	await create_timer(6.0).timeout
	quit(0 if got / span2 > 15.0 else 1)
