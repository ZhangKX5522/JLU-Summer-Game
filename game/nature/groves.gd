extends Node3D
## Campus trees. Sector-level broadphase, then per-tree LOD selection.
## Lightly animated close foliage, shared crowns, crossed proxies at distance.
const TREE_BANK := preload("res://nature/grove.res")
const LEAVES := preload("res://nature/spray.png")
const WOOD := preload("res://nature/trunk.jpg")
const CANOPY := preload("res://nature/canopy.gdshader")

# Geometry kind and botanical behaviour are independent. New saplings share
# two existing crowns, while both gate pines and flowering trees have their
# own needles, shoots, autumn timing and scattering profiles.
enum Form { ASH, ELM, POPLAR, MAPLE, PLUM, WILLOW, FRUIT, PINE }
const EDGE := 80.0
# Bands are shared with both the main and shadow shader passes.
# Stream ahead by more than the maximum motion between CPU refreshes.
const BANDS := Vector4(24.,43.,87.,126.)
const VISIBILITY := 456.
const UPDATE_STEP := 3.5
const MARGIN := UPDATE_STEP + .75

class Specimen:
	var t: Transform3D
	var hue: Color
	var kind: int
	var form: int
	var lod_mask: int = 0
	var radius: float

class Sector:
	var origin: Vector3
	var trees: Array[Specimen] = []
	var batches := {}
	var members := {}
	var falling := []
	var active := false

var _library: Array
var _sectors: Dictionary = {}
var _material: ShaderMaterial
var _last := Vector3.INF
var _last_zoom:=1.
var _sculptures := preload("res://nature/snowmen.gd").new()
var _fall := preload("res://nature/leaves.gd").new()

func set_climate(season:Vector4,_air:Vector4) -> void:
	if _sculptures:_sculptures.set_winter(season.w)
	_fall.visible=season.x+season.z>.002

func _plant(p:Vector3,size:Vector3,angle:float,kind:int,form:int,avenue:int=0):
	var key:=_key(p)
	if not _sectors.has(key):
		var s:=Sector.new()
		s.origin=Vector3((key.x+.5)*EDGE,0,(key.y+.5)*EDGE)
		_sectors[key]=s
	var sector:Sector=_sectors[key]
	var item:=Specimen.new()
	item.kind=kind
	item.form=form
	item.t=Transform3D(Basis(Vector3.UP,angle)*Basis.from_scale(size),p)
	var bias:=sin(angle*12.+p.z*.307)
	# Store the form ID in the upper bits of the per-instance red gain.
	item.hue=Color(2.*form+.981+.192*bias,.96+.106*bias,.963-.134*bias,sin(p.x-p.z)*1.75)
	# Encode local avenue treatment in the unused integral part of blue.
	# The same tree, phase and growth direction feed every detail level.
	item.hue.b+=2.*avenue
	item.radius=clampf(.184*maxf(size.x,size.z),.115,.306)
	sector.trees.append(item)

func _key(p: Vector3) -> Vector2i:
	return Vector2i(floori(p.x/EDGE), floori(p.z/EDGE))

func _ready() -> void:
	add_child(preload("res://nature/garden.gd").new())
	_library = TREE_BANK.get_meta("templates")
	_material = ShaderMaterial.new()
	_material.shader = CANOPY
	_material.set_shader_parameter("bands",BANDS)
	_material.set_shader_parameter("leaf_atlas",LEAVES)
	_material.set_shader_parameter("branches",preload("res://nature/branches.res"))
	_material.set_shader_parameter("trunk_image",WOOD)
	var host := get_parent()
	var town = host.get("town") if "town" in host else null
	if town != null and not town.has_method("rise"):town = null
	var data: PackedFloat32Array = TREE_BANK.get_meta("sites")
	var avenues:PackedByteArray=TREE_BANK.get_meta("avenues26",PackedByteArray())
	if avenues.is_empty():avenues.resize(data.size()/8)
	for j in range(0,data.size(),8):
		var p := Vector3(data[j],data[j+1],data[j+2])
		if town != null:p.y += town.rise(p)
		var kind:=int(data[j+7])
		var form:=kind
		if kind in [Form.ASH,Form.ELM,Form.MAPLE]:
			if p.x>-851. and p.x< -799. and p.z< -580. and p.z> -621.:
				form=Form.PINE
			elif p.x> -264. and p.x< -239. and p.z< -958. and p.z> -990. and data[j+4]<1.:
				form=Form.FRUIT
		_plant(p,Vector3(data[j+3],data[j+4],data[j+5]),data[j+6],kind,form,avenues[j>>3])
	add_child(_fall)
	if town and town.has_method("level"):
		for site in preload("res://nature/orchard.gd").sites():
			var p:=Vector3(site.x,0.,-site.y)
			p.y=town.level(p)-.014
			var size:=Vector3(.404+.047*cos(p.x),.411+.043*sin(p.z),.412+.02*sin(p.x))
			_plant(p,size,p.x*2.39,int(absf(p.z))%2,Form.FRUIT)
		_sculptures.town=town
		add_child(_sculptures)
	else:
		_sculptures.free()
		_sculptures=null
	# A single static shape owner per sector avoids one physics node per tree.
	# Keep tree colliders active when turning or crossing a sector boundary.
	var trunks: Array[CylinderShape3D] = []
	for j in 11:
		var cylinder := CylinderShape3D.new()
		cylinder.radius = .11 + j*.02
		cylinder.height = 3.75
		trunks.append(cylinder)
	for sector: Sector in _sectors.values():
		var body := StaticBody3D.new()
		body.collision_layer = 1
		body.collision_mask = 0
		body.name = "SpecimenTrunks"
		body.position = sector.origin
		add_child(body)
		for tree: Specimen in sector.trees:
			var owner_id := body.create_shape_owner(body)
			body.shape_owner_set_transform(owner_id,Transform3D(Basis.IDENTITY,tree.t.origin-sector.origin+Vector3.UP*1.77))
			body.shape_owner_add_shape(owner_id,trunks[roundi((tree.radius-.11)*50.)])

## Radius is clearance from the outside edge of the nearest trunk.
func tree_clear(p: Vector3, radius: float) -> bool:
	var a := _key(p-Vector3.ONE*(radius+.33))
	var b := _key(p+Vector3.ONE*(radius+.33))
	for x in range(a.x,b.x+1):
		for z in range(a.y,b.y+1):
			var sector := _sectors.get(Vector2i(x,z)) as Sector
			if sector == null: continue
			for tree: Specimen in sector.trees:
				var d := tree.t.origin-p
				if d.x*d.x + d.z*d.z < (tree.radius+radius+.011)**2:
					return false
	return true

func _rebuild(s: Sector) -> void:
	var sets := {}
	var nearby := []
	for item in s.trees:
		if not item.lod_mask:continue
		if item.lod_mask&1 and item.form!=Form.PINE:
			nearby.append(item)
		for level in 3:
			if (item.lod_mask & (1 << level)) == 0:continue
			var ix := item.kind*3+level
			if not sets.has(ix): sets[ix] = []
			sets[ix].append(item)
	if nearby!=s.falling:
		s.falling=nearby
		_fall.update_sector(s.origin,nearby)
	for id: int in s.batches.keys():
		if not sets.has(id):
			var old := s.batches[id] as MultiMeshInstance3D
			old.queue_free()
			s.batches.erase(id)
	for id: int in sets:
		if s.members.get(id)==sets[id]:continue
		var batch := s.batches.get(id) as MultiMeshInstance3D
		if not batch:
			batch = MultiMeshInstance3D.new()
			batch.position = s.origin
			var mm := MultiMesh.new()
			mm.mesh = _library[id]
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.use_custom_data = true
			batch.multimesh = mm
			batch.material_override = _material
			batch.extra_cull_margin = 3.65 # leader lean, tall crown sway and gusts
			if id%3 == 2:batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(batch)
			s.batches[id] = batch
		var model := batch.multimesh
		var set_size: int = sets[id].size()
		# Reuse the high-water allocation across boundary crossings.
		if set_size>model.instance_count:model.instance_count=mini(s.trees.size(),set_size+4)
		model.visible_instance_count=set_size
		for j in set_size:
			var tree: Specimen = sets[id][j]
			var transform_local := tree.t
			transform_local.origin -= s.origin
			model.set_instance_transform(j,transform_local)
			# Preserve seed and level in the same float. A phase is shared
			# by both levels to keep movement coherent during the crossfade.
			var variation := tree.hue
			variation.a += 2. + (id % 3) * 4.
			model.set_instance_custom_data(j,variation)
	s.members=sets

func update_view(eye: Vector3) -> void:
	if not is_node_ready():return
	# The shader follows every frame even while the streaming grid stays put.
	_material.set_shader_parameter("lod_eye",eye)
	var cam:=get_viewport().get_camera_3d()
	# Long lenses resolve more than the walking camera. Advance the loading
	# bands with a small guard region; the shader blends continuously.
	var zoom:=1. if not cam else 1.+.63*(1.-smoothstep(8.,41.,cam.fov))
	_material.set_shader_parameter("bands",BANDS*zoom)
	if eye.distance_squared_to(_last)<UPDATE_STEP*UPDATE_STEP and absf(zoom-_last_zoom)<.015:return
	_last_zoom=zoom
	var range_limit:=BANDS*zoom
	var guard:=MARGIN+2.1
	_last = eye
	for sector: Sector in _sectors.values():
		var off := eye-sector.origin
		if off.x*off.x+off.z*off.z > (VISIBILITY+64.)**2:
			if sector.active:
				for batch: MultiMeshInstance3D in sector.batches.values():batch.queue_free()
				sector.batches.clear()
				sector.members.clear()
				sector.falling=[]
				_fall.update_sector(sector.origin,[])
				for tree: Specimen in sector.trees:tree.lod_mask=0
				sector.active = false
			continue
		sector.active = true
		var dirty := false
		for tree: Specimen in sector.trees:
			var delta := eye-tree.t.origin
			var d2 := delta.x*delta.x+delta.z*delta.z
			var next := 0
			if d2 <= (range_limit.y+guard)**2:next |= 1
			if d2 >= (range_limit.x-guard)**2 and d2 <= (range_limit.w+guard)**2:next |= 2
			if d2 >= (range_limit.z-guard)**2 and d2 <= (VISIBILITY+MARGIN)**2:next |= 4
			if next!=tree.lod_mask:
				tree.lod_mask = next
				dirty = true
		if dirty:_rebuild(sector)
