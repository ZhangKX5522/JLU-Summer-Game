extends RefCounted
## Keep camera volumes out of terrain and architecture. The player mesh is
## intentionally open above the first storey and fenced around water, so
## optics get an independent collision layer built from the visible district.
const CAMERA_LAYER := 8
const RADIUS := .19
const MIN_HEIGHT := .34
const SKIN := .012
var _probe := PhysicsShapeQueryParameters3D.new()
var _reach := INF
var _ends:PackedInt32Array
var _levels:PackedFloat32Array

func prepare(game):
	var file := FileAccess.open("res://world/airspace.jlu",FileAccess.READ)
	var size := file.get_32()
	var raw := file.get_buffer(file.get_length()-4).decompress(size,FileAccess.COMPRESSION_ZSTD)
	file.close()
	assert(raw.size()==size)
	var shell := ConcavePolygonShape3D.new()
	shell.backface_collision=true
	var end:=4+raw.decode_u32(0)
	var split:=(raw.size()+end)>>1
	shell.set_faces(raw.slice(4,end).to_vector3_array())
	_ends=raw.slice(end,split).to_int32_array()
	_levels=raw.slice(split).to_float32_array()
	var body := StaticBody3D.new()
	body.name="CameraShell"
	body.collision_layer=CAMERA_LAYER
	body.collision_mask=0
	var collider := CollisionShape3D.new()
	collider.shape=shell
	body.add_child(collider)
	game.add_child(body)
	var sphere := SphereShape3D.new()
	sphere.radius=RADIUS
	_probe.shape=sphere
	# Keep freestanding trunks, bikes and benches. Only the district body
	# contains the invisible lake guards and the truncated walking shell.
	var ignore:Array[RID]=[]
	for child in game.town.get_children():
		if child is StaticBody3D:ignore.append(child.get_rid())
	_probe.exclude=ignore
	_probe.collision_mask=CAMERA_LAYER|1|2

func floor_y(game,p:Vector3)->float:
	# level() includes the grade, survey, exact stair treads and bridge decks.
	# At a mesh seam use the higher of that surface and the displaced turf.
	var ground:=maxf(game.town.level(p),game.town.rise(p))
	# The walking survey returns the *bed* of a channel, up to 0.45 m
	# below the surface. Use the actual spillway profile in cascade.gd
	# plus the peak shader displacement, also safe on the frozen sheet.
	var south:=-p.z
	if absf(p.x-61.)<4.65 and south>616.8 and south<657.7:
		var fall:=smoothstep(633.54,634.47,south)
		return maxf(ground,lerpf(1.03,.25,fall))
	# Water heights are run-length encoded on the same grid as the
	# walking survey. Include the static freeze and the peak of each wave.
	var cell:int=game.town.lookup(p)>>1
	return maxf(ground,_levels[_ends.bsearch(cell)])

func _sweep(space:PhysicsDirectSpaceState3D,start:Vector3,delta:Vector3)->PackedFloat32Array:
	_probe.transform=Transform3D(Basis.IDENTITY,start)
	_probe.motion=delta
	return space.cast_motion(_probe)

func _approach_edge(game,start:Vector3,end:Vector3)->Vector3:
	# A tread can be followed. A sharp rise at the side of a plinth must
	# interrupt horizontal travel, not hoist the camera onto its roof.
	var allowed:=maxf(start.y,end.y)+.34
	var base:=floor_y(game,end)+MIN_HEIGHT
	if base>allowed:
		var beyond:=end
		end=start
		for i in 6:
			var middle:=end.lerp(beyond,.5)
			if floor_y(game,middle)+MIN_HEIGHT>allowed:beyond=middle
			else:end=middle
		base=floor_y(game,end)+MIN_HEIGHT
	end.y=maxf(base,end.y)
	return end

func fly(game,start:Vector3,requested:Vector3)->Vector3:
	var space:PhysicsDirectSpaceState3D=game.get_world_3d().direct_space_state
	var at:=start
	var target:=requested
	# Stop short of impact and project the remaining travel along the wall.
	# A second sweep handles the edge where two walls meet.
	for pass_index in 3:
		target=_approach_edge(game,at,target)
		var step:=target-at
		var length:=step.length()
		if length<.0001:break
		var hit:=_sweep(space,at,step)
		if hit[0]>=1.:
			return target
		var fraction:=maxf(0.,hit[0]-SKIN/length)
		_probe.motion=Vector3.ZERO
		_probe.transform.origin=at+step*(hit[1]+SKIN/length)
		var contact:=space.get_rest_info(_probe)
		at=_approach_edge(game,at,at+step*fraction)
		if contact.is_empty():break
		var normal:Vector3=contact.normal
		target=at+(target-at).slide(normal)
	return at

func follow(game,origin:Vector3,target:Vector3,dt:float)->Vector3:
	# Ease the boom up near the floor, preserving the user's look angle.
	# Sample the *whole* arm as well: its centre can cross a raised stair
	# or the crest of an embankment even when both endpoints are clear.
	var base:=floor_y(game,target)+MIN_HEIGHT
	var excess:=clampf((base+.32-target.y)/.64,0.,1.)
	target.y=minf(maxf(origin.y,target.y),maxf(base,target.y+.32*excess*excess))
	var step:=target-origin
	var dist:=step.length()
	if dist<.001:return target
	var space:PhysicsDirectSpaceState3D=game.get_world_3d().direct_space_state
	var fraction:=_sweep(space,origin,step)[0]
	if fraction<1.:fraction=maxf(0.,fraction-SKIN/dist)
	var count:=maxi(1,ceili(dist*fraction/.42))
	for i in range(1,count+1):
		var sample:=origin+step*(fraction*i/count)
		if sample.y<floor_y(game,sample)+MIN_HEIGHT-.001:
			var lo:=fraction*(i-1)/count
			var hi:=fraction*i/count
			for j in 5:
				var mid:=(lo+hi)*.5
				var p:=origin+step*mid
				if p.y<floor_y(game,p)+MIN_HEIGHT:hi=mid
				else:lo=mid
			fraction=lo
			break
	# Retract immediately on impact, extend with a damped spring when the
	# obstruction clears. A teleport resets the spring via follow(2).
	var available:=fraction*dist
	if dt>=1. or _reach>=available:
		_reach=available
	else:
		_reach=lerpf(_reach,available,1.-exp(-dt*8.5))
	var at:=origin+step*(_reach/dist)
	return _approach_edge(game,origin,at)
