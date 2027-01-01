extends RefCounted

# NEON BREAKERS – prozedurale Anime-Kämpfer-Rigs (Version 2 mit Gelenk-Pivots).
# Jeder Charakter besitzt eigene Silhouette (Haare, Jacke, Accessoires) aus
# Primitiven mit Toon-Material + Anime-Outline.
# Animierbare Knoten: LeftLeg, RightLeg, LeftArm, RightArm, LeftGlove,
# RightGlove, Head, FootRing.

const Fx = preload("res://fx.gd")

const HAIR := {
	"Kai": Color("#2bd9e8"),
	"Mora": Color("#ff4f7e"),
	"Yuna": Color("#b57bff"),
	"Jinx": Color("#ffb84d"),
	"Ren": Color("#f1f5ff")
}

static func _mesh(parent: Node3D, mesh: Mesh, at: Vector3, color: Color, emission := 0.0, outline := true, accent := "") -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.material_override = Fx.toon_material(color, emission, 0.45, color.lightened(0.3), outline)
	if accent != "":
		part.set_meta(accent, true)
	parent.add_child(part)
	part.position = at
	return part

static func box(parent: Node3D, at: Vector3, size: Vector3, color: Color, emission := 0.0, outline := true, accent := "") -> MeshInstance3D:
	var shape := BoxMesh.new()
	shape.size = size
	return _mesh(parent, shape, at, color, emission, outline, accent)

static func capsule(parent: Node3D, at: Vector3, radius: float, height: float, color: Color, emission := 0.0, outline := true, accent := "") -> MeshInstance3D:
	var shape := CapsuleMesh.new()
	shape.radius = radius
	shape.height = height
	shape.radial_segments = 8
	shape.rings = 4
	return _mesh(parent, shape, at, color, emission, outline, accent)

static func sphere(parent: Node3D, at: Vector3, radius: float, color: Color, emission := 0.0, outline := true, accent := "") -> MeshInstance3D:
	var shape := SphereMesh.new()
	shape.radius = radius
	shape.height = radius * 2.0
	shape.radial_segments = 12
	shape.rings = 6
	return _mesh(parent, shape, at, color, emission, outline, accent)

static func cone(parent: Node3D, at: Vector3, radius: float, height: float, color: Color, rot := Vector3.ZERO, emission := 0.0) -> MeshInstance3D:
	var shape := CylinderMesh.new()
	shape.top_radius = 0.0
	shape.bottom_radius = radius
	shape.height = height
	shape.radial_segments = 6
	shape.rings = 1
	var part := _mesh(parent, shape, at, color, emission, true)
	part.rotation = rot
	return part

static func _pivot(parent: Node3D, name: String, at: Vector3) -> Node3D:
	var node := Node3D.new()
	node.name = name
	parent.add_child(node)
	node.position = at
	return node

static func build(char_key: String, color: Color, armored := false) -> Node3D:
	var model := Node3D.new()
	var key: String = char_key if HAIR.has(char_key) else "Kai"
	var hair: Color = HAIR[key]
	var skin := Color("#f2c9a4") if not armored else Color("#b79aa8")
	var cloth := color.darkened(0.12) if not armored else color.darkened(0.3)
	var cloth_dark := color.darkened(0.48)
	var trim := color.lightened(0.35)
	var pants := Color("#1d253c") if not armored else Color("#2c1f33")
	var glows := trim

	# --- Beine (Pivot an der Hüfte für Lauf-Animation)
	for side in [-1, 1]:
		var leg := _pivot(model, "LeftLeg" if side < 0 else "RightLeg", Vector3(side * 0.17, 0.86, 0.0))
		capsule(leg, Vector3(0, -0.40, 0), 0.12, 0.78, pants, 0.0, true, "accent_dark")
		box(leg, Vector3(side * 0.01, -0.75, 0.06), Vector3(0.25, 0.22, 0.42), color.darkened(0.38), 0.0, true, "accent_dark")
		box(leg, Vector3(side * 0.01, -0.835, 0.06), Vector3(0.27, 0.05, 0.44), glows, 0.35, false, "accent")
		box(leg, Vector3(0, -0.30, 0.115), Vector3(0.15, 0.11, 0.05), glows, 0.3, false, "accent")
	# --- Hüfte, Torso, Gürtel
	box(model, Vector3(0, 0.87, 0), Vector3(0.38, 0.2, 0.26), pants, 0.0, true, "accent_dark")
	box(model, Vector3(0, 1.16, 0), Vector3(0.46, 0.42, 0.28), cloth, 0.0, true, "accent")
	box(model, Vector3(0, 1.21, 0.148), Vector3(0.32, 0.11, 0.035), trim, 0.3, false, "accent")
	box(model, Vector3(0, 0.95, 0), Vector3(0.42, 0.075, 0.29), Color("#11172a"), 0.0, true)
	box(model, Vector3(0, 0.95, 0.152), Vector3(0.11, 0.08, 0.035), glows, 0.85, false)
	if armored:
		box(model, Vector3(0, 1.31, 0.0), Vector3(0.52, 0.16, 0.32), color.darkened(0.42), 0.0, true, "accent_dark")
		box(model, Vector3(-0.29, 1.36, 0.0), Vector3(0.18, 0.14, 0.3), color.darkened(0.2), 0.0, true, "accent")
		box(model, Vector3(0.29, 1.36, 0.0), Vector3(0.18, 0.14, 0.3), color.darkened(0.2), 0.0, true, "accent")
	# --- Arme (Pivot an der Schulter)
	for side in [-1, 1]:
		var arm := _pivot(model, "LeftArm" if side < 0 else "RightArm", Vector3(side * 0.33, 1.34, 0.02))
		capsule(arm, Vector3.ZERO, 0.13, 0.3, cloth, 0.0, true, "accent")
		var arm_mesh := capsule(arm, Vector3(side * 0.03, -0.17, 0.08), 0.11, 0.48, cloth.darkened(0.18), 0.0, true, "accent")
		arm_mesh.rotation.x = -0.35
		box(arm, Vector3(side * 0.03, -0.14, 0.21), Vector3(0.25, 0.09, 0.08), trim, 0.25, false, "accent")
		var fist := capsule(arm, Vector3(side * 0.03, -0.2, 0.3), 0.15, 0.34, color.lightened(0.05), 0.0, true, "accent")
		fist.name = "LeftGlove" if side < 0 else "RightGlove"
	# --- Hals & Kragen
	capsule(model, Vector3(0, 1.49, 0.0), 0.085, 0.18, skin, 0.0, false)
	box(model, Vector3(0, 1.44, 0.0), Vector3(0.3, 0.08, 0.24), cloth_dark, 0.0, true, "accent_dark")
	# --- Kopf (Pivot am Hals für Nicken/Bob)
	var head := _pivot(model, "Head", Vector3(0, 1.72, 0.0))
	sphere(head, Vector3.ZERO, 0.235, skin, 0.0, true)
	box(head, Vector3(-0.225, -0.02, 0.01), Vector3(0.05, 0.1, 0.08), skin, 0.0, false)
	box(head, Vector3(0.225, -0.02, 0.01), Vector3(0.05, 0.1, 0.08), skin, 0.0, false)
	# --- Anime-Gesicht
	for side in [-1, 1]:
		box(head, Vector3(side * 0.088, -0.005, 0.228), Vector3(0.088, 0.105, 0.03), Color("#ffffff"), 0.2, false)
		box(head, Vector3(side * 0.088, -0.012, 0.247), Vector3(0.052, 0.07, 0.02), glows, 0.9, false)
		box(head, Vector3(side * 0.088, -0.015, 0.257), Vector3(0.022, 0.038, 0.014), Color("#0d1222"), 0.0, false)
		box(head, Vector3(side * 0.102, 0.008, 0.263), Vector3(0.018, 0.022, 0.01), Color("#ffffff"), 1.0, false)
		box(head, Vector3(side * 0.088, 0.065, 0.242), Vector3(0.1, 0.024, 0.02), hair.darkened(0.45), 0.0, false)
	box(head, Vector3(0, -0.105, 0.232), Vector3(0.06, 0.017, 0.02), Color("#8c4a50"), 0.0, false)
	box(head, Vector3(0, -0.08, 0.236), Vector3(0.035, 0.014, 0.01), Color("#c98b7f"), 0.0, false)
	# --- Haare (Basis)
	sphere(head, Vector3(0, 0.14, -0.04), 0.252, hair, 0.12, true)
	box(head, Vector3(0, 0.02, -0.14), Vector3(0.46, 0.36, 0.2), hair, 0.05, true)
	box(head, Vector3(-0.15, 0.12, 0.195), Vector3(0.13, 0.18, 0.07), hair.lightened(0.08), 0.05, true).rotation.z = 0.24
	box(head, Vector3(0.15, 0.12, 0.195), Vector3(0.13, 0.18, 0.07), hair.lightened(0.08), 0.05, true).rotation.z = -0.24
	box(head, Vector3(0.02, 0.15, 0.21), Vector3(0.17, 0.15, 0.07), hair.lightened(0.12), 0.05, true).rotation.z = -0.12
	# --- Charakterspezifische Silhouette
	match key:
		"Kai":
			box(head, Vector3(0, 0.10, 0.235), Vector3(0.49, 0.075, 0.06), trim, 0.4, true, "accent")
			box(head, Vector3(-0.24, 0.04, -0.2), Vector3(0.08, 0.32, 0.035), trim, 0.35, true, "accent").rotation.z = -0.45
			box(head, Vector3(-0.31, -0.1, -0.22), Vector3(0.07, 0.26, 0.03), trim, 0.3, true, "accent").rotation.z = -0.6
			cone(head, Vector3(0, 0.38, -0.02), 0.15, 0.4, hair, Vector3(0.1, 0, 0.05), 0.12)
			cone(head, Vector3(0.15, 0.34, -0.04), 0.13, 0.36, hair, Vector3(0, 0, -0.52), 0.12)
			cone(head, Vector3(-0.15, 0.34, -0.04), 0.13, 0.36, hair, Vector3(0, 0, 0.52), 0.12)
			cone(head, Vector3(0.07, 0.30, -0.17), 0.12, 0.32, hair, Vector3(-0.55, 0, -0.1), 0.1)
			cone(head, Vector3(-0.08, 0.30, -0.15), 0.11, 0.3, hair, Vector3(-0.45, 0, 0.2), 0.1)
		"Mora":
			box(head, Vector3(0, 0.13, -0.2), Vector3(0.16, 0.1, 0.16), trim, 0.5, true, "accent")
			box(head, Vector3(0, -0.04, -0.26), Vector3(0.17, 0.32, 0.14), hair, 0.08, true)
			box(head, Vector3(0.03, -0.29, -0.3), Vector3(0.15, 0.32, 0.12), hair, 0.06, true).rotation.x = -0.12
			box(head, Vector3(0.08, -0.53, -0.27), Vector3(0.13, 0.28, 0.1), hair.lightened(0.08), 0.04, true).rotation.x = -0.2
			box(head, Vector3(0.02, -0.73, -0.22), Vector3(0.1, 0.24, 0.08), hair.lightened(0.12), 0.0, true)
			box(head, Vector3(-0.18, 0.05, 0.2), Vector3(0.09, 0.24, 0.06), hair.lightened(0.05), 0.05, true).rotation.z = 0.18
			box(head, Vector3(0.18, 0.05, 0.2), Vector3(0.09, 0.24, 0.06), hair.lightened(0.05), 0.05, true).rotation.z = -0.18
			box(model, Vector3(0, 1.44, 0.02), Vector3(0.36, 0.1, 0.3), trim.darkened(0.25), 0.0, true, "accent_dark")
		"Yuna":
			box(head, Vector3(-0.29, 0.11, 0.0), Vector3(0.13, 0.09, 0.14), trim, 0.55, true, "accent")
			box(head, Vector3(0.29, 0.11, 0.0), Vector3(0.13, 0.09, 0.14), trim, 0.55, true, "accent")
			box(head, Vector3(-0.34, -0.15, -0.04), Vector3(0.14, 0.56, 0.14), hair, 0.1, true).rotation.z = 0.16
			box(head, Vector3(0.34, -0.15, -0.04), Vector3(0.14, 0.56, 0.14), hair, 0.1, true).rotation.z = -0.16
			box(head, Vector3(-0.39, -0.5, 0.0), Vector3(0.12, 0.3, 0.12), hair.lightened(0.1), 0.08, true).rotation.z = 0.22
			box(head, Vector3(0.39, -0.5, 0.0), Vector3(0.12, 0.3, 0.12), hair.lightened(0.1), 0.08, true).rotation.z = -0.22
			box(model, Vector3(0, 0.82, 0), Vector3(0.48, 0.2, 0.34), cloth, 0.0, true, "accent")
			box(model, Vector3(0, 0.74, 0), Vector3(0.5, 0.06, 0.36), trim, 0.35, false, "accent")
		"Jinx":
			box(head, Vector3(0, 0.27, 0.0), Vector3(0.52, 0.17, 0.48), color.darkened(0.32), 0.0, true, "accent_dark")
			box(head, Vector3(0, 0.22, 0.28), Vector3(0.46, 0.055, 0.26), color.darkened(0.25), 0.0, true, "accent_dark")
			box(head, Vector3(0, 0.365, 0.0), Vector3(0.1, 0.04, 0.1), trim, 0.8, false, "accent")
			box(head, Vector3(-0.25, 0.01, 0.0), Vector3(0.1, 0.26, 0.14), hair, 0.05, true)
			box(head, Vector3(0.25, 0.01, 0.0), Vector3(0.1, 0.26, 0.14), hair, 0.05, true)
			box(head, Vector3(0.0, 0.08, 0.245), Vector3(0.44, 0.055, 0.03), trim, 0.5, false, "accent")
			box(head, Vector3(-0.265, 0.2, 0.0), Vector3(0.07, 0.16, 0.16), trim, 0.45, true, "accent")
			box(head, Vector3(0.265, 0.2, 0.0), Vector3(0.07, 0.16, 0.16), trim, 0.45, true, "accent")
		"Ren":
			box(model, Vector3(0, 1.46, 0.0), Vector3(0.38, 0.11, 0.32), trim, 0.45, true, "accent")
			box(model, Vector3(-0.25, 1.32, -0.18), Vector3(0.13, 0.42, 0.06), trim, 0.35, true, "accent").rotation.z = 0.2
			box(model, Vector3(-0.15, 0.68, -0.18), Vector3(0.24, 0.82, 0.08), color.lightened(0.08), 0.0, true, "accent").rotation.x = 0.12
			box(model, Vector3(0.15, 0.68, -0.18), Vector3(0.24, 0.82, 0.08), color.lightened(0.08), 0.0, true, "accent").rotation.x = 0.12
			box(model, Vector3(-0.15, 0.28, -0.23), Vector3(0.25, 0.06, 0.1), glows, 0.5, true, "accent")
			box(model, Vector3(0.15, 0.28, -0.23), Vector3(0.25, 0.06, 0.1), glows, 0.5, true, "accent")
			box(head, Vector3(-0.1, 0.05, 0.238), Vector3(0.14, 0.29, 0.055), hair.lightened(0.05), 0.05, true).rotation.z = -0.16
			box(head, Vector3(0.2, 0.08, 0.205), Vector3(0.1, 0.22, 0.06), hair, 0.05, true).rotation.z = -0.2
	# --- Leuchtender Fußring
	var foot := TorusMesh.new()
	foot.inner_radius = 0.5
	foot.outer_radius = 0.6
	foot.rings = 20
	foot.ring_segments = 6
	var foot_ring := _mesh(model, foot, Vector3(0, 0.045, 0), color, 0.85, false, "accent_dark")
	foot_ring.name = "FootRing"
	foot_ring.material_override.set_shader_parameter("rim_strength", 0.15)
	return model
