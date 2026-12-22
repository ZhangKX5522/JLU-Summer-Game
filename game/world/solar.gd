extends RefCounted
const NORTH := Vector3(.257,0.,.9664)
const EAST := Vector3(-.9664,0.,.257)
const LATITUDE := deg_to_rad(43.83)
const DECLINATIONS := Vector4(14.,21.,-8.,-22.)

static func direction(hours:float, blend:Vector4)->Vector3:
	var ha:float=(hours-11.65)*PI/12.
	var dec:=deg_to_rad(blend.dot(DECLINATIONS))
	var north:=cos(LATITUDE)*sin(dec)-sin(LATITUDE)*cos(dec)*cos(ha)
	var vertical:=sin(LATITUDE)*sin(dec)+cos(LATITUDE)*cos(dec)*cos(ha)
	return (NORTH*north-EAST*(sin(ha)*cos(dec))+Vector3.UP*vertical).normalized()
