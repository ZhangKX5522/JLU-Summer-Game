extends RefCounted
## Permanent inventory and field assignment. Fire, reload and wheel state
## live only in the outdoor scene. Persist ammunition only after a transfer.
const Book=preload("res://after/contacts.gd")
const NAMES=["空手","彩弹手枪","AK-47 步枪","狙击步枪","训练刀"]
const INFO=["收起装备","彩弹  ·  单发","彩弹  ·  按住连发","彩弹  ·  滚轮变倍","钝刃  ·  消耗体力"]
const CAPS=[0,10,24,5,0]
const COST=[0,0,24,36,0]
const TINT=[Color("f5eedb"),Color("ff8e46"),Color("33e1c3"),Color("c996ff"),Color("ffd65c")]
const RESTOCK=[0,4,6,5,0]
const REWARD=32

static func initial()->Dictionary:
	return {"owned":[true,true,false,false,true],"mag":[0,10,0,0,0],"reserve":[0,30,0,0,0],
		"sample":0,"shots":0,"job":-1,"hp":[],"shield":100,"paid":{}}

static func valid(data:Dictionary,day:int)->bool:
	var schema:=initial()
	for key in schema:
		if typeof(data.get(key))!=typeof(schema[key]):return false
	if data.sample<0 or data.sample>day or data.shots<0:return false
	for key in ["owned","mag","reserve"]:
		if data[key].size()!=NAMES.size():return false
	for i in NAMES.size():
		if not data.owned[i] is bool or (COST[i]==0 and not data.owned[i]):return false
		for key in ["mag","reserve"]:
			var n=data[key][i]
			if not n is int or n<0 or (not data.owned[i] and n>0):return false
			if n>CAPS[i]*(1 if key=="mag" else 6):return false
	for id in data.paid:
		if not id is int or id not in Book.STORE:return false
		if not data.paid[id] is int or data.paid[id]<1 or data.paid[id]>day:return false
	if data.job==-1:return data.hp.is_empty() and data.shield==100
	if data.job not in Book.STORE or data.paid.get(data.job)==day:return false
	if data.hp.size()!=3 or data.shield<=0 or data.shield>100:return false
	var active:=false
	for hp in data.hp:
		if not hp is int or hp<0 or hp>100:return false
		if hp>0:active=true
	return active

static func rows(s)->Array:
	var d:Dictionary=s.d.armory
	var menu:=[]
	for i in [1,2,3]:
		menu.append(["gear"+str(i),"补给" if d.owned[i] else "购买",
			NAMES[i]+("  +%d 发  ·  %d 币"%[CAPS[i]*2,RESTOCK[i]] if d.owned[i] else "  %d 币"%COST[i])])
	var sample:bool=d.sample!=s.d.day
	var done:bool=d.paid.get(s.community.near,0)==s.d.day
	var task:="停用故障巡检机  +%d 币"%REWARD
	if d.job>=0:task="返回"+Book.PEOPLE[d.job].place+"处理故障"
	elif done:task="本站今日已完成"
	return menu+[
		["sample","免费","每日一包  ·  彩弹 10 发" if sample else "今日已领"],
		["repair_bot","跟踪" if d.job>=0 else "委托",task],
		["supply_pin","找店","标记最近装备摊"],
		["manual","操作","瞄准、装填和收起"],
		["home","返回","校园圈"]]

static func execute(s,action:String):
	var d:Dictionary=s.d.armory
	var c=s.community
	if action=="manual":
		var keys:String=s.weapons.wheel_label()+" 选武器，"+s.weapons.reload_label()+" 换弹" if s.weapons else "到室外才能使用武器"
		s.say(keys+"。右键瞄准，左键使用，轮盘中心收起。")
		return
	if action=="supply_pin" or (action=="repair_bot" and d.job>=0):
		c.mark(d.job if action=="repair_bot" else c.nearby("shop"))
		if s.site=="":s.panel.close_phone()
		return
	var id:int=c.near
	if s.site!="" or id not in Book.STORE or not s.close_to(c.points[id],2.85,1.1):
		c.mark(c.nearby("shop"))
		s.say("已标出最近的市集，请到摊位旁办理")
		return
	if s.alert_level()>0 or s.d.race!="" or s.d.chase!="":
		s.say("请先结束追逐或计时")
		return
	if action=="repair_bot":
		if d.paid.get(id,0)==s.d.day:
			s.say("这里的巡检机已修好，明天再来吧")
			return
		if s.carrying() or s.world.mode!="walk":
			s.say("请下车并腾出双手")
			return
		if s.weapons.start_job(id):s.panel.close_phone()
		return
	if action=="sample":
		if d.sample==s.d.day:
			s.say("今天的彩弹已领过")
			return
		var room:int=6*CAPS[1]-d.reserve[1]
		if room<CAPS[1]:
			s.say("请先留出 10 发备用空间")
			return
		d.reserve[1]+=CAPS[1]
		d.sample=s.d.day
		s.say("已领取 10 发彩弹")
	elif action in ["gear1","gear2","gear3"]:
		var i:=int(action.right(1))
		var buying:bool=not d.owned[i]
		var price:int=COST[i] if buying else RESTOCK[i]
		var size:int=CAPS[i]*2
		if not buying and d.reserve[i]+size>6*CAPS[i]:
			s.say("每份含两匣，备弹空间不足")
			return
		if s.d.cash<price:
			s.say("余额不足，可先帮同学值班")
			return
		s.d.cash-=price
		if buying:
			d.owned[i]=true
			d.mag[i]=CAPS[i]
		d.reserve[i]+=size
		s.say(("已解锁"+NAMES[i] if buying else "已补充 %d 发"%size)+"  ·  花费 %d 币"%price)
	else:return
	s.changed()
