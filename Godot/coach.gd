extends RefCounted

# NEON BREAKERS – Tipps im Match und geführter Kombo-Trainer.
# Beides nutzt dieselben Lektionen: Im Match erscheinen die wichtigsten als kleine
# Karte und verschwinden, sobald man sie ausgeführt hat; im Trainer steht ein
# Übungspartner bereit und jede Lektion wird der Reihe nach abgehakt.

const Roster = preload("res://roster.gd")

const LESSONS := [
	{"id": "string", "keys": ["J", "J", "J", "J"], "title": "SCHLAGFOLGE", "text": "Viermal J im Takt. Der letzte Schlag schmettert den Gegner weg."},
	{"id": "air", "keys": ["I", "J", "J"], "title": "LUFTKOMBO", "text": "I schleudert hoch, du springst mit. Direkt danach J, J."},
	{"id": "chase", "keys": ["K", "SHIFT"], "title": "VERFOLGEN", "text": "K schleudert weg. Solange der Gegner fliegt: Shift, und du bist hinter ihm."},
	{"id": "homing", "keys": ["J"], "title": "SPRINTANGRIFF", "text": "Auf Abstand J oder K drücken: Du stürmst von selbst zum Ziel."},
	{"id": "guard", "keys": ["L"], "title": "BLOCKEN", "text": "L halten, sobald er ausholt. Im letzten Moment gedrückt wird es ein Parry."},
	{"id": "special", "keys": ["1", "2", "3"], "title": "SPECIALS", "text": "Drei eigene Techniken, bezahlt mit Flow (blauer Balken)."},
	{"id": "charge", "keys": ["C"], "title": "AUFLADEN", "text": "C halten: Flow und Overdrive füllen sich. Dabei bist du schutzlos."},
	{"id": "overdrive", "keys": ["P", "P"], "title": "OVERDRIVE UND ULTIMATE", "text": "P zündet den Overdrive. Nah am Gegner nochmal P für die Ultimate."},
]
const TIPS := ["string", "air", "homing", "chase", "charge"]      # Auswahl fürs Match
const TIP_TIME := 12.0
const PAUSE := 1.3

var r
var index := 0
var got := 0                  # erledigte Tasten der aktuellen Lektion
var clock := 0.0
var praise := 0.0             # > 0: "Geschafft" wird gezeigt
var finished := false
var active := false
var counted := false
var used := {}
var idle := 0.0
var swing_wait := 1.2
var folded := 0.0             # > 0: Tipps wurden gerade eingeklappt, Hinweiszeile läuft aus
# Freies Training (F2)
const DUMMIES := ["STEHT", "BLOCKT", "GREIFT AN", "ZUFALL"]
const INPUT_NAMES := {"light": "J", "heavy": "K", "launcher": "I", "dash": "SHIFT", "special0": "1", "special1": "2",
	"special2": "3", "overdrive": "P", "interact": "E", "throw": "G", "relay": "T"}
var free := false
var dummy_mode := 0
var dummy_now := 0
var dummy_wait := 0.0
var endless := true           # Flow und Overdrive immer voll
var inputs: Array = []        # [Taste, Tick], neueste zuletzt
var combo_damage := 0
var best_damage := 0
var foe_hp := 1000.0

func _init(royale) -> void:
	r = royale

func begin() -> void:
	index = 0
	finished = false
	counted = false
	praise = 0.0
	free = false
	folded = 0.0
	inputs = []
	combo_damage = 0
	best_damage = 0
	active = r.training or (r.profile != null and int(r.profile.data.tips_left) > 0 and not r.net_dedicated)
	_open()

# Tipps mitten im Match wieder einblenden
func begin_tips() -> void:
	if r.training:
		return
	index = 0
	finished = false
	praise = 0.0
	folded = 0.0
	active = int(r.profile.data.tips_left) > 0
	_open()

func lessons() -> Array:
	return LESSONS if r.training else LESSONS.filter(func(l): return TIPS.has(l.id))

func lesson() -> Dictionary:
	return lessons()[index] if active and not finished else {}

func _open() -> void:
	got = 0
	clock = 0.0
	idle = 0.0
	used = {}
	if not r.training or finished or r.fighters.size() < 2:
		return
	reset_places()
	r.player.flow = 15.0 if lesson().id == "charge" else 100.0
	r.player.od_ticks = 0.0
	r.player.od_charge = 100 if lesson().id == "overdrive" else 0
	swing_wait = 1.2

# Beide Figuren zurück in die Mitte
func reset_places() -> void:
	var foe: Dictionary = r.fighters[1]
	for f in r.fighters:
		r._reset_flight(f)
		r._start_move(f, "")
		f.hp = 1000.0
		f.stagger = 0.0
		f.freeze = 0.0
		f.guard_meter = 100.0
		f.buffer = ""
		f.blocking = false
	r.player.pos = Vector3(0, 0, 1.2)
	foe.pos = Vector3(0, 0, -5.6 if lesson().get("id", "") == "homing" else -0.3)
	r.player.facing = Vector3(0, 0, -1)
	foe.facing = Vector3(0, 0, 1)
	foe_hp = 1000.0
	combo_damage = 0

# ---------------------------------------------------------------- Freies Training

func toggle_free() -> void:
	if not r.training:
		return
	free = not free
	if free:
		praise = 0.0
		reset_places()
	elif finished:
		r.start_match()
	else:
		_open()

func next_dummy() -> void:
	if r.training and free:
		dummy_mode = (dummy_mode + 1) % DUMMIES.size()
		dummy_wait = 0.0
		r.fighters[1].blocking = false

func toggle_endless() -> void:
	if r.training and free:
		endless = not endless

func log_input(command: String) -> void:
	inputs.append([String(INPUT_NAMES.get(command, command)), r.sim_tick])
	if inputs.size() > 12:
		inputs.pop_front()

func _track_damage() -> void:
	var hp := float(r.fighters[1].hp)
	if r.player_combo <= 0:
		combo_damage = 0
	elif hp < foe_hp:
		combo_damage += int(foe_hp - hp)
		best_damage = maxi(best_damage, combo_damage)
	foe_hp = hp

func skip() -> void:
	if active and not finished and not free and praise <= 0.0:
		_next()

# Karte einklappen und im Profil merken, dass die Tipps gesehen sind
func fold() -> void:
	active = false
	folded = 4.0
	r.profile.data.tips_left = 0
	r.profile.save()

func toggle_tips() -> void:
	if r.training:
		return
	if active:
		fold()
	else:
		r.profile.data.tips_left = 1
		r.profile.save()
		begin_tips()

func _next() -> void:
	praise = 0.0
	index += 1
	if index >= lessons().size():
		finished = true
		clock = 0.0
		if r.training:
			free = true
			r._sfx("win")
	else:
		_open()

# ---------------------------------------------------------------- Übungspartner

# Im Trainer gibt es keinen Sturm, und niemand geht K.O.
func hold(_delta: float) -> void:
	_track_damage()
	for f in r.fighters:
		if float(f.hp) < 620.0 and (not free or r.player_combo <= 0 or float(f.hp) < 260.0):
			f.hp = 1000.0      # im freien Training erst nach der Kombo
			foe_hp = float(r.fighters[1].hp)
	if free:
		if endless:
			r.player.flow = 100.0
			r.player.od_charge = 100
			if r.player.char == "Ren" and float(r.player.od_ticks) > 0.0:
				r.player.parry_ready = true
		return
	var id := String(lesson().get("id", ""))
	if id != "charge":
		r.player.flow = 100.0
	if id == "overdrive" and float(r.player.od_ticks) > 0.0:
		r.fighters[1].kb = Vector3.ZERO      # bleibt trotz Druckwelle in Reichweite
	if r.player.char == "Ren" and float(r.player.od_ticks) > 0.0:
		r.player.parry_ready = true      # Rens Ultimate verlangt sonst erst einen Parry

func drive_dummy(f: Dictionary, delta: float) -> void:
	var gap: Vector3 = r.player.pos - f.pos
	gap.y = 0.0
	if String(f.move) == "" and gap.length() > 0.05 and not bool(f.flung) and not bool(f.blocked):
		f.facing = gap.normalized()
	if free:
		_drive_free(f, delta)
		return
	var id := String(lesson().get("id", ""))
	if praise > 0.0 or bool(f.blocked):
		return
	if id == "overdrive" and gap.length() > 1.5:      # die Druckwelle hat ihn weggeschoben
		f.wish = gap.normalized()
		return
	if id != "guard":
		return
	if gap.length() > 1.7:
		f.wish = gap.normalized() * 0.6
		return
	swing_wait -= delta
	if swing_wait <= 0.0 and String(f.move) == "":
		r._start_attack(f, "Heavy")
		swing_wait = 2.0

func _drive_free(f: Dictionary, delta: float) -> void:
	dummy_wait -= delta
	if dummy_mode < 3:
		dummy_now = dummy_mode
	elif dummy_wait <= 0.0:
		dummy_wait = r.rng.randf_range(1.2, 2.6)
		dummy_now = r.rng.randi() % 3
		f.blocking = false
	if bool(f.blocked) or bool(f.flung):
		return
	match dummy_now:
		1:
			f.blocking = String(f.move) == ""
		2:
			r._tick_bot(f, delta)

# ---------------------------------------------------------------- Fortschritt

func observe(delta: float) -> void:
	folded = maxf(0.0, folded - delta)
	if free or not active or (not r.training and r.elapsed < r.RoyaleHUD.coach_delay):
		return
	clock += delta
	if not r.training and not counted and r.elapsed > 20.0:
		counted = true
		r.profile.data.tips_left = maxi(0, int(r.profile.data.tips_left) - 1)
		r.profile.save()
	if praise > 0.0:
		praise -= delta
		if praise <= 0.0:
			if r.training:
				_next()
			else:      # eine geschafft: Karte weg, der Rest steht im Kombo-Trainer
				fold()
		return
	if finished:
		if not r.training or clock > 8.0:
			active = r.training
		return
	_watch(delta)
	if got >= lesson().keys.size():
		praise = PAUSE
		r._sfx("pickup")
	elif not r.training and clock > TIP_TIME:
		_next()

func _watch(delta: float) -> void:
	var p: Dictionary = r.player
	var move := String(p.move)
	var landed: bool = int(p.hits_done) > 0
	idle = idle + delta if move == "" else 0.0
	match String(lesson().id):
		"string":
			got = maxi(got, {"Jab": 1, "Cross": 2, "Roundhouse": 3, "Smash": 4}.get(move, 0) if landed else 0)
			if idle > 0.5:
				got = 0
		"air":
			var foe = r._fighter_by_id(int(r.player.chase_id)) if int(r.player.chase_id) >= 0 else r._nearest_enemy(p, 4.0)
			var high: bool = float(p.height) > 0.3 or (foe is Dictionary and float(foe.height) > 0.3)
			if move == "Launcher" and landed:
				got = maxi(got, 1)
			elif got >= 1 and landed and high:
				got = maxi(got, {"Cross": 2, "Roundhouse": 3, "Smash": 3}.get(move, 0))
			if idle > 0.9:
				got = 0
		"chase":
			if move == "Vanish Strike":
				got = 2
			elif float(p.chase_time) > 0.0:
				got = 1
			elif idle > 0.9:
				got = 0
		"homing":
			if move == "Homing":
				used.run = true
			elif used.has("run") and landed:
				got = 1
		"guard":
			if bool(p.blocking) and (float(p.guard_meter) < 99.0 or float(p.parry_cd) > 0.0):
				got = 1
		"special":
			for i in range(3):
				if move == String(Roster.CHARACTERS[p.char].specials[i].name):
					used[i] = true
			got = used.size()
		"charge":
			if bool(p.charging):
				if r.training:      # im Trainer fünfmal so schnell
					p.od_charge = mini(100, int(p.od_charge) + 1)
				got = 1 if (int(p.od_charge) >= 100 if r.training else float(p.flow) > 60.0) else 0
		"overdrive":
			if move == String(Roster.CHARACTERS[p.char].overdrive.finisher) and landed:
				got = 2
			elif float(p.od_ticks) > 0.0:
				got = maxi(got, 1)
			elif got == 1 and move == "":      # Overdrive ungenutzt abgelaufen
				got = 0
				p.od_charge = 100
