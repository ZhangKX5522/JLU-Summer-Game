extends "res://../tools/community35.gd"
## Graphics-only extension of the contact fixtures. Use a physical camera
## exposure and the journal's depth pass for every newspaper assignment.
## Godot --path game --resolution 960x540 -s ../tools/shutter35.gd -- --check
const PROOF="res://../qa/v35/shutter/"
# Subject -> camera height over the local ground, aim point, vertical FOV.
const SHOTS={
	3:[2.1,Vector3(0,25,-187),46.],
	13:[2.1,Vector3(178,16.28,-483),47.],
	10:[2.1,Vector3(95,3.7,-649),44.],
	18:[2.1,Vector3(-464.9,4.45,-688.94),54.],
	11:[2.1,Vector3(-821.3,4.7,-593.4),44.],
	15:[2.1,Vector3(-888.81,6.4,-799.21),39.],
	1:[2.1,Vector3(-1162,21,-875),43.],
	8:[2.1,Vector3(-1365,4,-1071),36.]}

var tested_labels:=0
var restored_labels:=0

func check_labels(tag:String):
	for stall in c.stalls.values():
		check(not stall.label.is_visible_in_tree(),"hidden name "+tag+" "+str(stall.id))
		tested_labels+=1

func expose(id:int):
	visit(id)
	act("life_start")
	check(d.step=="shoot" and d.job==id,"start commission "+str(id))
	var subject:int=People[id].to
	var aim:Vector3=SHOTS[subject][1]
	var pos:Vector2=s.d.target
	check(pos==Book.VIEWS[subject],"phone pin for camera "+str(subject))
	var place:String=c.Places.PLACES[subject][1]
	var tag:="%02d-%02d"%[id,subject]
	var offset:float=g.travel_to(pos,atan2(pos.x-aim.x,-pos.y-aim.z))
	refresh()
	check(offset>=0. and offset<=3.1,"observer "+place)
	await RenderingServer.frame_post_draw
	var labels:Array=c.stalls.values().filter(func(stall):return stall.label.is_visible_in_tree())
	var camera=g.photo
	camera.enter()
	var eye:Vector3=g.avatar.position+Vector3.UP*SHOTS[subject][0]
	var angle:=Basis.looking_at(aim-eye).get_euler()
	var focal:float=camera._half_height()/tan(deg_to_rad(SHOTS[subject][2])*.5)
	var pose:Dictionary=camera.snapshot()
	pose.merge({"x":eye.x,"y":eye.y,"z":eye.z,"yaw":angle.y,"pitch":angle.x,"focal":focal},true)
	if subject==15:pose.ev=-.85
	camera.recall(pose)
	for frame in 6:await RenderingServer.frame_post_draw
	check_labels(tag)
	await camera.capture()
	check_labels(tag)
	var path:String=camera.last_photo
	var match_file:bool=path.begins_with(s.directory) and FileAccess.file_exists(path)
	check(match_file,"PNG "+place)
	if match_file:
		var shot:=Image.load_from_file(path)
		check(shot and not shot.is_empty() and shot.save_jpg(PROOF+tag+".jpg",.97)==OK,"preview "+place)
	var recognised:bool=d.step=="print" and d.photo==path.get_file()
	print("SHOT ",tag," ",place," ",eye," pitch ",rad_to_deg(angle.x)," focal ",focal," match ",recognised," png ",path.get_file())
	check(recognised and g.folio.journal.pages.has(subject),"shutter "+place)
	check(s.d.target==People[id].at,"pin back to editor "+place)
	camera.leave()
	for frame in 2:await RenderingServer.frame_post_draw
	for stall in labels:
		check(stall.label.is_visible_in_tree(),"restored name "+tag+" "+str(stall.id))
		restored_labels+=1
	if not recognised:return
	var money:int=s.d.cash
	s.panel.open_circle("home")
	phone("publish")
	s.panel.close_phone()
	check(d.job==-1 and d.receipts.has(id) and s.d.cash==money+Book.PAY.photo+5,"publish "+place)

func run():
	if headless:
		quit(2)
		return
	s.slot.path=ProjectSettings.globalize_path(PROOF+"saves/")
	DirAccess.make_dir_recursive_absolute(s.slot.path)
	s.start(false,false,true)
	await campus()
	for i in People.size():
		if People[i].kind=="photo":await expose(i)
		if d.job!=-1:break
	print("KIOSK checked ",tested_labels," restored ",restored_labels)
	check(tested_labels>0 and restored_labels>0,"nameplate coverage")
	check(d.completed==8 and d.receipts.size()==8,"eight paid assignments")
	roundtrip("newspaper receipts")
	print("DONE ",d.completed," photos, earnings ",d.earned," checks ",checked," failures ",bad)
	for kind in ["AudioStreamPlayer","AudioStreamPlayer3D"]:
		for node in g.find_children("*",kind,true,false):node.stop()
	await create_timer(.24).timeout
	await leave()
	quit(int(bad>0))
