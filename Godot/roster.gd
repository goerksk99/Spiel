extends RefCounted

# Datenbasis laut GDD „NEON BREAKERS“ (Docs/GDD.md).
# Kämpfer, Waffen, Buffs und Spawnpunkte für das Godot-Combat-Labor.

const CHARS := ["Kai", "Mora", "Yuna", "Jinx", "Ren"]

const CHARACTERS := {
	"Kai": {
		"name": "Kai", "title": "SHORT CIRCUIT", "role": "Straßenboxer", "color": "#49f0e2",
		"passive": "Rhythmus", "passive_desc": "Drei unterschiedliche bestätigte Angriffe in 4 s geben 10 Flow (6 s interner Cooldown).",
		"specials": [
			{"name": "Slipstream", "kind": "slip_strike", "cost": 20, "cooldown": 6.0, "lunge": 1.5, "invuln": 6, "desc": "Seitlicher Slip mit Körperhaken (85 Schaden)."},
			{"name": "Volt Upper", "kind": "strike", "cost": 25, "cooldown": 8.0, "launcher": true, "desc": "Explosiver Uppercut-Launcher (105 Schaden)."},
			{"name": "Corner Rush", "kind": "rush", "cost": 30, "cooldown": 10.0, "hits": 3, "interval": 6, "desc": "Drei Vorwärtsschläge (150 Gesamtschaden), schwach gegen seitliches Ausweichen."}
		],
		"overdrive": {"name": "Redline District", "ticks": 480, "finisher": "Redline Finish", "desc": "8 s: saubere Treffer geben +3 Flow; P erneut setzt den Redline-Finisher (180 Schaden)."}
	},
	"Mora": {
		"name": "Mora", "title": "CHAINSAINT", "role": "Ketten-Grappler", "color": "#ff547e",
		"passive": "Gegengewicht", "passive_desc": "Nach einem geblockten Heavy erhält der nächste Wurf innerhalb von 3 s +0,5 m Reichweite.",
		"specials": [
			{"name": "Chain Snare", "kind": "chain_pull", "cost": 25, "cooldown": 9.0, "reach": 6.0, "desc": "Kettenfaust über 6 m, zieht Treffer heran (65 Schaden), blockbar."},
			{"name": "Concrete Embrace", "kind": "grab", "cost": 30, "cooldown": 11.0, "reach": 1.9, "desc": "Naher Command-Grab (145 Schaden), 22 Frames Startup, nicht blockbar."},
			{"name": "Anchor Drop", "kind": "aoe", "cost": 25, "cooldown": 8.0, "reach": 2.6, "desc": "Sprung mit Bodenschlag (110 Schaden) im Umkreis."}
		],
		"overdrive": {"name": "Iron Cathedral", "ticks": 360, "finisher": "Iron Cathedral", "kind": "grab", "reach": 2.4, "enhance_grab": true, "desc": "6 s Kettenring (7 m); Würfe werden verstärkt (220 Schaden)."}
	},
	"Yuna": {
		"name": "Yuna", "title": "SKY RIOT", "role": "Akrobatische Kick-Kämpferin", "color": "#c78bff",
		"passive": "Höhenrausch", "passive_desc": "Ein bestätigter Lufttreffer erneuert einmal pro Sprung einen verkürzten Luft-Dash.",
		"specials": [
			{"name": "Rising Heel", "kind": "strike", "cost": 25, "cooldown": 8.0, "launcher": true, "desc": "Zweistufiger Launcher (80 Schaden)."},
			{"name": "Comet Step", "kind": "slip_strike", "cost": 20, "cooldown": 7.0, "lunge": 2.5, "desc": "Gerichteter Divekick (100 Schaden), nah auf Block stark bestrafbar."},
			{"name": "Orbit Break", "kind": "aoe", "cost": 30, "cooldown": 10.0, "reach": 2.6, "desc": "Kreisender Kick gegen umliegende Gegner (90 Schaden)."}
		],
		"overdrive": {"name": "Falling Constellation", "ticks": 480, "finisher": "Falling Constellation", "kind": "multi", "hits": 3, "interval": 6, "hit_damages": [87, 87, 86], "desc": "Steuerbare Luftsequenz, maximal drei Treffer mit 260 Gesamtschaden."}
	},
	"Jinx": {
		"name": "Jinx", "title": "OFFBEAT", "role": "Trick-Brawler", "color": "#ffbc53",
		"passive": "Taktbruch", "passive_desc": "Wechsel zwischen zwei Haltungen verändert die Reichweite des nächsten Finishers.",
		"specials": [
			{"name": "False Start", "kind": "feint", "cost": 15, "cooldown": 6.0, "hits": 0, "desc": "Angriffsfinte mit seitlichem Schritt, kein Schaden."},
			{"name": "Rubberneck", "kind": "high_evade", "cost": 25, "cooldown": 8.0, "invuln": 8, "desc": "Ausweichende Bewegung mit Rückhand (95 Schaden)."},
			{"name": "Wrong Way", "kind": "roll_kick", "cost": 30, "cooldown": 10.0, "lunge": 2.0, "desc": "Vorwärtsrolle mit verzögertem Fersenschlag (120 Schaden)."}
		],
		"overdrive": {"name": "Broken Panel", "ticks": 480, "finisher": "Broken Panel", "kind": "crossup", "reach": 2.8, "desc": "8 s Nachbilder; ein realer Cross-up (200 Schaden) mit hörbarem Start-Cue."}
	},
	"Ren": {
		"name": "Ren", "title": "AFTERIMAGE", "role": "Defensiver Konter-Spezialist", "color": "#e8eef7",
		"passive": "Klarer Blick", "passive_desc": "Perfect Defense gewährt 6 zusätzliche Guard-Punkte und markiert den Angreifer 2 s.",
		"specials": [
			{"name": "Palm Reversal", "kind": "stance", "cost": 25, "cooldown": 9.0, "stance": 20, "hits": 0, "desc": "Kurze Konterhaltung gegen frontale Nahkampftreffer (110 Schaden bei Erfolg)."},
			{"name": "Fault Line", "kind": "strike", "cost": 20, "cooldown": 7.0, "desc": "Tiefer Vorwärtstritt (85 Schaden), unterbricht hohe Anläufe."},
			{"name": "Bodyguard", "kind": "guard_step", "cost": 30, "cooldown": 12.0, "hits": 0, "guard": 24, "desc": "Schritt zum Verbündeten mit anschließendem normalen Block (30 Flow)."}
		],
		"overdrive": {"name": "Silent Frame", "ticks": 360, "finisher": "Silent Frame", "kind": "finisher", "reach": 2.6, "requires_parry": true, "desc": "6 s erweiterte Konter; erst ein erfolgreicher Parry erlaubt den 240-Schaden-Finisher."}
	}
}

const WEAPON_ORDER := ["bat", "knuckles", "pipe", "sign", "lamp"]

const WEAPONS := {
	"bat": {
		"name": "Elektro-Baseballschläger", "short": "E-Schläger", "durability": 10,
		"light": [10, 4, 17, 60, 2], "heavy": [24, 4, 29, 130, 4], "finisher": [38, 4, 39, 220, 6],
		"knockback": 5.0, "guard_mult": 1.0, "reach": 2.45, "block_cone": 0.34, "speed": 1.0,
		"color": "#e8cb68", "desc": "Heavy: bis 5 m Knockback (Home-Run)."
	},
	"knuckles": {
		"name": "Titan-Schlagringe", "short": "Titan-Ringe", "durability": 14,
		"light": [8, 3, 15, 50, 2], "heavy": [20, 4, 26, 100, 4], "finisher": [36, 4, 39, 185, 6],
		"knockback": 0.0, "guard_mult": 1.4, "reach": 1.9, "block_cone": 0.34, "speed": 1.0,
		"color": "#9fd4e8", "desc": "+40 % Guard-Schaden, kurze Reichweite."
	},
	"pipe": {
		"name": "Hydraulik-Rohr", "short": "Hydraulik-Rohr", "durability": 8,
		"light": [11, 4, 18, 70, 2], "heavy": [26, 4, 30, 145, 4], "finisher": [40, 4, 39, 205, 6],
		"knockback": 0.0, "guard_mult": 1.0, "reach": 2.35, "block_cone": 0.34, "speed": 1.0,
		"color": "#8b9bb4", "desc": "Wuchtiger Heavy mit deutlichem Druckgeräusch."
	},
	"sign": {
		"name": "Brennendes Verkehrsschild", "short": "Verkehrsschild", "durability": 10,
		"light": [10, 4, 17, 55, 2], "heavy": [23, 4, 29, 115, 4], "finisher": [42, 4, 39, 195, 6],
		"knockback": 0.0, "guard_mult": 1.0, "reach": 2.4, "block_cone": 0.0, "speed": 1.0,
		"color": "#ff8a3c", "desc": "Größerer Blockwinkel; Wurf verbraucht die Waffe."
	},
	"lamp": {
		"name": "Straßenlaternen-Pfahl", "short": "Laternen-Pfahl", "durability": 6,
		"light": [14, 4, 22, 85, 2], "heavy": [28, 4, 32, 165, 4], "finisher": [48, 4, 39, 240, 6],
		"knockback": 0.0, "guard_mult": 1.0, "reach": 3.1, "block_cone": 0.34, "speed": 0.88,
		"color": "#ffe27a", "desc": "Große Reichweite, langsamer Startup, −12 % Lauftempo."
	}
}

# [Typ, x, y, z] – bat bleibt an BAT_SPAWN für die bisherigen Tests.
const WEAPON_SPOTS := [
	["bat", -2.2, 0.1, -2.0],
	["knuckles", 5.5, 0.1, 2.5],
	["pipe", -5.5, 0.1, 3.0],
	["sign", 7.0, 0.1, -1.0],
	["lamp", -6.8, 0.1, -3.2]
]

const BUFFS := {
	"adrenalin": {"name": "Adrenalin-Drink", "duration": 20.0, "desc": "+25 % Flow-Gewinn aus Treffern."},
	"ghost": {"name": "Ghost Steps", "duration": 20.0, "desc": "Erster Dash alle 5 s kostet 10 weniger Flow."},
	"iron": {"name": "Iron Skin", "duration": 15.0, "desc": "−15 % HP-Schaden, keine Wirkung auf Guard-Schaden."},
	"magnet": {"name": "Magnet-Aura", "duration": 30.0, "desc": "Zieht freie Items im Radius von 6 m an."}
}

# Drop-Pods für die drei nicht-adrenergen Map-Buffs: [Buff, x, y, z]
const POD_SPOTS := [
	["ghost", 2.5, 0.1, 4.5],
	["iron", -3.5, 0.1, 4.8],
	["magnet", 0.0, 0.1, -5.2]
]
