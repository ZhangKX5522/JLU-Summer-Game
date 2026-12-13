extends Node3D
func _ready():
	var town=preload("res://world/district.gd").new()
	add_child(town)
	var trees=preload("res://nature/groves.gd").new()
	add_child(trees)
	var cam=Camera3D.new()
	add_child(cam)
	cam.fov=53
	cam.near=.08
	cam.far=1550
	cam.current=true
	var shots=[
	[Vector3(49,2.4,-791), Vector3(102,1,-740)],
	[Vector3(16,2.35,-88), Vector3(-2,7,-210)],
	[Vector3(-8,2.8,-732), Vector3(70,4,-715)],
	[Vector3(-1060,2.4,-1050), Vector3(-1090,7,-989)],
	[Vector3(86,2.4,-788), Vector3(120,5,-832)],
	[Vector3(59,2.2,-792),Vector3(62,1,-762)],
	[Vector3(100,2,-766),Vector3(43,3,-729)]]
	for i in shots.size():
		cam.position=shots[i][0]
		trees.update_view(cam.position)
		cam.look_at(shots[i][1])
		for j in 8:await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../qa/raw%d.png"%i))
	get_tree().quit()
