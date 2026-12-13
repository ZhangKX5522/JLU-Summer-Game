extends SceneTree
## Locked exterior views for inspecting changes without driving the player.
## Parameters are in the campus model's Blender XYZ coordinates (metres).
const SHOTS = {
	"willow":[76.7,412.,1.57,70.25,415.8,1.15,47.],
	"under":[67.45,418.89,1.13,70.25,415.8,.88,46.],
	"willowwest":[59.6,402.7,2.08,70.25,415.8,3.3,46.],
	"willoweast":[-78,394.4,1.52,-87,385.5,2.45,51.],
	"lawn":[86.,434.1,2.2,70.25,415.8,3.8,48.],
	"lawnover":[4.,471.,118.,2.,346.,1.34,53.],
	"shadows":[-92,388,1.26,-87,385.5,.64,42.],
	"pengwide":[-474.6,760,2.3,-449,762.6,4.48,49.],
	"pengside":[-472,772.1,2.45,-447.4,762.8,4.5,45.],
	"residence":[-293,287,3.9,-266,315,7.4,48.],
	"northvillage":[-235,264,2.1,-251,339,6.,49.],
	"bridgeside":[77.5,643.6,1.78,59.,643.4,1.44,47.],
	"bridgewater":[67.1,655.8,1.02,61.,643,1.2,44.],
	"bridgehigh":[81.,665.,33.,60.,637.,.25,45.],
	"wateredge":[66.5,637.1,1.48,60.8,633.6,.38,44.],
	"eastface":[-1390.647,1235.423,1.9,-1378.938,1227.744,1.41,47.],
	"mayaxis":[-1089.542,1038.094,2.0,-1067.797,1023.844,3.55,47.],
	"courtroad":[10,660,1.9,-23,678,1.65,51.],
	"courtwest":[-37.2,703,1.86,-39.6,723,1.62,53.],
	"courtwood":[-56,575,1.86,-82,582,1.4,54.],
	"courtnet":[-143,673,1.69,-121,661,2.5,47.],
	"courtbas":[-15,710,1.9,-46,723,2.45,51.],
	"jichu":[-341,293,2.1,-343,264,5.6,43.],
	"honghu":[-489,713,3.2,-459,709,4.9,42.],
	"pengcheng":[-470,763,2.05,-447.4,763.1,4.32,47.],
	"xiangyuan":[-423,825,2.05,-417.4,794.6,4.9,43.],
	"rise":[-145,497,1.85,-145,385,2.26,53.],
	"downhill":[-145.2,412,2.,-143,533,2.1,52.],
	"beiyuan":[-290,263,2.13,-266,307,6.72,50.],
	"hillgate":[12.1,66.2,1.84,4,162,21,48.],
	"dingnan":[-8.1,356,2.1,0,220,19,52.],
	"river":[59,621,2.16,61,647,1.4,47.],
	"cascade":[62.3,641.91,2.09,60.55,632,.35,50.],
	"upstream":[69,636.3,1.99,59.38,633.7,.57,48.],
	"eastgate":[-1404.867,1244.736,3.6,-1378.938,1227.744,2.7,51.],
	"eaststone":[-1385.398,1237.955,2,-1378.938,1227.744,1.76,50.],
	"eastcol":[-1330.427,1195.953,1.7,-1277.734,1161.422,5.9,42.],
	"mayjet":[-1084.322,1044.238,2,-1067.797,1023.844,3,45.],
	"maypool":[-1057.931,1038.899,2.2,-1067.797,1023.844,3,48.],
	"lisientry":[156.9,471.3,2.34,178,483,9.03,47.],
	"lisititle":[170.4,502.18,1.85,178.8,490.6,9.45,58.],
	"lihall":[169.66,494.55,2.23,178.8,482.68,8.02,60.],
	"lisifront":[158,492.52,2.36,179,474,9.51,45.],
	"lisigold":[161.8,485.9,2.3,178,482.2,8.7,54.],
	"landing":[47,642,1.74,66,644.8,1.13,53.],
	"banks":[68,642,2.04,50,647.32,1.26,52.],
	"terrace":[-435.44,900.4,2.2,-446,943.95,11.07,50.],
	"lisiportal":[171.2,485.9,2.2,178,478,7.8,62.],
	"lisimain":[156,457,2.1,178,461,7.51,45.],
	"southbank":[98.8,766.9,1.76,110,761.2,1.31,52.],
	"stone":[52,787.6,1.86,66,778.33,1.21,53.],
	"gymplaza":[-438,894.41,3.41,-446,943.58,10.21,41.],
	"lisiguang":[122,455,5.4,185,458,8,38.],
	"lisicorner":[145,511,2.3,181,462,7.8,39.],
	"gymangle":[-489,901.4,5.02,-443,944.8,9.61,35.],
	"gymdoor":[-455.7,891.2,3.3,-449.4,930,10.3,42.],
	"hupandoor":[-89.08,916.59,2.24,-93.47,890.6,7.73,43.],
	"teaching":[-982.85,1141.4,8.78,-958,1185,10,47.],
	"court":[-965.92,1169.32,2.11,-957.12,1186,6.84,45.],
	"trail":[119.9,625,1.74,101.,628.9,1.34,52.],
	"walk":[125.,574.96,1.72,108.,567.96,1.33,51.],
	"greenway":[138,601.8,1.73,135.,615.02,1.15,55.],
	"gardenpath":[-559.2,630.3,1.75,-565.39,623.8,2.47,55.],
	"pool":[67.8,664.75,1.18,68.,649.,1.57,46.],
	"cuiwenfront":[-739.04,723.69,4.2,-773,760,9,47.],
	"northroad":[-842.2,584.2,3.43,-826.82,596.72,4.14,52.],
	"labwide":[-837,738,4,-879,713,12.2,42.],
	"cuiwenwide":[-730.7,708.8,5,-762,761.9,8,54.],
	"pavilion":[105,631,1.86,95,649,3.7,44.],
	"dining":[-19,873,2.12,-44,854,6.19,44.],
	"hupanwest":[-17,899,2.65,-45,853,6.75,41.],
	"gymfront":[-444,898,2.25,-446,933,8.5,50.],
	"third":[-987,1146,4,-958.6,1187,10,43.],
	"thirdentry":[-971.2,1166.4,2.1,-958,1186,5.2,42.],
	"lab":[-849,742,4.1,-877,714,11.1,49.],
	"passage":[-857,734,3.2,-878,715,10,52.],
	"cove":[68,643.9,1.8,60,651,1.54,49.],
	"bridge":[86,721,3.8,75,651,2.56,31.],
	"cuiwen":[-739.53,714.46,5,-767.01,758.3,8,41.],
	"lecture":[-833.98,846.87,13,-790.59,807.6,6,41.],
	"chenyuan":[-542.38,643.17,1.68,-544.41,630.33,1.8,42.],
	"garden":[-583.59,657.8,1.7,-585.94,642.99,1.7,43.],
	"colonnade":[-490,900,3.9,-446,957,9.3,36.],
	"meander":[52,571.5,1.72,83,567.8,1.48,52.],
	"lakewest":[137,591,1.83,139,610,1.3,55.],
	"eaves":[-469,911,1.88,-445,930,10,46.],
	"northgate":[-841.6,584.9,2.2, -821.3,593.4,4.7, 44.],
	"northavenue":[-848,587,8.6, -823,596,4.6, 45.],
	"foreign":[-859,755,5.4, -816,697,11.3, 38.],
	"arches":[-836,724,2.2, -818,699,9.5, 46.],
	"jingxin":[110,805,2.1, 116.5,823.5,5.85, 48.],
	"jingxinwide":[90,782,10, 133,841,10, 44.],
	"yifu":[-851.6,791.17,2.2, -888.81,799.21,6.4, 39.],
	"yifusteps":[-868.06,795.93,2., -888.81,799.21,4.95, 42.],
	"hupan":[-90,916,2.1, -94,887,5.6, 44.],
	"hupanwide":[-23,935,28, -97,865,4.8, 43.],
	"gym":[-410,899,2.45, -441,937,10, 50.],
	"gymwide":[-352,855,45, -447,956,9.6, 41.],
	"gymrear":[-467,1022,4., -448,993,5., 43.],
	"northlake":[56,620,1.89, 86,627,1.32, 53.],
	"northshore":[89,568,1.86, 122,568,1.71, 56.],
	"northover":[79,520,100, 84,602,0, 47.],
	"canopy":[74,638,2., 95,649,3.45, 48.],
	"across":[72,775,2., 95,646,3., 24.],
	"southlake":[45,786,1.87, 71,762,1.67, 55.],
	"both":[192,773,160, 72,659,2, 53.],
}
func _initialize():
	run.call_deferred()
func run():
	var args=OS.get_cmdline_user_args()
	var stage="before" if "--before" in args else "after"
	var output=ProjectSettings.globalize_path("res://../qa/landmarks/"+stage+"/")
	DirAccess.make_dir_recursive_absolute(output)
	var g=load("res://campus.tscn").instantiate()
	root.add_child(g)
	for i in 22:await process_frame
	if not g.ready_to_play:
		quit(1)
		return
	g.set_physics_process(false)
	g.hero.visible=false
	g.hud.visible=false
	var cam=g.cam
	print("Views ",root.size)
	for label in SHOTS:
		if args.size()>int("--before" in args)+int("--measure" in args) and not args.has(label):continue
		var a=SHOTS[label]
		cam.position=Vector3(a[0],a[2],-a[1])
		var target=Vector3(a[3],a[5],-a[4])
		cam.position.y+=g.town.Grade.at(cam.position)
		target.y+=g.town.Grade.at(target)
		cam.look_at(target)
		cam.fov=a[6]
		g.trees.update_view(cam.position)
		g.town.meadow.follow(cam.position)
		g.extras.update_local(.04,cam.position,g.town)
		for i in 22:await process_frame
		var t=Time.get_ticks_usec()
		var n=60 if "--measure" in args else 6
		for i in n: await process_frame
		print(label," ",snappedf(n*1000000./(Time.get_ticks_usec()-t),.1)," FPS ",Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)," prim")
		await RenderingServer.frame_post_draw
		if root.get_texture().get_image().save_png(output+label+".png")!=OK:
			quit(2)
			return
	g.queue_free()
	await create_timer(.45).timeout
	quit()
