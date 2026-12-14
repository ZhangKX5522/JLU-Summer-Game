extends SceneTree
## Render a reproducible selection of views through the game's live camera.
## Pose list uses Blender XYZ and degrees, matching tools/landmarks.gd.
const VIEWS={
	"pair":[2,15.6,0,[104.,613.6,.88,102.25,608.2,.45,23.]],
	"dawn":[1,4.56,0,[104.,613.6,.91,102.25,608.2,.49,25.]],
	"shore":[2,14.2,0,[79.,772.,1.8,98.,653.,2.,21.]],
	"detail":[1,7.2,0,[-1337.,1108.,.76,-1338.64,1105.,.35,32.]],
	"ramp":[1,11.5,0,[16.5,277.,3.74,25.,248.,3.41,31.]],
	"pink":[0,15.2,0,[-29.,1012.,1.32,-21.,1030.,3.82,31.]],
	"garden":[0,14.5,0,[-850.8,623.,1.37,-861.,633.,3.,41.]],
	"spire":[0,16.1,0,[-23.3,1027.,1.68,-19.,1044.,3.15,34.]],
	"leaves":[2,9.78,0,[45.,786.,1.87,71.,762.,1.67,49.]],
	"trail":[3,10.4,0,[0.,297.,1.54,0.,291.,.08,34.]],
	"pine":[3,15.,0,[16.5,277.,3.74,25.,248.,3.41,31.]],
	"downpour":[1,17.,1,[15.,85.,.58,0.,172.,9.,43.]],
	"sleet":[3,16.,2,[15.,85.,.58,0.,172.,9.,43.]],
	"road":[3,10.,0,[120.,796.,2.,66.,800.,1.55,51.]],
	"winterroof":[3,13.1,0,[26.,305.,82.,3.,231.,8.,51.]],
	"entry":[1,21.,0,[-3.,277.,3.3,0.,228.,8.,59.]],
	"promenade":[2,19.,1,[68.1,786.75,1.49,69.49,781.35,.94,34.]],
	"rainroad":[1,21.4,1,[120.,796.,2.,66.,800.,1.55,51.]],
	"mist":[0,4.94,0,[45.,786.,1.87,71.,762.,1.67,49.]],
	"evening":[1,18.59,0,[76.,779.,1.05,107.,758.,1.91,37.]],
	"shallows":[1,16.,1,[76.,779.,1.05,107.,758.,1.91,37.]],
	"twilight":[1,19.6,0,[12.,96.,1.64,0.,158.,13.,39.]],
	"midnight":[3,21.8,2,[12.,96.,1.64,0.,158.,13.,39.]],
	"lily":[1,7.2,0,[-1337.,1108.,.76,-1338.64,1105.,.35,32.]],
	"lotus":[1,17.76,0,[-1334.,1110.,1.02,-1341.,1103.,.79,36.]],
	"gateway":[1,18.14,0,[12.,96.,1.64,0.,158.,13.,39.]],
	"south":[1,17.9,0,[-27.,316.,11.,-3.,240.,10.,48.]],
	"lecture":[0,9.5,0,[133.86,800.1,2.53,134.78,816.4,5.83,69.]],
	"frost":[3,11.,2,[-1089.542,1038.094,2.7,-1067.797,1023.844,3.,45.]],
	"fountain":[1,14.,0,[-1089.542,1038.094,2.7,-1067.797,1023.844,3.,45.]],
	"sunrise":[0,5.2,0,[68.1,786.75,1.49,69.49,781.35,.94,34.]],
	"lake":[1,18.36,0,[45.,786.,1.87,71.,762.,1.67,49.]],
	"yan":[1,12.,0,[-1339.,1114.,2.8,-1365.,1071.,4.,50.]],
	"blue":[1,20.45,0,[-27.,316.,11.,-3.,240.,10.,48.]],
	"library":[2,19.5,1,[-116.,225.4,8.2,-90.,223.8,20.,35.]],
	"lantern":[3,17.,2,[-1318.26,1116.,1.43,-1320.,1108.,1.55,39.]],
	"night":[1,22.4,0,[12.,96.,1.64,0.,158.,13.,39.]],
	"autumn":[2,15.9,0,[72.,775.,2.,95.,646.,3.,24.]],
	"avenue":[2,14.,0,[120.,796.,2.,66.,800.,1.55,51.]],
	"rain":[1,14.5,1,[120.,796.,2.,66.,800.,1.55,51.]],
	"snow":[3,11.5,2,[12.,96.,1.64,0.,158.,13.,39.]],
	"ice":[3,14.5,0,[45.,786.,1.87,71.,762.,1.67,49.]],
	"winter":[3,10.,0,[-27.,316.,11.,-3.,240.,10.,48.]],
	"blossom":[0,8.,0,[-29.7,1004.7,2.03,-21.,1033.5,2.7,37.]],
	"plum":[0,9.,0,[-53.,995.8,2.35,-32.4,985.5,2.75,39.]],
	"snowman":[3,13.8,2,[-112.91,618.04,1.13,-110.1,619.34,.9,39.]],
	"tower":[0,11.,0,[-24.,267.,15.,-25.,230.,17.,44.]],
	"walk":[2,15.,0,[76.7,412.,1.57,70.25,415.8,1.15,47.]],
	"north":[2,15.7,0,[56.,620.,1.89,86.,627.,1.32,48.]]
}
func _initialize():
	run.call_deferred()

func run():
	var args:=OS.get_cmdline_user_args()
	if args.is_empty() or args[0]!="--check" or DisplayServer.get_name()=="headless":
		push_error("Use a graphical window and -- --check <folder> [views...]")
		quit(2)
		return
	var pass_name:=args[1] if args.size()>=2 else "review"
	var output:=ProjectSettings.globalize_path("res://../qa/v20/"+pass_name+"/")
	DirAccess.make_dir_recursive_absolute(output)
	var game=load("res://campus.tscn").instantiate()
	root.add_child(game)
	for i in 24:await process_frame
	if not game.ready_to_play:quit(1);return
	game.climate.rate=0.
	game.photo.enter()
	game.photo.clean=true
	game.photo.hide()
	game.photo.set_process(false)
	game.town.swans.set_process(false)
	game.town.swans.seek(4.)
	for label in VIEWS:
		if args.size()>2 and not args.has(label):continue
		var take=VIEWS[label]
		var a=take[3]
		var cam:Camera3D=game.cam
		cam.position=Vector3(a[0],a[2],-a[1])
		var target=Vector3(a[3],a[5],-a[4])
		cam.position.y+=game.town.Grade.at(cam.position)
		target.y+=game.town.Grade.at(target)
		cam.look_at(target)
		cam.fov=a[6]
		game.photo.optics.dof_blur_far_enabled=label in ["detail","pair","spire"]
		game.photo.optics.dof_blur_far_distance=3.95 if label=="detail" else 7.
		game.photo.optics.dof_blur_far_transition=6. if label=="detail" else 14.
		game.photo.optics.dof_blur_amount=.165 if label=="detail" else .115
		game.trees.update_view(cam.position)
		game.town.meadow.follow(cam.position)
		game.climate.season=take[0]
		game.climate.hour=take[1]
		game.climate.weather=take[2]
		game.climate.apply(0.,true)
		if label=="trail":
			for i in 16:
				game.tracks.record(game.town,Vector3(.26,8.,-296.+i*.664),PI,(i%2)*PI,"walk")
		for i in 13:await process_frame
		var start:=Time.get_ticks_usec()
		var n:=75 if args.has("--measure") else 8
		for i in n:await process_frame
		var fps:=snappedf(n*1.e6/(Time.get_ticks_usec()-start),.1)
		await RenderingServer.frame_post_draw
		var img:=root.get_texture().get_image()
		if img.save_png(output+label+".png")!=OK:quit(2);return
		if args.has("--gallery"):
			var gallery:=ProjectSettings.globalize_path("res://../docs/2.0/")
			DirAccess.make_dir_recursive_absolute(gallery)
			if img.save_jpg(gallery+label+".jpg",.929)!=OK:quit(2);return
		print(label," ",img.get_size()," ",fps," FPS  ",cam.position,"  sun ",game.climate.sun_dir)
	game.queue_free()
	await create_timer(.33).timeout
	quit()
