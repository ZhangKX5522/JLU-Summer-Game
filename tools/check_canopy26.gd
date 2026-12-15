extends "check_continuity22.gd"
## Local audit of the five avenue sections; no default game scene, save or screenshot.
## Shares the existing CPU/vertex coverage test for the three LOD bands.
func issue(message:String):
	if errors<6:push_error(message)
	errors+=1

func run():
	var bank:Resource=load("res://nature/grove.res")
	var canopy=load(get_script().resource_path.get_base_dir().path_join("canopy26.gd"))
	var sites:PackedFloat32Array=bank.get_meta("sites")
	var marks:PackedByteArray=bank.get_meta("avenues26",PackedByteArray())
	var templates:Array=bank.get_meta("templates")
	var survey:=FileAccess.get_file_as_bytes("res://world/survey.jlu").decompress(6144*4096*2,FileAccess.COMPRESSION_ZSTD)
	if marks.is_empty() or marks.size()*8!=sites.size() or survey.is_empty():
		push_error("Bake the 2.6 tree and ground data first")
		quit(1)
		return
	var points:=PackedVector2Array()
	var counts:=[0,0,0,0,0]
	var lowest:=[INF,INF,INF,INF,INF]
	var highest:=[0.,0.,0.,0.,0.]
	for i in marks.size():
		var p:=Vector2(sites[i*8],-sites[i*8+2])
		points.append(p)
		var row:=int(canopy.corridor(p).x)
		var kind:=int(sites[i*8+7])
		if (row>=0 and kind not in [4,5])!=(marks[i]>0) or marks[i]>9:
			issue("Incorrect roadside tag at %s"%p)
			continue
		if not marks[i]:continue
		var j:=2*(roundi((p.y+256)*2)*6144+roundi((p.x+1792)*2))
		if survey[j+1]!=1 or absf((survey[j]-23)*.0025-sites[8*i+1])>.15:
			issue("Tree off soil at %s"%p)
		var h:float=templates[kind*3].get_aabb().end.y*sites[8*i+4]
		counts[row]+=1
		lowest[row]=minf(lowest[row],h)
		highest[row]=maxf(highest[row],h)
	for i in canopy.TRANSPLANTS:
		if not marks[i] or points[i].distance_to(canopy.TRANSPLANTS[i])>1.5:
			issue("Check transplanted tree %d"%i)
	if counts.has(0) or lowest[canopy.TUQIANG]<=17.51:
		issue("Avenue gap or trees below grandstand stays")
	print("Avenue counts ",counts," min heights ",lowest," max heights ",highest)
	# Replaying absolute scales must leave the baked data unchanged.
	var test:=Resource.new()
	test.set_meta("avenues26",marks.duplicate())
	if canopy.grow(test,points,sites.duplicate()):issue("Stale or unstable avenue data")

	var trees=load("res://nature/groves.gd").new()
	var cam:=Camera3D.new()
	root.add_child(cam)
	cam.current=true
	root.add_child(trees)
	await process_frame
	for row in canopy.ROWS:
		for k in range(2,row.size()):
			var a:Vector2=row[k-1]
			var b:Vector2=row[k]
			var steps:=ceili(a.distance_to(b)/6.)
			for j in steps:
				var p:=a.lerp(b,float(j)/steps)
				cam.position=Vector3(p.x,1.8,-p.y)
				cam.fov=[58.,58.,58.,58.,14.,32.][j%6]
				trees.update_view(cam.position)
				audit(trees,cam)
	print("Avenue tree checks ",inspected,", overlap checks ",transitions,", errors ",errors)
	trees.queue_free()
	cam.queue_free()
	await process_frame
	quit(int(errors>0 or transitions==0))
