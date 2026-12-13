extends SceneTree
## Exercise seat selection, approach, sit, stand and release from all sides.
func _initialize():run.call_deferred()
func run():
	var g=load("res://campus.tscn").instantiate()
	root.add_child(g)
	for i in 10:await physics_frame
	g.set_physics_process(false)
	# Simulated steps run much faster than a real audio device.
	if g.audio:
		g.audio.queue_free()
		g.audio=null
	var tested=0
	var errors=0
	for s in g.street.all:
		if not s.is_ring:continue
		var center=s.body.position
		for k in 12:
			var outward=Vector3.FORWARD.rotated(Vector3.UP,k*TAU/12.)
			var pos=center+outward*3.1
			pos.y=g.town.level(pos)
			g.settle=0.
			g.avatar.position=pos
			g.focus=pos
			g.yaw=k*TAU/12.+PI
			g.heading=g.yaw
			g.pitch=-.13
			g.follow(1.)
			g.update_near()
			if not g.clear_segment(pos,pos) or g.near!=s or g.plan_path(s).is_empty():
				print("Unreachable ",pos)
				errors+=1
				continue
			g.interact()
			for i in 360:
				g._physics_process(1./60.)
				if g.mode=="sit" and g.phase>=1.:break
			if g.mode!="sit" or g.phase<1. or not g.hero.transform.is_finite() or (-g.hero.basis.z).dot(outward)<.998 or absf(g.hero.position.distance_to(center)-1.725)>.01:
				print("Bad pose ",center," ",k," ",g.mode)
				errors+=1
				g.resume_walk()
				continue
			if k in [2,7,10] and "--snapshot" in OS.get_cmdline_user_args() and DisplayServer.get_name()!="headless":
				g.pitch=-.16
				g.yaw=g.heading+1.24
				g.look_delay=2.
				g.follow(1.)
				g.trees.update_view(g.cam.position)
				g.town.meadow.follow(g.cam.position)
				for i in 22:await process_frame
				await RenderingServer.frame_post_draw
				var out=ProjectSettings.globalize_path("res://../qa/atlas")
				DirAccess.make_dir_recursive_absolute(out)
				root.get_texture().get_image().save_png(out+"/seat"+("w" if center.x>0 else "e")+str(k)+".png")
			g.interact()
			for i in 90:
				g._physics_process(1./60.)
				if g.mode=="walk":break
			if g.mode!="walk" or g.selected or not g.clear_segment(g.avatar.position,g.avatar.position) or s.body.position!=center:
				print("Could not stand ",k," ",g.mode)
				errors+=1
			tested+=1
			await physics_frame
	print("Tree seats tested ",tested,", errors ",errors)
	g.queue_free()
	await create_timer(.2).timeout
	quit(1 if errors or tested!=24 else 0)
