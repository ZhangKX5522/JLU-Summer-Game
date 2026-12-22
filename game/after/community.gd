extends Node3D
## One shared campus ledger. Item identity survives switching pages and
## scenes. A commission is paid only when it is removed from this ledger.
const Book=preload("res://after/contacts.gd")
const People=Book.PEOPLE
const Places=preload("res://ui/folio/sites.gd")
const Cast=preload("res://after/stage_cast.gd")
const START=Vector2(8.35,111.85)
const LEADS=["失主的姓","领物地点","卡片上的字"]
const Visitor=preload("res://actor/visitor.gd")
const CLUB={"photo":"校报社","tape":"广播站"}
const BRIEF=["早班已开，校邮站和修理社都在接单。","午间换书，带上旧零件到市集换点路费。","晚间采访开始了。借录音机前，记得到广播站登记。","夜路请开慢些，值勤组仍在巡查。"]
var s
var world
var site:=""
var d:Dictionary
var points:Array[Vector3]=[]
var stalls:Dictionary={}
var parcel:Node3D
var near:=-1
var clock:=0.
var refresh:=0.

static func initial()->Dictionary:
	return {"focus":false,"job":-1,"step":"","carrier":"","held_fee":0,"taken":false,
		"started":0.,"photo":"","credit":1,"bonds":{},"receipts":{},"shifts":{},"calls":{},
		"completed":0,"earned":0,"kits":0,"drinks":0,"locker":0,"locker_at":-1,
		"bulletin":"","period":-1,"energy":100.,"tired":false,"choice":-1,"clips":[],
		"club":"","signed":0}

static func valid(v:Dictionary)->bool:
	var schema:=initial()
	for key in schema:
		if typeof(v.get(key))!=typeof(schema[key]):return false
	for key in ["started","energy"]:
		if not is_finite(v[key]):return false
	for key in ["job","locker_at"]:
		if v[key]<-1 or v[key]>=People.size():return false
	for key in ["bonds","receipts","shifts","calls"]:
		for id in v[key]:
			if not id is int or id<0 or id>=People.size() or not v[key][id] is int or v[key][id]<0:return false
	if v.energy<0 or v.energy>100 or v.credit<0 or v.credit>5 or v.held_fee not in [0,15]:return false
	if v.kits<0 or v.kits>3 or v.drinks<0 or v.drinks>3 or v.locker<0 or v.locker>6:return false
	if (v.locker_at<0)!=(v.locker==0) or v.choice not in [-1,0,1,2] or v.clips.size()>8:return false
	if v.locker>0 and v.locker_at not in Book.STORE:return false
	if (v.step=="confirm")!=(v.choice>=0):return false
	if v.taken and v.held_fee!=0:return false
	if (v.step=="print")!=(v.photo!=""):return false
	if v.completed<0 or v.earned<0 or v.started<0.:return false
	if v.signed<0 or (v.club=="")!=(v.signed==0):return false
	if v.club!="" and (not CLUB.has(v.club) or v.receipts.size()<3):return false
	for text in v.clips:
		if not text is String:return false
	if v.job<0:return v.step=="" and v.carrier=="" and not v.taken and v.held_fee==0
	var kind:String=People[v.job].kind
	if kind!="tape" and (v.held_fee>0 or v.taken):return false
	if kind=="box":return v.step=="ship" and (v.carrier=="hand" or v.carrier.begins_with("assist-") or v.carrier.begins_with("cart-"))
	if v.carrier!="":return false
	return v.step in {"tape":["interview","return"],"fix":["repair","parts"],"photo":["shoot","print"],"letter":["meet","confirm"]}[kind]

func _ready():
	d=s.d.community
	if site=="":
		for i in People.size():
			var p:=Book.stand(i)
			p.y=world.town.level(p)
			points.append(p)
		world.extras.visibility_changed.connect(_visible_people)
		world.hero.visibility_changed.connect(_visible_people)
		if d.carrier not in ["","hand"] and world.trip:
			var fleet=world.trip.fleet
			if not fleet.position_of(d.carrier).is_finite() or s.loads(d.carrier)>fleet.capacity(d.carrier):
				_reset()
				s.post("校邮站  ·  原货位不可用，包裹已退回，可重新领取。")
	step(0.)

func _visible_people():
	for node in stalls.values():node.cast.parent.visible=world.extras.visible
	if parcel:parcel.visible=d.carrier=="hand" and world.hero.visible

func _bulletin(text:String):
	d.bulletin=text
	d.clips.push_front(text)
	if d.clips.size()>8:d.clips.pop_back()
	s.post("校园之声  ·  "+text)

func _clock():
	var t:float=s.d.minute
	var phase:int=0 if t<660. and t>=360. else 1 if t>=660. and t<1020. else 2 if t>=1020. and t<1200. else 3
	var stamp:int=s.d.day*4+phase
	if stamp!=d.period:
		if d.period<0:d.bulletin=BRIEF[phase]
		elif d.focus:_bulletin(BRIEF[phase])
		else:d.bulletin=BRIEF[phase]
		d.period=stamp
		s.changed()

func step(dt:float):
	clock+=dt
	_clock()
	if site=="":
		refresh-=dt
		if refresh<=0. or dt==0. or world.avatar.position.distance_squared_to(_scan_pos)>16.:
			refresh=.25
			_refresh()
		for node in stalls.values():node.step(dt,clock,s.wet())
	if d.carrier=="hand":
		if not parcel:
			parcel=load("res://after/kiosk.gd").package()
			add_child(parcel)
		parcel.visible=site!="" or world.hero.visible
		if site=="":
			if parcel.visible:parcel.transform=Cast.carry(world.hero)
		else:parcel.transform=world.cam.transform*Transform3D(Basis(Vector3.UP,.32),Vector3(.235,-.465,-.54))
	elif parcel:parcel.hide()

var _scan_pos:=Vector3.INF
func _refresh():
	_scan_pos=world.avatar.position
	for i in points.size():
		var far:=points[i].distance_squared_to(_scan_pos)
		if stalls.has(i):
			if far>10000.:
				stalls[i].queue_free()
				stalls.erase(i)
		elif far<6400.:
			var stand=load("res://after/kiosk.gd").new()
			stand.c=self
			stand.id=i
			stand.position=points[i]
			stand.basis=Book.side(i)
			add_child(stand)
			stalls[i]=stand

func witness(p:Vector3)->String:
	if site!="":return ""
	for id in stalls:
		var staff=stalls[id]
		var at:Vector3=staff.to_global(staff.foot)
		if at.distance_squared_to(p)>64.:continue
		if at.distance_to(p)>3. and staff.global_basis.z.dot(at.direction_to(p))<.12:continue
		var ray:=PhysicsRayQueryParameters3D.create(at+Vector3.UP*1.55,p+Vector3.UP*1.23,1)
		if get_world_3d().direct_space_state.intersect_ray(ray).is_empty():return "contact_"+str(id)
	return ""

func bond(id:int)->int:
	return d.bonds.get(id,0)

func trust(id:int,amount:=1):
	d.bonds[id]=clampi(bond(id)+amount,0,5)
	s.changed()

func nearby(kind:="",skip_paid:=false)->int:
	var where:=Vector2(world.avatar.position.x,-world.avatar.position.z) if site=="" else Vector2(s.d.outside)
	var best:=INF
	var index:=-1
	for i in People.size():
		if kind=="shop" and i not in Book.STORE:continue
		if kind=="known" and not d.bonds.has(i):continue
		if kind not in ["","shop","known"] and kind!=People[i].kind:continue
		if skip_paid and d.receipts.get(i,0)==s.d.day:continue
		var distance:float=where.distance_squared_to(People[i].at)
		if distance<best:
			best=distance
			index=i
	return index

func _pin(title:String,dest:Vector2):
	if s.d.race!="":
		s.say("请先结束清湖计时")
		return
	s.d.target=dest
	s.d.destination=title
	s.changed()

func mark(id:int):
	if id>=0:_pin(Book.tag(id),People[id].at)

func focus():
	d.focus=true
	s.d.dispatch.focus=false
	s.changed()

func track():
	if s.d.race!="":
		s.say("计时结束后再跟踪校园委托")
		return
	focus()
	if d.job<0:
		var next:=nearby("",true)
		if next<0:s.say("今天的委托都完成了，明天再来吧")
		else:mark(next)
		return
	var row:Dictionary=People[d.job]
	match d.step:
		"shoot":
			var subject=Places.PLACES[row.to]
			_pin(subject[1]+" · 推荐机位",Book.VIEWS[row.to])
		"meet","interview","ship","repair":
			if d.step=="repair" and (d.kits>0 or bond(d.job)>=2):mark(d.job)
			else:mark(row.to)
		_:mark(d.job)

func goal()->String:
	if d.job<0:
		if d.completed>0:return "完成 %d 份委托  ·  Tab 查看校园圈"%d.completed
		return "走近同学接委托  ·  Tab 看校园圈"
	var row:Dictionary=People[d.job]
	match d.step:
		"ship":
			if d.carrier=="hand":return "手持"+row.title+"  ·  送往"+People[row.to].place
			return "车上有"+row.title+"  ·  到"+People[row.to].place+"卸货"
		"shoot":return preload("res://ui/bindings.gd").label("photo")+" 拍摄"+Places.PLACES[row.to][1]+"  ·  保存照片"
		"print":return "照片已入选  ·  手机投稿或交给"+row.person
		"repair":return "找"+Book.tag(row.to)+"取件，或自备零件"
		"parts":return "回"+row.place+"修好"+row.title
		"interview":return "采访"+Book.tag(row.to)+"  ·  选择话题"
		"return":return "找"+Book.tag(d.job)+"交还录音机"
		"meet":return "到"+People[row.to].place+"询问"+row.title
		"confirm":return "回访"+row.person+"  ·  核对"+LEADS[d.choice]
	return row.title

func passerby()->bool:
	if site!="" or not world.extras.visible or s.d.race!="" or s.alert_level()>0:return false
	var at:Vector3=world.extras.nearest[Visitor.WALK]
	if not at.is_finite() or world.extras.activity[Visitor.WALK]<.68:return false
	var delta:Vector3=at-world.avatar.position
	return delta.dot(-world.cam.global_basis.z)>.1 and s.close_to(at,2.65,1.4)

func join(kind:String):
	if d.receipts.size()<3:
		s.say("再完成 %d 个不同地点的委托就能加入编辑部"%(3-d.receipts.size()))
		return
	if d.signed==s.d.day or d.club==kind:
		s.say("你已加入"+CLUB[d.club]+"，每天可换一次编辑部")
		return
	d.club=kind
	d.signed=s.d.day
	_bulletin("欢迎加入"+CLUB[kind]+"！"+Book.JOB[kind]+"每单多得 6 币，已标记接单点。")
	var id:=nearby(kind,true)
	mark(id if id>=0 else nearby(kind))
	s.changed()

func departing()->bool:
	if site!="" or not world.near or d.carrier in ["","hand"] or s.carrying():return false
	return world.near.bike_id==d.carrier and world.avatar.position.distance_to(points[People[d.job].to])>15.

func context():
	near=-1
	if site!="":return
	for i in stalls:
		if s.close_to(points[i],2.85,1.1):
			near=i
			break
	var id:int=near
	var job:int=d.job
	var fleet=world.trip.fleet if world.trip else null
	if fleet and world.near and not world.near.kind=="bike":
		var carrier:String=fleet.nearby()
		if carrier!="" and d.carrier=="hand" and s.loads(carrier)<fleet.capacity(carrier):
			s.option("life_load","装车 · "+People[job].title)
		elif carrier!="" and d.carrier==carrier and not s.carrying():
			s.option("life_unload","卸下 · "+People[job].title)
	if id<0:return
	var row:Dictionary=People[id]
	if job>=0:
		var task:Dictionary=People[job]
		if id==job:
			match d.step:
				"print":s.option("life_print","把照片交给"+row.person)
				"repair","parts":
					if d.step=="parts":s.option("life_parts","装好替换件")
					elif d.kits>0:s.option("life_fix","用随身零件修好")
					if d.step=="repair" and bond(id)>=2:s.option("life_friend","请熟人搭手维修")
					if d.step=="repair":s.option("life_buyfix","现场买零件 · 9 币")
				"return":s.option("life_finish","交还录音机并送审")
				"confirm":
					for k in 3:s.option("life_answer"+str(k),"核对 · "+LEADS[k])
			if d.taken:s.option("life_register","补办录音机借用")
		if id==task.to:
			match d.step:
				"ship":
					if d.carrier=="hand":s.option("life_finish","交给"+row.person+" · "+task.title)
					else:s.option("life_locate","定位包裹所在车辆")
				"repair":s.option("life_collect","领取免费替换件")
				"meet":s.option("life_clue","打听"+task.title)
				"interview":
					s.option("life_story","录下校园往事")
					s.option("life_tip","录一条生活建议")
	if job<0 and d.receipts.get(id,0)!=s.d.day:
		if row.kind=="tape":
			s.option("life_start","专访 · "+row.title+(" · 免押" if bond(id)>=2 or d.credit>=3 else " · 押 15"))
			s.option("life_take","不登记，直接拿录音机")
		else:s.option("life_start",Book.JOB[row.kind]+" · "+row.title)
	s.option("life_talk","与"+row.person+"聊聊")
	if d.shifts.get(id,0)!=s.d.day:s.option("life_shift","帮忙值班 5 分钟")
	if id in Book.STORE:
		s.option("life_shop","市集 · 买卖与寄存")
		s.option("life_armory","装备工坊 · 武器与补给")
	if job>=0:s.option("life_follow","继续跟踪 · "+People[job].title)
	if job==id and row.kind=="tape":s.option("life_giveback","还设备并退出采访")

func _cost(amount:int)->bool:
	if s.d.cash<amount:
		s.say("余额不足  ·  可帮忙值班，或找人免费取件")
		return false
	s.d.cash-=amount
	return true

func shift(id:int)->bool:
	if d.shifts.get(id,0)==s.d.day or s.alert_level()>0 or s.d.chase!="" or s.d.race!="":
		s.say("今天已值班，或正在追逐、计时中")
		return false
	d.shifts[id]=s.d.day
	s.advance(5.)
	s.d.cash+=8
	d.earned+=8
	s.rest()
	trust(id)
	if d.credit<2:d.credit+=1
	s.post(People[id].person+"  ·  多谢帮忙，值班费 8 币已付。下次有事尽管来找我。")
	return true

func _start(id:int,taken:bool):
	if d.job>=0 or d.receipts.get(id,0)==s.d.day:return
	var row:Dictionary=People[id]
	if s.d.race!="":
		s.say("请先结束清湖计时")
		return
	match row.kind:
		"box":
			if s.carrying():
				s.say("先腾出双手，再取包裹")
				return
			d.carrier="hand"
			d.step="ship"
		"tape":
			if not taken and bond(id)<2 and d.credit<3:
				if s.d.cash<15:
					s.say("押金 15 币  ·  先聊聊再帮忙值班可免押")
					return
				s.d.cash-=15
				d.held_fee=15
			d.taken=taken
			d.step="interview"
			if taken:
				d.credit=maxi(0,d.credit-1)
				trust(id,-1)
				s.incident("equipment",world.avatar.position)
		"fix":d.step="repair"
		"photo":d.step="shoot"
		"letter":d.step="meet"
	d.job=id
	d.started=s.absolute_time()
	track()
	var extra:="  ·  押金 15 币" if d.held_fee else "  ·  未登记" if taken else ""
	s.post(row.person+"  ·  "+row.ask+extra)

func _reset():
	if d.job>=0 and People[d.job].kind=="tape":s.resolve("equipment")
	if d.focus and s.d.race=="":s.d.destination=""
	s.d.cash+=d.held_fee
	d.held_fee=0
	d.taken=false
	d.step=""
	d.carrier=""
	d.job=-1
	d.photo=""
	d.choice=-1
	d.started=0.
	s.changed()

func _settle(bonus:=0):
	var id:int=d.job
	if id<0:return
	var row:Dictionary=People[id]
	var money:int=Book.PAY[row.kind]+bonus
	if d.club==row.kind and not d.taken:money+=6
	if d.taken:money-=10
	elif row.kind=="tape":d.credit=mini(5,d.credit+1)
	var returned:int=d.held_fee
	trust(id,2 if not d.taken else 1)
	if row.kind!="photo":trust(row.to)
	d.receipts[id]=s.d.day
	d.completed+=1
	d.earned+=money
	s.d.cash+=money
	_reset()
	var news:String="，退押金 %d 币"%returned if returned else "，"+row.person+"已加入通讯录。"
	if d.receipts.size()==3 and d.club=="":news+=" 打开电台可加入编辑部。"
	_bulletin("《"+row.title+"》已完成  ·  +%d 币"%money+news)

func _vehicle(id:String):
	if site!="" or not world.trip:
		s.say("回到室外后可查车辆位置")
		return
	var fleet=world.trip.fleet
	var p:Vector3=fleet.position_of(id)
	if not p.is_finite():
		s.say("目前找不到这辆车")
		return
	var name:="器材车" if id.begins_with("cart") else "助力车"
	_pin("%s · %02d 号"%[name,fleet.serial(id)],Vector2(p.x,-p.z))

func act(action:String):
	var id:=near
	if action in ["life_hint","life_market"]:
		if not passerby():return
		var shop:=action=="life_market"
		var next:=nearby("shop" if shop else "",not shop)
		if next<0:
			s.say("同学  ·  你今天跑遍全校了，明天再来吧！")
			return
		mark(next)
		var p:Dictionary=People[next]
		var info:String="有个市集，能寄存零件" if shop else "的"+p.person+"在找人帮忙做"+Book.JOB[p.kind]
		s.say("同学  ·  "+p.place+info+"，给你标在地图上了。")
		return
	if action in ["life_load","life_unload"]:
		var fleet=world.trip.fleet
		var carrier:String=fleet.nearby()
		if carrier=="":return
		if action=="life_load" and d.carrier=="hand" and s.loads(carrier)<fleet.capacity(carrier):
			d.carrier=carrier
			s.say("包裹已固定  ·  登记后可驾驶")
		elif action=="life_unload" and d.carrier==carrier and not s.carrying():
			d.carrier="hand"
			s.say("包裹已卸下  ·  步行交接")
		track()
		return
	if id<0 or not s.close_to(points[id],2.85,1.1):return
	var row:Dictionary=People[id]
	match action:
		"life_start","life_take":_start(id,action=="life_take")
		"life_talk":
			var familiar:=bond(id)>0
			if not familiar:trust(id)
			s.post(row.person+"  ·  "+("又见面了！"+row.line if familiar else row.line+"  已加好友。"))
		"life_shop":s.panel.open_circle("store")
		"life_armory":s.panel.open_circle("armory")
		"life_shift":shift(id)
		"life_follow":track()
		"life_locate":_vehicle(d.carrier)
		"life_finish","life_print":_settle()
		"life_fix":
			if d.kits>0:
				d.kits-=1
				_settle()
		"life_friend":
			if bond(id)>=2:
				trust(id,-1)
				_settle()
		"life_buyfix":
			if _cost(9):_settle()
		"life_collect":
			d.step="parts"
			trust(id)
			track()
			s.post(row.person+"  ·  这包零件送你，回去试试。")
		"life_parts":_settle(5)
		"life_story","life_tip":
			trust(id)
			d.step="return"
			track()
			var voice:String=row.line if action=="life_story" else "离我最近的市集在"+People[nearby("shop")].place+"，能修东西，也能存零件。"
			_bulletin(row.person+"  ·  "+voice)
		"life_giveback":
			_reset()
			s.post("校台  ·  录音机已归还，借用已结清。")
		"life_register":
			d.taken=false
			s.resolve("equipment")
			s.say("已补办登记  ·  采访后请还录音机")
		"life_clue":
			d.choice=(id+s.d.day)%3
			d.step="confirm"
			trust(id)
			track()
			s.post(row.person+"  ·  失主留了线索。回去让对方核对"+LEADS[d.choice]+"，再把东西交出去。")
		"life_answer0","life_answer1","life_answer2":
			if int(action.right(1))==d.choice:_settle()
			else:s.say("线索不符  ·  翻看消息，再核对一次")
	s.changed()

func photo(subjects:Array,filename:String)->String:
	if d.step!="shoot" or not People[d.job].to in subjects:return ""
	d.step="print"
	d.photo=filename
	if d.focus and s.d.race=="":mark(d.job)
	s.changed()
	return "校报已选中这张照片  ·  可在校园圈投稿"

func trade(action:String):
	if near not in Book.STORE or site!="" or not s.close_to(points[near],2.85,1.1):
		s.say("请走近市集摊位")
		return
	match action:
		"buy","drink":
			var field:="kits" if action=="buy" else "drinks"
			if d[field]>=3:
				s.say("随身最多携带三份")
				return
			var amount:=price() if field=="kits" else 3
			if not _cost(amount):return
			d[field]+=1
			s.say("交易完成  ·  花费 %d 币"%amount)
		"sell":
			if d.kits==0:
				s.say("没有可出售的自有零件")
				return
			d.kits-=1
			s.d.cash+=4
			s.say("二手摊回收零件  ·  +4 币")
		"store":
			if d.kits==0 or d.locker>=6 or d.locker_at not in [-1,near]:
				s.say("请检查随身零件、寄存地点及剩余容量")
				return
			d.kits-=1
			d.locker+=1
			d.locker_at=near
			s.say("已存入"+People[near].place+"寄存柜")
		"retrieve":
			if d.locker_at!=near or d.locker<=0 or d.kits>=3:
				s.say("需在原摊位取件，随身最多三份")
				return
			d.locker-=1
			d.kits+=1
			if d.locker==0:d.locker_at=-1
			s.say("取出一份零件")
	s.changed()

func price()->int:
	return 6 if bond(near)>=2 else 8
