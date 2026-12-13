extends Decal
## Soft contact patch under tyres, soles and seats, including in open shade.
static var map:ImageTexture
func _init(width:float,depth:float,a:float):
	if map==null:
		var im=Image.create(96,96,false,Image.FORMAT_RGBA8)
		for x in 96:
			for z in 96:
				var r=Vector2(x-47.5,z-47.5).length()/47.5
				im.set_pixel(x,z,Color(.026,.025,.041,pow(maxf(0.,1.-r*r),2.86)))
		im.generate_mipmaps()
		map=ImageTexture.create_from_image(im)
	texture_albedo=map
	modulate.a=a
	size=Vector3(width,.55,depth)
	position.y=.012
	upper_fade=.9
	lower_fade=.65
	distance_fade_enabled=true
	distance_fade_begin=22.
	distance_fade_length=14.
