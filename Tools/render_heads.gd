extends SceneTree
# Nahporträts für HUD und Menü (Godot/art/portraits/*_head.png), durchsichtiger Grund.
# Aufruf (braucht ein Bild, nicht --headless):
#   godot --path Godot --script ../Tools/render_heads.gd -- <Zielordner>
func _initialize() -> void: call_deferred("run")
func run() -> void:
	var V = load("res://vroid_character.gd"); var Fx = load("res://fx.gd"); var P = load("res://profile.gd").new()
	var a := OS.get_cmdline_user_args()
	var vp := SubViewport.new(); vp.size = Vector2i(768, 768); vp.transparent_bg = true; vp.own_world_3d = true; vp.msaa_3d = Viewport.MSAA_4X; vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS; root.add_child(vp)
	var w := Node3D.new(); vp.add_child(w)
	var e = Fx.add_environment(w); e.environment.volumetric_fog_enabled = false; e.environment.fog_enabled = false; e.environment.glow_enabled = false
	e.environment.tonemap_exposure = 0.74; e.environment.background_mode = Environment.BG_CLEAR_COLOR
	var cam := Camera3D.new(); w.add_child(cam); cam.fov = 24; cam.make_current()
	for n in ["Kai","Mora","Yuna","Jinx","Ren"]:
		var c = V.build(n, P.palette_color(n, 0)); w.add_child(c); c.rotation.y = {"Ren": -0.12}.get(n, 0.30)
		for q in range(40): V.animate(c, "idle", 0.5+q*0.02, q, {})
		await process_frame
		var sk: Skeleton3D = c.find_child("Skeleton3D", true, false)
		var h := sk.global_transform * sk.get_bone_global_pose(sk.find_bone("J_Bip_C_Head")).origin
		cam.position = h + Vector3(0, 0.07, 0.86); cam.look_at(h + Vector3(0, 0.055, 0))
		for k in range(4): await process_frame
		await RenderingServer.frame_post_draw
		vp.get_texture().get_image().save_png("%s/%s_head.png" % [a[0], n.to_lower()])
		c.queue_free(); await process_frame
	quit()
