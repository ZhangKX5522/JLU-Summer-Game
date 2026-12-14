extends Node3D
## Decorative batches only. The district owns all building geometry and collision.
func _ready() -> void:
	var trim:=ShaderMaterial.new()
	trim.shader=preload("res://facade/trim.gdshader")
	for batch in [
		preload("res://facade/portico.res"),
		preload("res://facade/library.res"),
		preload("res://facade/jingxin.res"),
		preload("res://facade/west.res"),
		preload("res://facade/east.res"),
		preload("res://facade/central.res"),
		preload("res://facade/rixin.res"),
		preload("res://facade/yifu.res"),
		preload("res://facade/yifu_library.res"),
		preload("res://facade/lakeside.res"),
		preload("res://facade/tang.res")
	]:
		var model:=MeshInstance3D.new()
		model.mesh=batch
		model.position.y=preload("res://world/grade.gd").at(batch.get_aabb().get_center())
		model.name=batch.resource_path.get_file().get_basename()
		model.material_override=trim
		model.visibility_range_end=176.
		model.visibility_range_end_margin=42.
		model.visibility_range_fade_mode=GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		add_child(model)
		if model.name=="portico":
			# South entrance faces the lawn on the opposite side of the tower.
			var south:=model.duplicate() as MeshInstance3D
			south.name="SouthPortico"
			south.rotation.y=PI
			south.position.z=-426.
			add_child(south)
	build_banners()
	# Soft local spill from wall lanterns in the shade of each entrance.
	for pos in [Vector3(-4.18,4.32,-182.93),Vector3(4.18,4.32,-182.93),
			Vector3(-4.18,4.32,-243.07),Vector3(4.18,4.32,-243.07),
			Vector3(-89.15,3.96,-220.8),Vector3(-89.15,3.96,-227.),
			Vector3(113.18,2.63,-825.477),Vector3(118.85,2.63,-821.462)]:
		var halo:=OmniLight3D.new()
		halo.position=pos+Vector3.UP*preload("res://world/grade.gd").at(pos)
		halo.light_color=Color("ffc279")
		halo.light_energy=.81
		halo.omni_range=2.28
		halo.omni_attenuation=1.72
		halo.light_specular=.14
		halo.distance_fade_enabled=true
		halo.distance_fade_begin=46.
		halo.distance_fade_length=21.
		add_child(halo)
		lanterns.append(halo)

var lanterns:Array[OmniLight3D]=[]

func after_dark(darkness:float):
	for halo in lanterns:
		halo.light_energy=.38+3.2*darkness
		halo.omni_range=2.28+4.8*darkness

func build_banners() -> void:
	var fabric:=QuadMesh.new()
	fabric.size=Vector2(25.42,1.265)
	var ink:=ShaderMaterial.new()
	ink.shader=preload("res://facade/dingxin_banner.gdshader")
	ink.set_shader_parameter("lettering",preload("res://facade/dingxin_banner.png"))
	fabric.material=ink
	for face in [-1.,1.]:
		var banner:=MeshInstance3D.new()
		banner.mesh=fabric
		banner.rotation.y=0. if face>0. else PI
		banner.position=Vector3(0.,13.263,-213.+face*31.151)
		banner.position.y+=preload("res://world/grade.gd").at(banner.position)
		banner.visibility_range_end=0.
		add_child(banner)
