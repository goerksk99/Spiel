extends RefCounted

# NEON BREAKERS – kleiner AnimationTree-Helfer für Charakter-Animationen.
# Baut aus einem AnimationPlayer eine StateMachine mit Blend-Übergängen
# (xfade 0.09–0.12 s) und stellt travel()/start() bereit.
# Figuren mit gleichem Modell teilen sich eine StateMachine (über tausend Übergänge).

static var _machines: Dictionary = {}

static func attach(wrapper: Node3D, owner_model: Node3D, player: AnimationPlayer, clip_map: Dictionary) -> AnimationTree:
	var states: Array = clip_map.keys()
	var machine_key := str(clip_map.hash())
	if not _machines.has(machine_key):
		_machines[machine_key] = _machine(clip_map, states)
	var tree := AnimationTree.new()
	tree.name = "AnimTree"
	owner_model.add_child(tree)
	tree.tree_root = _machines[machine_key]
	tree.anim_player = tree.get_path_to(player)
	tree.active = true
	wrapper.set_meta("anim_tree", tree)
	wrapper.set_meta("anim_states", states)
	wrapper.set_meta("anim_state", "")
	wrapper.set_meta("anim_started", false)
	return tree

static func _machine(clip_map: Dictionary, states: Array) -> AnimationNodeStateMachine:
	var sm := AnimationNodeStateMachine.new()
	var i := 0
	for state in states:
		var node := AnimationNodeAnimation.new()
		node.animation = String(clip_map[state])
		sm.add_node(String(state), node, Vector2(40 + (i % 4) * 170, 30 + (i / 4) * 120))
		i += 1
	for from in states:
		for to in states:
			if from == to:
				continue
			var tr := AnimationNodeStateMachineTransition.new()
			tr.xfade_time = 0.12 if (to == "idle" or to == "walk") else 0.09
			tr.switch_mode = AnimationNodeStateMachineTransition.SWITCH_MODE_IMMEDIATE
			sm.add_transition(String(from), String(to), tr)
	return sm

static func _fsm_state(state: String, known: Array = []) -> String:
	match state:
		"run":
			return "walk"
		"down":
			return "downed"
		"stance", "charge", "launched":
			if not known.is_empty() and not known.has(state):
				return {"stance": "idle", "charge": "block", "launched": "hit"}[state]
	if state.begins_with("move:"):
		var mv := state.substr(5)
		if mv in ["Cross", "Slipstream", "Relay Strike", "False Start"]:
			return "cross"
		if mv in ["Comet Step", "Rising Heel", "Wrong Way", "Fault Line", "Weapon Light", "Roundhouse", "Vanish Strike"]:
			return "kick"
		if mv in ["Sign Throw", "Chain Snare", "Concrete Embrace"]:
			return "throw"
		if mv in ["Heavy", "Smash", "Weapon Heavy", "Weapon Break", "Redline Finish", "Iron Cathedral", "Falling Constellation", "Anchor Drop", "Corner Rush", "Orbit Break"]:
			return "heavy"
		return "jab"
	return state

static func play(wrapper: Node3D, raw_state: String, restart := false) -> void:
	var tree: AnimationTree = wrapper.get_meta("anim_tree", null) if wrapper.has_meta("anim_tree") else null
	if tree == null:
		return
	var state := _fsm_state(raw_state, wrapper.get_meta("anim_states", []))
	var prev := String(wrapper.get_meta("anim_state", ""))
	var playback: AnimationNodeStateMachinePlayback = tree.get("parameters/playback")
	if not bool(wrapper.get_meta("anim_started", false)):
		wrapper.set_meta("anim_started", true)
		playback.start(state)
		wrapper.set_meta("anim_state", state)
	elif prev != state:
		playback.travel(state)
		wrapper.set_meta("anim_state", state)
	elif restart:
		playback.start(state)
