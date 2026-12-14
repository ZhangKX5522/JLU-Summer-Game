extends SceneTree
## Run from the game repository with --headless --path game -s "$PWD/tools/check_climate.gd" -- --check
var errors:=0
var assertions:=0

func _initialize():
	if not "--check" in OS.get_cmdline_user_args():
		quit(2)
		return
	run.call_deferred()

func verify(ok:bool,label:String):
	assertions+=1
	if not ok:
		errors+=1
		push_error(label)

func run():
	var game=load("res://campus.tscn").instantiate()
	root.add_child(game)
	for frame in 120:
		if game.ready_to_play:break
		await physics_frame
	if not game.ready_to_play:
		quit(2)
		return
	var c=game.climate
	var town=game.town
	c.set_process(false)
	verify(c._pool.size()==36 and c._lamp_sites.size()==1041,"Lamp positions and budget")
	for season in 4:
		c.season=season
		c.hour=11.65
		c.weather=0
		c.apply(0.,true)
		var clear_fog:float=town.env.fog_density
		verify(c.weights[season]==1. and c.air.z==0. and c.sun_dir.y>.36,"Noon %s"%season)
		verify(town.gates.fountain.visible==(season!=3) and game.swifts.visible==(season!=3),"Winter spray or swifts")
		verify(town.lotus.visible==(season in [1,2]) and town.swans.visible==(season!=3),"Lake vegetation or swans")
		verify(not c._rain.visible and not c._pool.any(func(l):return l.visible),"Clear noon lamp or precipitation")
		c.weather=1
		c.apply(.12)
		verify(c._rain.visible and c.air.x>0. and c.air.x<1. and town.env.fog_density>clear_fog,"Rain onset")
		c.apply(3.)
		verify(c.air.x==1. and not game.swifts.visible,"Rain settled")
		c.weather=2
		c.apply(0.,true)
		verify((c.weather==2)==(season==3) and c.air.y==float(season==3),"Only winter allows snowfall")
		c.hour=23.99
		c.apply(0.,true)
		verify(c.air.z==1. and not town.swans.visible and c.sun_dir.y<0.,"Midnight")
		verify(c._pool.any(func(l):return l.visible and l.light_energy>0.),"No nearby light at night")
		c.rate=0.
		c.advance(10.)
		verify(c.hour==23.99 and c.season==season,"Paused clock")
		c.rate=1.
		c.advance(1.)
		c.apply(1.)
		verify(c.hour<.01 and c.season==(season+1)%4 and c.weather==0,"Cross midnight")
		verify(c.weights[season]>.8 and c.weights[season]<1.,"Season should blend")
		c.apply(90.)
		verify(c.weights[c.season]==1. and c.air.y==0.,"Season should settle")
	c.auto_season=false
	c.hour=23.99
	c.advance(1.)
	verify(c.season==0 and c.hour<.01,"Season lock")
	c.season=3
	c.weather=2
	c.apply(0.,true)
	for i in 8:game.tracks.record(town,Vector3(.26,8.,-296.+i*.664),PI,(i%2)*PI,"walk")
	verify(game.tracks.cursor>0 and game.tracks.pool.size()==96,"Tracks on winter plaza")
	c.season=0
	c.apply(0.,true)
	verify(not game.tracks.pool.any(func(mark):return mark.visible),"Tracks must melt")
	game.photo.enter()
	var frozen:float=c.hour
	c._process(1.)
	verify(c.hour==frozen,"Photo time lock")
	game.photo.leave()
	c._process(1.)
	verify(is_equal_approx(c.hour,frozen+1./60.),"Resume clock")
	game.queue_free()
	await process_frame
	print("Climate checks ",assertions," failures ",errors)
	quit(1 if errors else 0)
