extends RefCounted
## Survey X, -Z at a walkable threshold, angle towards the exterior door,
## local room orientation in the outdoor frame, height above the garden.
const SITES := {
	"鼎新图书馆": ["dingxin","二层开放学习区", -89.3,223.9,-90.,-90.,.285],
	"中心图书馆": ["central","二层求真书苑", -926.60,1045.23,-34.4,-124.4,5.5],
	"法学图书馆": ["law","阅览区", -589.73,951.09,80.,170.,4.2],
	"湖畔餐厅": ["hupan","C 区取餐岛", -93.15,894.37,169.7,79.7,.7],
	"莘子园餐厅": ["shenzi","二层就餐区", -235.92,846.88,-10.1,169.9,5.1],
	"敬信楼": ["jingxin","F 区第四阶梯教室", 114.97,822.02,-35.3,-35.3,1.],
	"李四光楼": ["lisiguang","104 教室", 180.6,480.14,-90.,-90.,.6],
	"逸夫教学楼": ["yifu","第五阶梯教室", -885.84,798.74,81.,81.,4.],
	"第三教学楼": ["third","213 教室", -930.34,1228.48,-33.5,146.5,4.1],
	"萃文教学楼": ["cuiwen","第五阶梯教室", -738.32,763.68,-9.,-9.,.65],
}

static func threshold(site:Array)->Vector2:
	return Vector2(site[2],site[3])

static func nearby(game)->String:
	var p:Vector3=game.avatar.position
	var point:=Vector2(p.x,-p.z)
	for title in SITES:
		var site:Array=SITES[title]
		var offset:=(point-threshold(site)).rotated(-deg_to_rad(site[4]))
		if absf(offset.x)>3.2 or offset.y< -2.1 or offset.y>2.4:continue
		var target:=Vector3(site[2],0.,-site[3])
		target.y=game.town.level(target)
		if absf(p.y-target.y)>.85:continue
		var ray:=PhysicsRayQueryParameters3D.create(p+Vector3.UP,target+Vector3.UP,1)
		if game.get_world_3d().direct_space_state.intersect_ray(ray).is_empty():return title
	return ""
