extends RefCounted
## Only the outdoor campaign uses stamina and vertical motion. The terrain
## height survey and the static body colliders are separate in this world.
const G=9.81
const PUSH=3.
const COST=12.
const STEP=.27
var airborne:=false
var vertical:=0.
var lift:=0.
var brace:=0.
var compression:=0.
var _on_block:=false
var _edge:=false
var _jump:=false
var _rest:=0.
var _landing:=0.

func reset():
	airborne=false
	vertical=0.
	lift=0.
	brace=0.
	compression=0.
	_on_block=false
	_edge=false
	_jump=false
	_landing=0.

func request(world):
	if world.mode!="walk" or airborne or world.flight.active:return
	if world.session.carrying():
		world.session.say("请放下手中物品再跳")
		return
	_jump=true

func prepare(world,wanted:Vector3,dt:float)->Vector3:
	var s=world.session
	var data:Dictionary=s.d.get("community",{})
	if not data.has("energy"):
		_jump=false
		return wanted
	var run:=wanted.length()>1.8
	compression=move_toward(compression,0.,dt*1.3)
	_landing=maxf(0.,_landing-dt)
	brace=sin(PI*clampf(_landing/.18,0.,1.))
	if data.tired and data.energy>=22.:data.tired=false
	if _jump:
		_jump=false
		if not s.carrying() and not airborne and _landing<=0.:
			if data.energy<COST or data.tired:s.say("体力不足，停步休息片刻")
			elif not world.avatar.test_move(world.avatar.transform,Vector3.UP*.12):
				airborne=true
				vertical=PUSH
				data.energy-=COST
				_rest=.85
				s.changed()
	if run and (data.tired or data.energy<=0.):wanted=wanted.limit_length(1.78)
	if run and not data.tired and not airborne:
		data.energy=maxf(0.,data.energy-dt*4.6)
		_rest=.85
	elif not airborne:
		_rest=maxf(0.,_rest-dt)
		if _rest<=0.:
			data.energy=minf(100.,data.energy+dt*(8. if wanted.length()<.1 else 2.))
	if data.energy<=0. and not data.tired:
		data.tired=true
		s.changed()
		s.say("冲刺体力耗尽，停步恢复更快")
	return wanted

# Check a flat top across both shoes and ahead of the landing. Trees,
# people, parked bikes, bench edges and steep geometry are never steps.
func _surface(world,p:Vector3)->float:
	var query:=PhysicsRayQueryParameters3D.create(p+Vector3.UP*(STEP+.04),p-Vector3.UP*.37,1)
	var hit=world.get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty() or hit.normal.y<.97 or not hit.collider is StaticBody3D:return -INF
	return hit.position.y

func _step(world,dt:float)->bool:
	var actor:CharacterBody3D=world.avatar
	var travel:=actor.velocity*dt
	if travel.length_squared()<.000001 or not actor.test_move(actor.transform,travel):return false
	var ahead:=travel.normalized()
	var side:=ahead.cross(Vector3.UP)*.147
	var at:=actor.position+ahead*.37
	if world.town.surface(at)==6:return false
	var top:=_surface(world,at)
	var height:=top-actor.position.y
	if height<.045 or height>STEP:return false
	for sample in [at-side,at+side,at+ahead*.24]:
		if absf(_surface(world,sample)-top)>.025:return false
	var rise:=Vector3.UP*height
	if actor.test_move(actor.transform,rise) or actor.test_move(actor.transform.translated(rise),travel+ahead*.32):return false
	actor.position.y=top
	compression=minf(.16,height*.77)
	_on_block=true
	return true

func move(world,dt:float)->float:
	var body:CharacterBody3D=world.avatar
	var old:=body.position
	var on_step:=not airborne and _step(world,dt)
	var y:=body.position.y
	body.move_and_slide()
	body.position=world.boundary.limit(body.position)
	body.position.y=y
	var p:=body.position
	var floor_y:float=world.town.level(p)
	var prior:float=world.town.level(old)
	if world.town.surface(p)==6 and world.town.surface(old)!=6 or absf(floor_y-prior)>.32 and absf(floor_y-y)>.36:
		body.position=old
		body.velocity=Vector3.ZERO
		p=old
		floor_y=prior
	if airborne or _on_block:
		var support:=_surface(world,p)
		# Keep the support at the edge until the capsule has cleared it.
		if _on_block and support<y-.025:
			for axis in [Vector3.RIGHT,Vector3.LEFT,Vector3.BACK,Vector3.FORWARD]:
				support=maxf(support,_surface(world,p+axis*.298))
		if on_step:support=y
		_on_block=support>floor_y+.015 and support<=y+.04
		if _on_block:floor_y=support
	if _edge:
		# A descent may catch the rim of a bench instead of the middle
		# of a tread. Keep supporting the capsule until it clears the rim.
		_edge=body.test_move(body.transform,Vector3.DOWN*.035)
		if _edge:floor_y=maxf(floor_y,y)
	if airborne:
		var dy:=vertical*dt-.5*G*dt*dt
		vertical-=G*dt
		var collision:=body.move_and_collide(Vector3.UP*dy)
		if collision and dy>0.:vertical=0.
		lift=maxf(0.,body.position.y-floor_y)
		if collision and dy<0. and lift>.082:
			_edge=true
			floor_y=body.position.y
		if vertical<=0. and (lift<=.001 or collision and dy<0.):
			body.position.y=floor_y
			vertical=0.
			lift=0.
			airborne=false
			_landing=.18
	elif _on_block:body.position.y=floor_y
	else:body.position.y=lerpf(y,floor_y,1.-exp(-(69. if absf(floor_y-y)>.045 else 36.)*dt))
	body.velocity.y=0.
	return Vector2(body.position.x-old.x,body.position.z-old.z).length()
