extends RefCounted
## Qinghu's event book. No node references: these deadlines also run when
## the player is in another building, or skips ahead to the following day.
const Doors=preload("res://interiors/doors.gd")
const LAKE=Vector2(76.,774.7)
const STONE=Vector2(69.49,781.35)
const BAND=Vector2(-74.,897.5)
const PRICE=30
const START=1080.
const FORECAST=1105.
const DEPART=1115.
const RESERVE=1130.
const PREMIERE=1140.
const RETURN=1170.
const OUTCOMES={
	"room":"观众赶到了敬信，程川请你筹备室内影展。",
	"preview":"敬信只来了几位同学，群里都在问怎么没通知。",
	"lake":"清湖首映成功，大家跟着片尾曲唱了起来。",
	"silent":"没有音箱，观众轮流给默片配音。明天招募配音演员！",
	"delay":"雨太大了，露天首映延期。明天再约补映。"
}
const TOMORROW={
	"room":"程川  ·  教室下周还有空，来策划室内影展吧。",
	"preview":"阿沅  ·  昨晚错过放映的同学想再看一场。",
	"lake":"阿沅  ·  昨晚的合唱太棒了，今天来拍张清湖纪念照吧。",
	"silent":"放映社  ·  昨晚的即兴配音火了，今天招募新演员！",
	"delay":"放映社  ·  昨晚没放成，我们一起去敬信踩点吧。"
}

static func initial()->Dictionary:
	return {
		"room":false,"notice":false,"result":"","invite":false,
		"photo":0,"box":"owner","box_site":"","box_pos":Vector3.ZERO,
		"owner":"man","loan":"","deposit":0,"seen":false,"evidence":{},
		"chase":"","reported":false,"caught":false,"returned":false,
		"due":0.,"messages":[
			"18:00  小满  ·  凭今天的清湖题名石照片，或押金 30 借音箱。",
			"18:00  阿沅  ·  19:00 清湖首映！去湖畔窗边找小满，或去敬信找程川。"
		]
	}

static func location(title:String)->Vector2:
	return Doors.threshold(Doors.SITES[title])

static func register(agenda):
	agenda.at("qinghu.forecast",1,FORECAST,deadline)
	agenda.at("qinghu.depart",1,DEPART,deadline)
	agenda.at("qinghu.reserve",1,RESERVE,deadline)
	agenda.at("qinghu.show",1,PREMIERE,deadline)
	agenda.at("qinghu.return",1,RETURN,deadline)
	agenda.at("qinghu.follow_up",2,480.,morning)

static func morning(s,_minute:float):
	if s.d.result=="":return
	s.post(TOMORROW[s.d.result])
	if s.d.loan!="":s.post("小满  ·  今天还在湖畔窗边等你把音箱带回来。")

static func outcome(d:Dictionary)->String:
	if d.room:return "room" if d.notice else "preview"
	if d.rain:return "delay"
	return "lake" if d.box=="screen" else "silent"

static func deadline(s,minute:float):
	var d:Dictionary=s.d
	match minute:
		FORECAST:
			if d.rain and not d.room:
				s.post("程川  ·  十分钟后有雨。要步行来敬信借场，现在就出发吧！")
		DEPART:
			if d.loan=="taken" and not d.reported:
				d.reported=true
				s.post("小满  ·  窗边的音箱不见了。看到请联系我。")
			if d.rain and not d.room:
				var key:=preload("res://ui/bindings.gd").label("run")
				s.post("阿沅  ·  收幕了！按住 "+key+" 跑步或骑车，18:50 前到敬信借场。")
			elif d.rain:s.post("阿沅  ·  雨来了，幸好提前借了教室。")
			elif d.box=="owner":s.post("小满  ·  我往餐厅门口东边走了，要借音箱来找我。")
		RESERVE:
			if d.room and not d.notice:s.post("程川  ·  教室安排好了。记得通知观众！")
			elif not d.room:s.post("程川  ·  今天借场已截止。清湖现场交给阿沅了。")
		PREMIERE:
			if d.result=="":
				d.result=outcome(d)
				s.post("放映社  ·  "+OUTCOMES[d.result])
		RETURN:
			if d.loan!="":s.post("小满  ·  音箱还在外面。请带回来，押金可以补退。")

static func target(s,title:String,point:Vector2):
	s.d.community.focus=false
	s.d.dispatch.focus=false
	s.d.destination=title
	s.d.target=point
	s.changed()

static func phone(s,id:String):
	var d:Dictionary=s.d
	match id:
		"nav_hupan":target(s,"湖畔餐厅",location("湖畔餐厅"))
		"nav_jingxin":target(s,"敬信楼",location("敬信楼"))
		"nav_lake":target(s,"清湖放映点",LAKE)
		"call_yuan":
			if d.result!="":s.post(TOMORROW[d.result] if d.day>1 else OUTCOMES[d.result])
			elif d.room:
				s.post("阿沅  ·  敬信有固定音响。"+("群里收到啦！" if d.notice else "快用手机通知大家转场！"))
			else:
				target(s,"清湖放映点",LAKE)
				s.post("阿沅  ·  请把音箱送到题名石旁的幕布前，亲手接好。")
			return
		"call_man":
			var outside:bool=d.day==1 and d.minute>=DEPART
			var point:=BAND if outside else location("湖畔餐厅")
			var place:="餐厅门外东侧" if outside else "湖畔餐厅窗边"
			var person=s.stage.person("man")
			if person!=null and s.site=="":
				point=Vector2(person.x,-person.z)
				place="已发到地图上的位置"
			if d.box=="ground":
				if d.box_site=="":
					point=Vector2(d.box_pos.x,-d.box_pos.z)
					place="地图标记处"
				else:
					for title in Doors.SITES:
						if Doors.SITES[title][0]==d.box_site:
							point=location(title)
							place=title
				target(s,"落下的音箱",point)
				s.post("拾物提醒  ·  音箱落在"+place+"，带回来再找小满。")
			elif d.box=="screen":
				target(s,"清湖放映点",LAKE)
				s.post("小满  ·  音箱在幕布旁，撤场后请带回。")
			elif d.box=="bike":
				var cargo:Vector3=d.cargo
				target(s,"装有音箱的车",Vector2(cargo.x,-cargo.z))
				s.post("停车记录  ·  先去车筐里取回音箱。")
			else:
				target(s,"小满",point)
				s.post("小满  ·  "+("记得还音箱。" if d.loan!="" else "乐队的音箱可以借。")+"来"+place+"找我。")
			return
		"call_cheng":
			target(s,"敬信楼",location("敬信楼"))
			if d.room:s.post("程川  ·  教室已留好。群通知"+("已发出。" if d.notice else "还没发出。"))
			elif d.result!="" or d.minute>=RESERVE:s.post("程川  ·  首映借场截止了，改天再约。")
			else:s.post("程川  ·  敬信有音响。18:50 前来第四阶梯教室找我。")
			return
		"notice":
			if d.result!="":s.say("放映已结算，无法变更场地")
			elif not d.room:s.say("请先去敬信楼找程川确认场地")
			elif d.notice:s.say("观众已收到转场通知")
			else:
				d.notice=true
				s.post("放映群  ·  今晚转场敬信楼第四阶梯教室，七点见！")
			return
		_:return
	s.say("已标记  ·  "+d.destination)

static func borrow(s,by_photo:bool):
	var d:Dictionary=s.d
	if d.loan not in ["","taken"]:return
	if by_photo and d.photo!=d.day:
		target(s,"清湖题名石",STONE)
		s.say("已标记题名石，在附近用摄影模式拍下正面")
		return
	if not by_photo and d.cash<PRICE:
		s.say("押金不足，可以用今天拍的题名石照片换借")
		return
	d.deposit=0 if by_photo else PRICE
	d.cash-=d.deposit
	d.loan="photo" if by_photo else "paid"
	s.resolve("speaker")
	d.box="hand"
	d.due=RETURN if d.day==1 and d.minute<RETURN else s.absolute_time()+90.
	d.chase=""
	d.caught=false
	d.reported=false
	d.returned=false
	if not d.room and d.result=="":target(s,"清湖放映点",LAKE)
	s.post("小满  ·  "+("定场照收到，免押借用。" if by_photo else "押金 30 已收。")+"请在 %02d:%02d 前归还。"%[int(d.due/60)%24,int(d.due)%60])

static func give_back(s):
	var d:Dictionary=s.d
	if d.box!="hand" or d.loan=="":return
	var first:bool=not d.invite
	var valid:bool=d.loan!="taken"
	var prompt:bool=valid and s.absolute_time()<=d.due
	var paid:int=d.deposit
	d.cash+=paid
	d.deposit=0
	d.box="owner"
	s.resolve("speaker")
	d.loan=""
	d.due=0.
	d.chase=""
	d.caught=false
	d.seen=false
	d.reported=false
	d.returned=true
	if prompt:d.invite=true
	var msg:="押金 30 已退。" if paid else "音箱已收回。"
	if prompt and first:msg+="下次来拍我们的演出吧！"
	elif not valid:msg+="解释清楚就好，下次先问我。"
	s.post("小满  ·  "+msg)
