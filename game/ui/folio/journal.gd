extends RefCounted
## Independent from the album. Removing or renaming an exported PNG does not
## remove the prints in this book. No file paths are accepted from the index.
const Sites=preload("res://ui/folio/sites.gd")
const Mail=preload("res://ui/folio/letters.gd")
const FIRST_LETTER=24
var path:String
var pages:Dictionary={}
var active:=false
var stage:=0
var count:=0
var limited:=0
var failed:=false
var new_pages:Array=[]
var last_letter:=-1
var finale:=false
var missed:=false
var unread:=true
var _cache:Dictionary={}

func complete()->bool:
	return stage==Mail.LETTERS.size() and count==Sites.PLACES.size()

func setup(directory:String):
	path=directory.path_join("progress.json")
	pages.clear()
	_cache.clear()
	active=false
	unread=true
	clear_notice()
	for file in [path,path+".old"]:
		if not FileAccess.file_exists(file):continue
		var parser=JSON.new()
		if parser.parse(FileAccess.get_file_as_string(file))!=OK or not parser.data is Dictionary:continue
		var data=parser.data
		if not data.get("print") is Dictionary:continue
		for i in range(FIRST_LETTER+Mail.LETTERS.size()):
			var meta=data.print.get(str(i))
			if meta is String and meta.length()<72:pages[i]=meta
		active=data.get("active")==true
		unread=data.get("unread")==true
		if file!=path:
			# Recover without rotating a corrupt primary over the readable copy.
			DirAccess.copy_absolute(file,path)
		break
	_recount()

func _recount():
	count=0
	stage=0
	limited=0
	for i in Sites.PLACES.size():
		if pages.has(i):count+=1
	for i in Sites.EXTRAS.size():
		if pages.has(i+Sites.PLACES.size()):limited+=1
	while stage<Mail.LETTERS.size() and pages.has(FIRST_LETTER+stage):stage+=1
	if stage==Mail.LETTERS.size():active=false

func _picture(id:int)->String:
	return path.get_base_dir().path_join("print%02d.jpg"%id)

func texture(id:int)->Texture2D:
	if not pages.has(id):return null
	if not _cache.has(id):
		if not FileAccess.file_exists(_picture(id)):return null
		var img=Image.load_from_file(_picture(id))
		if not img:return null
		img.generate_mipmaps()
		_cache[id]=ImageTexture.create_from_image(img)
	return _cache[id]

func save()->bool:
	failed=true
	if DirAccess.make_dir_recursive_absolute(path.get_base_dir())!=OK:return false
	var f=FileAccess.open(path+".tmp",FileAccess.WRITE)
	if not f:return false
	f.store_string(JSON.stringify({"print":pages,"active":active,"unread":unread}))
	f.flush()
	var ok=f.get_error()==OK
	f.close()
	if not ok:return false
	if FileAccess.file_exists(path) and DirAccess.rename_absolute(path,path+".old")!=OK:return false
	if DirAccess.rename_absolute(path+".tmp",path)!=OK:
		if FileAccess.file_exists(path+".old"):DirAccess.rename_absolute(path+".old",path)
		return false
	failed=false
	return true

func clear_notice():
	new_pages.clear()
	last_letter=-1
	finale=false
	missed=false

func match_light(c)->bool:
	var d=Mail.LETTERS[stage]
	return d[5]==c.season and c.hour>=d[6] and c.hour<=d[7]

func alignment(game)->Vector3:
	var d=Mail.LETTERS[stage]
	var cam=game.cam
	var angle=rad_to_deg((-cam.global_basis.z).angle_to((d[3]-d[2]).normalized()))
	return Vector3(cam.position.distance_to(d[2])/d[8],maxf(angle/8.,absf(game.photo.roll)/7.),
		absf(log(game.photo.focal/Mail.mm(stage)))/.22)

func record(game,photo:Image,subjects:Array):
	var c=game.climate
	var ids=[]
	for i in subjects:
		if not pages.has(i):ids.append(i)
	for i in Sites.EXTRAS.size():
		var d=Sites.EXTRAS[i]
		if not d[0] in subjects or pages.has(i+20):continue
		if d[3]==c.season and (d[4]==-1 or d[4]==c.weather) and c.hour>=d[5] and c.hour<=d[6]:ids.append(i+20)
	var story=false
	if active and match_light(c):
		var delta=alignment(game)
		if delta[delta.max_axis_index()]<=1.:
			story=Mail.LETTERS[stage][1] in subjects
			missed=not story
	if story:ids.append(FIRST_LETTER+stage)
	if ids.is_empty():return
	var old_finish=complete()
	var thumb=photo.duplicate()
	var scale_factor=minf(1.,minf(1080./photo.get_width(),720./photo.get_height()))
	if scale_factor<1.:thumb.resize(roundi(photo.get_width()*scale_factor),roundi(photo.get_height()*scale_factor),Image.INTERPOLATE_LANCZOS)
	if DirAccess.make_dir_recursive_absolute(path.get_base_dir())!=OK:
		failed=true
		return
	var meta=Time.get_date_string_from_system().replace("-",".")+"    /    "+["春","夏","秋","冬"][c.season]+" · "+["晴","雨","雪"][c.weather]+"    "+Mail.hour(c.hour)
	for id in ids:
		if thumb.save_jpg(_picture(id),.93)!=OK:
			failed=true
			return
	for id in ids:pages[id]=meta
	var tracked=active
	var prior_unread=unread
	var n=stage
	_recount()
	if story:active=false
	unread=true
	if not save():
		for id in ids:pages.erase(id)
		active=tracked
		unread=prior_unread
		_recount()
		return
	if story:last_letter=n
	for id in ids:
		if id<FIRST_LETTER:new_pages.append(id)
	if not old_finish and complete():finale=true
