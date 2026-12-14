extends RefCounted
## Native campus X / -Z, in metres. Broken rows leave the two entrances clear.
## See references/botany20.md for the planting records and the location limits.
static func sites() -> Array[Vector2]:
	var list:Array[Vector2]=[]
	for j in 4:list.append(Vector2(-47.3+j*5.9,991.7-j*1.91))
	for j in 8:list.append(Vector2(-26.2+j*1.4,1010.+j*5.91))
	for j in range(2,8):list.append(Vector2(-21.25+j*1.4,1008.57+j*5.91))
	list.append_array([Vector2(-856.28,628.2),Vector2(-861.58,629.52),
		Vector2(-857.6,633.5),Vector2(-862.9,634.82),Vector2(-858.92,638.8)])
	return list
