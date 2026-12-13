extends SceneTree
func _initialize():
	var base=OS.get_environment("C")
	if base.is_empty():base=ProjectSettings.globalize_path("res://../../JLU-Campus-Blender")
	var assets=base.path_join("assets/")
	for k in [["aerial_asphalt_01","road",2.3],["brick_wall_001","masonry",3.8],["concrete_pavement_02","paving",1.8],["leafy_grass","lawn",1.1]]:
		var im=Image.load_from_file(assets+k[0]+"_Displacement.jpg")
		print(k[0],im.get_size())
		im.convert(Image.FORMAT_L8)
		im.resize(1536,1536,Image.INTERPOLATE_LANCZOS)
		im.bump_map_to_normal_map(k[2])
		im.convert(Image.FORMAT_RGB8)
		im.save_png(ProjectSettings.globalize_path("res://world/"+k[1]+"_normal.png"))
	quit()
