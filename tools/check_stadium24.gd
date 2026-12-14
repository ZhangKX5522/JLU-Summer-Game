extends "check_entrances.gd"
## godot --headless --path game -s "$PWD/tools/check_stadium24.gd" -- --check
## Test the exported collision, surveyed surfaces, graded treads and seat
## interactions. All points below are in the original track frame in metres.
const CENTRE := Vector2(-325.4,717.)
const ANGLE := deg_to_rad(-10.4)

func world(x:float,y:float)->Vector2:
	return CENTRE+Vector2(x,y).rotated(ANGLE)

func gates():
	for x in [-54.,62.]:
		for y in [-87.,87.]:
			var axis := Vector2(signf(x),signf(y)).normalized().rotated(ANGLE)
			for offset in [-1.84,0.,1.84]:
				var door: Vector2 = world(x,y)+axis.orthogonal()*offset
				var outside := door+axis*3.6
				var inside := door-axis*4.2
				start_at(outside,"corner")
				go(inside,3.9,"in")
				go(outside,3.9,"out")
				check(game.town.surface(point(door))==3,"paved entry",point(door))
				samples+=1
	# A swept capsule must stop against each panel in both directions.
	for row in [[-60.,-80.,-60.,80.],[-47.,-93.,55.,-93.],[-47.,93.,55.,93.],[68.,-80.,68.,-69.],[68.,69.,68.,80.]]:
		var a := world(row[0],row[1])
		var b := world(row[2],row[3])
		var n := a.direction_to(b).orthogonal()
		for i in ceili(a.distance_to(b)):
			var pos := a+a.direction_to(b)*(i+.5)
			var p := point(pos-n*2.35)
			var q := point(pos+n*2.35)
			check(not game.clear_segment(p,q) and not game.clear_segment(q,p),"wire panel",p)
			samples+=1

func terrace():
	for y in [-56.,-36.,-17.4,17.4,36.,56.]:
		for side in [-1.,1.]:
			var outer := world(49.95,y+side*5.8)
			var top := world(49.95,y)
			var walk := world(52.,y)
			start_at(outer,"stairs")
			level("landing",top,1.86)
			level("deck",walk,1.86)
			if go(top,1.78,"climb"):
				go(walk,1.78,"deck")
				go(top,1.78,"return")
				go(outer,3.9,"descent")
	stairs("rostrum",world(46.,0.),world(52.,0.),1.86,false)

func seating():
	var seats := 0
	for s in game.street.all:
		if not s.is_tier:continue
		seats+=1
		var p:Vector3=s.pos()-s.visual.basis.z*1.34
		var zone:int=game.hud.zone_at(Vector2(p.x,-p.z))
		check(zone>=0 and game.hud.zones[zone][2]=="中心运动场","terrace HUD",p)
		start_at(Vector2(p.x,-p.z),"seat")
		game.settle=0.
		game.focus=p
		game.yaw=s.heading()+PI
		game.heading=game.yaw
		game.pitch=-.12
		game.follow(.4)
		game.update_near()
		check(game.near==s,"seat discovery",p)
		if game.near!=s:continue
		game.interact()
		var sat := false
		for frame in 420:
			game._physics_process(1./60.)
			if game.mode=="sit" and game.phase>=1.:
				sat=true
				game.interact()
			if game.mode=="walk":break
		check(sat and game.mode=="walk" and game.hero.transform.is_finite(),"sit and stand",p)
		if game.mode!="walk":game.resume_walk()
	check(seats==47,"seat total",Vector3(seats,0,0))
	print("Terrace seats tested ",seats)

func run():
	game=load("res://campus.tscn").instantiate()
	root.add_child(game)
	for i in 150:
		await physics_frame
		if game.ready_to_play:break
	if not game.ready_to_play:
		quit(1)
		return
	game.set_physics_process(false)
	await physics_frame
	for place in [[-229.,883.,"莘子园餐厅"],[-411.,839.,"中国银行"],[-461.,710.,"鸿鹄餐厅"],[-418.,791.,"翔远餐厅"]]:
		var xy_pos:=Vector2(place[0],place[1])
		var zone:int=game.hud.zone_at(xy_pos)
		check(zone>=0 and game.hud.zones[zone][2]==place[2],"street HUD",point(xy_pos))
	gates()
	terrace()
	seating()
	print("Athletics ground checks ",samples," / motion ticks ",ticks," / failures ",errors)
	quit(1 if errors else 0)
