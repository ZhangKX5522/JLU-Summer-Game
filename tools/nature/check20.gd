extends SceneTree
## godot --headless --path game -s ../tools/nature/check20.gd -- --check
const Grove=preload("res://nature/groves.gd")
const Orchard=preload("res://nature/orchard.gd")
var failures:=0

func _initialize():run.call_deferred()

func expect(value:bool,reason:String):
	if not value:
		failures+=1
		push_error(reason)

func run():
	var game=preload("res://campus.tscn").instantiate()
	root.add_child(game)
	for i in 10:await physics_frame
	game.set_physics_process(false)
	game.climate.set_process(false)
	var grove=game.trees
	var n:={}
	var original=Grove.TREE_BANK.get_meta("sites")
	for sector in grove._sectors.values():
		for item in sector.trees:
			n[item.form]=n.get(item.form,0)+1
	for kind in [Grove.Form.POPLAR,Grove.Form.WILLOW,Grove.Form.PLUM]:
		var total:=0
		for i in range(7,original.size(),8):
			if original[i]==kind:total+=1
		expect(total==n[kind],"Tree kind %d lost its form"%kind)
	var orchard:=Orchard.sites()
	expect(orchard.size()==23,"Expected 23 saplings")
	for site in orchard:
		var p:=Vector3(site.x,0.,-site.y)
		p.y=game.town.level(p)
		expect(game.town.surface(p)==1,"Grass expected at %s"%p)
		expect(not game.clear_segment(p,p),"Missing trunk collider at %s"%p)
		for j in 18:
			var q:=p+Vector3.RIGHT.rotated(Vector3.UP,j*TAU/18.)*2.15
			expect(game.town.surface(q)==1 and game.clear_segment(q,q),"Blocked crown perimeter at %s"%q)
		for stop in game.street.all:
			expect(p.distance_to(stop.pos())>3.,"Parking conflict at %s"%p)
	var pose:=Vector3(-29.7,2.,-1004.7)
	grove.update_view(pose)
	var n_near=grove._fall._groups.size()
	expect(n_near>0,"Missing falling leaves")
	for s in [0,1,2,3,1]:
		game.climate.season=s
		game.climate.apply(.0,true)
		await physics_frame
		await physics_frame
		expect(grove._fall.visible==(s==0 or s==2),"Drifting leaves/petals active in wrong season")
		expect(grove._sculptures.visible==(s==3),"Snowmen visibility mismatch")
		for snowman in grove._sculptures.get_children():
			var p:Vector3=snowman.position
			expect(game.town.surface(p)==1 and grove.tree_clear(p,2.),"Snowman blocked at %s"%p)
			expect(game.clear_segment(p,p)==(s!=3),"Snowman collision mismatch at %s"%p)
			for stop in game.street.all:
				expect(p.distance_to(stop.pos())>3.,"Snowman parking conflict at %s"%p)
	grove.update_view(Vector3(0.,1.,2600.))
	expect(grove._fall._groups.is_empty(),"Orphan leaf groups after teleport")
	print("Tree forms ",n,". Orchard clearance ",orchard.size()*18," probes, nearby falling-leaf groups ",n_near,", errors ",failures)
	game.queue_free()
	await process_frame
	quit(1 if failures>0 else 0)
