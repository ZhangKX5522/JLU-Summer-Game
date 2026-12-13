extends SceneTree
func _initialize():
	var f=FileAccess.open("res://../LICENSES/Godot.txt",FileAccess.WRITE)
	f.store_string(Engine.get_license_text()+"\n\n")
	for item in Engine.get_copyright_info():
		f.store_string("\n"+item["name"]+"\n")
		for part in item["parts"]:
			for line in part["copyright"]:f.store_string(line+"\n")
			f.store_string(part["license"]+"\n")
	for licence in Engine.get_license_info():
		f.store_string("\n"+licence+"\n"+Engine.get_license_info()[licence]+"\n")
	f.close()
	quit()
