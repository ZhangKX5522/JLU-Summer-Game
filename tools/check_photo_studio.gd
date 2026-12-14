extends "check_photo.gd"
## From the repository root:
## godot --path game -s "$PWD/tools/check_photo_studio.gd" -- --check [--movies]
## Headless runs cover controls, interpolation and the muxer. With a display,
## this also captures independent PNGs. --movies renders all three 3 s reels.
## --uhd adds a full 2 s exposure and two high-resolution movie passes.
var exports:Array[String]=[]
var out:String

func aim(eye:Vector3,target:Vector3,angle:float):
	var pose:Dictionary=photo.snapshot()
	var orientation:=Basis.looking_at(target-eye).get_euler()
	pose.x=eye.x
	pose.y=eye.y
	pose.z=eye.z
	pose.yaw=orientation.y
	pose.pitch=orientation.x
	pose.focal=photo._half_height()/tan(deg_to_rad(angle)*.5)
	photo.recall(pose)

func screen(name:String):
	if not native:return
	photo.duration=0.
	for i in 4:await RenderingServer.frame_post_draw
	var image:=root.get_texture().get_image()
	check(image.save_png(out.path_join(name+".png"))==OK,"Save "+name)

func finish_shot():
	for i in 1200:
		if not photo.saving:break
		await process_frame
	check(not photo.saving and not photo._preview,"Export failed to finish")

func validate_reel(path:String,count:int):
	var file:=FileAccess.open(path,FileAccess.READ)
	if not file:
		check(false,"Reel missing")
		return
	check(file.get_buffer(4).get_string_from_ascii()=="RIFF","RIFF marker")
	check(file.get_32()==file.get_length()-8,"RIFF length")
	file.seek(48)
	check(file.get_32()==count,"Frame count")
	file.seek(220)
	check(file.get_buffer(4).get_string_from_ascii()=="movi","Stream list")
	for i in count:
		check(file.get_buffer(4).get_string_from_ascii()=="00dc","Frame chunk")
		var size:=file.get_32()
		if i in [0,count/2,count-1]:
			var image:=Image.new()
			check(image.load_jpg_from_buffer(file.get_buffer(size))==OK,"Decodable JPEG")
			check(image.get_width()>0 and image.get_height()>0,"Movie frame dimensions")
		else:file.seek(file.get_position()+size)
		if size%2:file.get_8()
	check(file.get_buffer(4).get_string_from_ascii()=="idx1" and file.get_32()==16*count,"Index")
	file.close()

func sensor_test():
	var sensor=photo.Sensor.new()
	sensor.open(photo,Vector2i(128,128),false,true)
	var swatch:=ColorRect.new()
	swatch.size=Vector2(128,128)
	sensor.view.add_child(swatch)
	# A second exposure must start with an opaque sample on a clean plate.
	for cycle in 2:
		var sequence:=[Color.RED,Color.BLUE,Color.GREEN] if cycle==0 else [Color.BLACK,Color.WHITE]
		for j in sequence.size():
			swatch.color=sequence[j]
			await sensor.sample_frame(j)
		var result:Color=sensor.develop().get_pixel(28,28)
		var expected:=1./sequence.size()
		for value in [result.r,result.g,result.b]:
			check(absf(value-expected)<.012,"Temporal accumulation on GPU")
	sensor.close()

func codec():
	var path:String=photo._destination(out,".avi"," Test")
	var reel=photo.Reel.new()
	check(reel.open(path,Vector2i(64,64),24)==OK,"Create reel")
	var image:=Image.create(64,64,false,Image.FORMAT_RGB8)
	for i in 8:
		image.fill(Color.from_hsv(float(i)/8.,.7,.8))
		check(reel.append(image)==OK,"Write reel")
	check(reel.finish()==OK,"Finalize reel")
	validate_reel(path,8)
	DirAccess.remove_absolute(path)

func high_resolution():
	game.climate.season=2
	game.climate.hour=15.45
	aim(Vector3(72.,2.,-775.),Vector3(95.,3.,-646.),24.)
	photo._set_stock(2)
	photo.shutter=2.
	game.hero.show()
	game.extras.show()
	photo.capture(true)
	await finish_shot()
	check(photo.last_samples==32,"Long exposure 32 samples")
	check(Image.load_from_file(photo.last_photo).get_size()==photo.Sensor.fit(photo.size,2160),"UHD photo")
	print("Long exposure ",photo.last_photo," samples ",photo.last_samples)
	photo.shutter=.008
	var timeline=photo.timeline
	timeline.duration_index=0
	timeline.mode=1
	game.climate.hour=14.9
	for resolution in [1,2]:
		timeline.resolution_index=resolution
		var then:=Time.get_ticks_msec()
		photo.export_movie()
		await finish_shot()
		if exports.back().ends_with(".avi"):
			validate_reel(exports.back(),72)
			var file:=FileAccess.open(exports.back(),FileAccess.READ)
			file.seek(64)
			var size:=Vector2i(file.get_32(),file.get_32())
			check(size==photo.Sensor.fit(photo.size,photo.Path.HEIGHTS[resolution]),"AVI dimensions")
			file.close()
		else:check(false,"Large movie missing")
		print("Rendered ",exports.back()," samples ",photo.last_samples," time ",Time.get_ticks_msec()-then," ms")

func run():
	game=load("res://campus.tscn").instantiate()
	root.add_child(game)
	for i in 120:
		if game.ready_to_play:break
		await physics_frame
	if not game.ready_to_play:
		push_error("Campus failed to start")
		quit(1)
		return
	photo=game.photo
	out=photo._prepare_folder()
	game.memories.book_path=out.path_join("test-journal.json")
	photo.media_saved.connect(func(path,_state):exports.append(path))
	var climate=game.climate
	tap(KEY_P)
	codec()
	if native:await sensor_test()
	var original:Dictionary=photo.snapshot()
	photo.suspended=true
	tap(KEY_H)
	check(not photo.clean and not photo.visible,"Input while journal open")
	photo.suspended=false
	original.wetness=.68
	original.clearing=.32
	original.season=2
	original.hour=15.5
	photo.recall(JSON.parse_string(JSON.stringify(original)))
	check(is_equal_approx(climate.wetness,.68) and is_equal_approx(climate._clearing,.32),"Recall pavement and clearing")
	aim(Vector3(72.,2.,-775.),Vector3(95.,3.,-646.),24.)
	await screen("environment")
	tap(KEY_TAB)
	slide(7,.24)
	var wide:float=photo.optics.dof_blur_amount
	slide(7,.93)
	check(photo.optics.dof_blur_amount<wide,"Aperture")
	slide(7,.40)
	slide(3,.63)
	slide(8,5./9.)
	check(is_equal_approx(photo.shutter,.125),"Shutter stops")
	await screen("lens")
	tap(KEY_TAB)
	click(photo._stock_rect(2).get_center())
	check(photo.film==2 and game.town.env.adjustment_color_correction!=null,"Film LUT")
	var before_balance=game.town.env.adjustment_color_correction
	slide(9,40./55.)
	check(photo.kelvin==7000 and before_balance!=game.town.env.adjustment_color_correction,"White balance LUT")
	photo.recall(JSON.parse_string(JSON.stringify(photo.snapshot())))
	check(photo.kelvin==7000,"Recall colour temperature")
	await screen("film")
	slide(9,26./55.)
	click(photo._stock_rect(5).get_center())
	await screen("silver")
	if native:
		photo.capture()
		await finish_shot()
		check(photo.last_samples>=3 and exports.size()==1,"Slow shutter exposure")
		var silver:=Image.load_from_file(photo.last_photo)
		var chroma:=0.
		for y in 12:
			for x in 12:
				var c:=silver.get_pixel((x+1)*silver.get_width()/13,(y+1)*silver.get_height()/13)
				chroma+=absf(c.r-c.b)
		check(chroma/144.<.057,"Silver stock missing in exposure")
		print("Silver photo ",silver.get_size()," chroma ",chroma/144.)
	click(photo._stock_rect(0).get_center())
	photo.shutter=.008
	photo.blur=0.
	photo._lens()
	click(Vector2(218,580))
	if native:
		photo.capture()
		await finish_shot()
		var image:=Image.load_from_file(photo.last_photo)
		check(image.get_size()==photo.Sensor.fit(photo.size,1080),"2x supersampling")
	click(Vector2(54,580))
	click(Vector2(68,100))
	if native:
		var before:=exports.size()
		click(photo.BUTTONS.seasons.get_center())
		await finish_shot()
		check(exports.size()==before+4 and climate.season==2,"Four-season set and restore")
		for i in 4:check(exports[before+i].ends_with(photo.SEASONS[i]+".png"),"Photo suffix")
	click(Vector2(352,100))
	var timeline=photo.timeline
	aim(Vector3(-40.,20.,-340.),Vector3(-3.,20.,-235.),46.)
	climate.hour=15.
	click(Vector2(64,360))
	aim(Vector3(-12.,16.,-325.),Vector3(2.,20.,-231.),42.)
	climate.hour=16.2
	click(Vector2(64,360))
	climate.hour=16.8
	click(Vector2(220,360))
	check(timeline.keys.size()==2 and timeline.keys[1].hour==16.8,"Key append and replace")
	check(timeline.frame(.5,photo.snapshot()).x==-26.,"Spline midpoint")
	var edge=photo.Path.new()
	for sign_x in [1.,-1.]:
		var state:Dictionary=photo.snapshot()
		state.yaw=sign_x*3.12
		state.hour=23. if sign_x>0. else 1.
		edge.add(state)
	var at_mid:Dictionary=edge.frame(.5,photo.snapshot())
	check(absf(at_mid.yaw)>3.13 and absf(at_mid.hour)<.001,"Yaw and midnight interpolation")
	click(Vector2(54,471))
	await screen("timeline")
	var origin:Vector3=game.cam.position
	click(photo.BUTTONS.preview.get_center())
	check(photo._preview and game.cam.position!=origin,"Start preview")
	tap(KEY_ESCAPE)
	check(not photo._preview and game.cam.position==origin,"Preview restores camera")
	if native:
		photo.export_movie()
		await process_frame
		tap(KEY_ESCAPE)
		await finish_shot()
		check(not Array(DirAccess.get_files_at(out)).any(func(file):return file.ends_with(".avi.part")),"Partial output")
		if "--movies" in OS.get_cmdline_user_args():
			for mode in [2,0,1]:
				if mode==0:
					aim(Vector3(45.,2.,-786.),Vector3(71.,2.,-762.),42.)
					origin=game.cam.position
				if mode==1:
					climate.hour=14.5
				click(photo._segment(mode,3,166.).get_center())
				photo.shutter=1./30. if mode==2 else .008
				var then:=Time.get_ticks_msec()
				tap(KEY_ENTER)
				await finish_shot()
				check(exports.back().ends_with(".avi"),"Movie export")
				if exports.back().ends_with(".avi"):validate_reel(exports.back(),72)
				print("Rendered ",exports.back()," samples ",photo.last_samples," time ",Time.get_ticks_msec()-then," ms")
				check(game.cam.position==origin and climate.is_processing(),"Restore camera after movie")
	click(Vector2(340,360))
	check(timeline.keys.size()==1,"Delete key")
	if native and "--uhd" in OS.get_cmdline_user_args():await high_resolution()
	tap(KEY_ESCAPE)
	check(not photo.active and game.town.env.adjustment_color_correction==null,"Restore roaming colour")
	game.climate.set_process(false)
	for kind in ["AudioStreamPlayer","AudioStreamPlayer3D"]:
		for stream in game.find_children("*",kind,true,false):stream.stop()
	await create_timer(.25).timeout
	game.queue_free()
	await create_timer(.25).timeout
	print("Studio test failures ",failures)
	quit(1 if failures else 0)
