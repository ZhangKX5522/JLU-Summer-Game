extends RefCounted
## Settings belong to the player. Builds and tests never write into the project.
const FILE := "user://presentation.cfg"
const NAMES := ["显示模式","渲染精度","垂直同步","主音量","背景音乐","鼠标灵敏度"]
const IDS := ["fullscreen","resolution","vsync","volume","music","sensitivity"]
const DEFAULTS := [0,2,1,10,1,3]
const LIMITS := [1,2,1,10,1,6]
const SCALES := [.70,.85,1.]
const SPEEDS := [.5,.65,.8,1.,1.2,1.5,2.]
var values:=DEFAULTS.duplicate()
var test:=OS.get_cmdline_user_args().has("--check")
var saved:=true

func read():
	var cfg:=ConfigFile.new()
	if test or cfg.load(FILE)!=OK:return
	for i in IDS.size():
		var value=cfg.get_value("settings",IDS[i],DEFAULTS[i])
		if value is int and value>=0 and value<=LIMITS[i]:
			values[i]=value

func save():
	if test:return
	var cfg:=ConfigFile.new()
	for i in IDS.size():
		cfg.set_value("settings",IDS[i],values[i])
	saved=cfg.save(FILE)==OK

func apply_to_window(win:Window):
	if not test:
		if values[0]!=0 and win.mode!=Window.MODE_FULLSCREEN:win.mode=Window.MODE_FULLSCREEN
		elif values[0]==0 and win.mode==Window.MODE_FULLSCREEN:win.mode=Window.MODE_WINDOWED
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if values[2] else DisplayServer.VSYNC_DISABLED)
	win.scaling_3d_scale=SCALES[values[1]]
	AudioServer.set_bus_volume_linear(0,values[3]*.1)

func apply_to_game(game):
	if game:
		game.look_speed=SPEEDS[values[5]]
		if game.audio:game.audio.music_enabled=bool(values[4])

func set_music(enabled:bool):
	values[4]=int(enabled)
	save()

func adjust(i:int,amount:int):
	if LIMITS[i]==1:values[i]=1-values[i]
	else:values[i]=clampi(values[i]+amount,0,LIMITS[i])
	save()

func label(i:int)->String:
	var value:int=values[i]
	match i:
		0:return ["窗口","全屏"][value]
		1:return ["流畅  70%","均衡  85%","原生  100%"][value]
		2,4:return ["关闭","开启"][value]
		3:return "%d%%"%(10*value)
		5:return "%.2f ×"%SPEEDS[value]
	return ""
