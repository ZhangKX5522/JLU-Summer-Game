extends SceneTree

func _initialize() -> void:
	for designation in ["cuts", "stone"]:
		var source:=Image.load_from_file(ProjectSettings.globalize_path("res://"+designation+".png"))
		source.generate_mipmaps()
		var tex:=ImageTexture.create_from_image(source)
		ResourceSaver.save(tex,"res://heritage/"+designation+".res",ResourceSaver.FLAG_COMPRESS)
	var f:=FileAccess.open("res://mesh.bin",FileAccess.READ)
	for group in ["north","east"]:
		var mesh:=ArrayMesh.new()
		var pos:=PackedVector3Array()
		var nor:=PackedVector3Array()
		var tags:=PackedVector2Array()
		var indices:=PackedInt32Array()
		var lod:=PackedInt32Array()
		for k in (2 if group=="north" else 4):
			var n:=f.get_32()
			var count:=f.get_32()
			var start:=pos.size()
			var local:=f.get_buffer(n*12).to_vector3_array()
			pos.append_array(local)
			nor.append_array(f.get_buffer(n*12).to_vector3_array())
			f.get_buffer(n*8)
			var idx:=f.get_buffer(count*4).to_int32_array()
			for i in n:
				tags.append(Vector2(float(k), 1.0 if group=="east" else 0.0))
			for q in idx:
				indices.append(q+start)
				if k>0:
					lod.append(q+start)
			if k==0:
				var lo:=0
				var hi:=0
				var ltop:=0
				var rtop:=0
				for i in n:
					var p:=local[i]
					if p.x+p.y<local[lo].x+local[lo].y:lo=i
					if p.x+p.y>local[rtop].x+local[rtop].y:rtop=i
					if p.x-p.y<local[ltop].x-local[ltop].y:ltop=i
					if p.x-p.y>local[hi].x-local[hi].y:hi=i
				lod.append_array(PackedInt32Array([lo,ltop,hi,hi,ltop,rtop]))
		var arr:=[]
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX]=pos
		arr[Mesh.ARRAY_NORMAL]=nor
		arr[Mesh.ARRAY_TEX_UV]=tags
		arr[Mesh.ARRAY_INDEX]=indices
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr,[],{.019:lod})
		print("Baked ",group," ",indices.size()/3," near ",lod.size()/3," far")
		ResourceSaver.save(mesh,"res://heritage/"+group+".res",ResourceSaver.FLAG_COMPRESS)
	quit()
