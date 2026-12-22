extends RefCounted
## Phone navigation stays local to the current scene. Purchases are
## delegated to the stall so opening a page never grants remote access.
const Book=preload("res://after/contacts.gd")
const ALL=Book.PEOPLE
const Armory=preload("res://after/armory.gd")
const PAGES={"home":"校园圈","store":"校园市集","members":"通讯录","bags":"随身物品","board":"委托簿","radio":"校园之声","armory":"装备工坊"}
var page:=""
var index:=0
var c
var s
var confirm:=0

func enter(session,name:String):
	s=session
	c=s.community
	page=name
	index=0
	confirm=0

func title()->String:
	return PAGES.get(page,"校园圈")

func _list(known:bool)->Array:
	var active:=[]
	for i in ALL.size():
		if not known or c.d.bonds.has(i):active.append(i)
	var pages:=maxi(1,ceili(active.size()/6.))
	index=posmod(index,pages)
	var menu:=[]
	for j in 6:
		var offset:=index*6+j
		if offset>=active.size():
			menu.append(["home","",""])
			continue
		var i:int=active[offset]
		var row:Dictionary=ALL[i]
		var name:=Book.tag(i)
		var tag:String=Book.JOB[row.kind]
		if known:
			tag="联络"
			name+="   情谊 "+str(c.bond(i))
		elif c.d.receipts.get(i,0)==s.d.day:tag="完成"
		menu.append([("call" if known else "pin")+str(i),tag,name])
	menu.append(["page","翻页","下一页    %d / %d"%[index+1,pages]])
	menu.append(["home","返回","校园圈"])
	return menu

func rows()->Array:
	var d:Dictionary=c.d
	var exit_row:=["home","返回","校园圈"]
	match page:
		"armory":return Armory.rows(s)
		"store":
			return [["buy","购买","维修件   %d 币    持有 %d/3"%[c.price(),d.kits]],
				["sell","二手","卖出零件   +4 币"],
				["drink","购买","果汁   3 币    持有 %d/3"%d.drinks],
				["store","寄存","存一件零件    %d/6"%d.locker],
				["retrieve","取回","从原摊位取一件"],
				["locker","寻物","寄存于"+ALL[d.locker_at].place if d.locker>0 else "寄存柜为空"],
				["armory","武器","购买  ·  补给  ·  巡检机"],exit_row]
		"bags":
			var item:="接力棒" if s.d.dispatch.items[0]=="hand" else "饮水箱" if s.d.dispatch.items[1]=="hand" else "音箱" if s.d.box=="hand" else "双手空闲"
			if d.carrier=="hand":item=ALL[d.job].title
			return [["armory","武器","装备工坊  ·  "+item],["use","饮用","果汁 %d   体力 %d%%"%[d.drinks,roundi(d.energy)]],
				["shop","零件","随身 %d/3   找最近市集"%d.kits],
				["locker","寄存",ALL[d.locker_at].place+"   %d/6"%d.locker if d.locker>0 else "寄存柜为空"],
				["credit","信用","%d/5   押金 %d 币"%[d.credit,d.held_fee]],
				["ledger","记录","委托 %d  ·  收入 %d 币"%[d.completed,d.earned]],
				["locate","找货","定位运输中的包裹"],exit_row]
		"members":return _list(true)
		"board":return _list(false)
		"radio":
			var radio:=[]
			for i in 4:
				radio.append(["clip"+str(i),"消息",d.clips[i].left(11) if i<d.clips.size() else d.bulletin.left(11) if i==0 else ""])
			radio.append(["studio","采访","定位广播站"])
			for kind in ["photo","tape"]:
				var name:String=c.CLUB[kind]+"  "+Book.JOB[kind]+" +6 币"
				if d.receipts.size()<3:name=c.CLUB[kind]+"  委托 %d/3"%d.receipts.size()
				radio.append(["join_"+kind,"在职" if d.club==kind else "加入",name])
			radio.append(exit_row)
			return radio
	var current:String=ALL[d.job].title if d.job>=0 else "附近可接的委托"
	var offer:=["near","市集","买卖、寄存与值班"]
	if d.job>=0:
		offer=["quit","撤单","再次确认" if Time.get_ticks_msec()<confirm else "结束当前委托"]
		if d.step=="print":offer=["publish","投稿","发给校报  ·  加 5 币"]
		elif ALL[d.job].kind=="tape":offer=["owner","归还","定位录音机借用处"]
	return [["track","跟踪",current],["board","发现","全校委托簿  ·  %d 处"%ALL.size()],
		["members","联络","通讯录  ·  %d 人"%d.bonds.size()],
		["bike","找车","最近的电助力车"],["cart","找车","最近的器材车"],
		["bags","随身","武器  ·  市集  ·  体力"],
		["radio","电台","校园之声  ·  编辑部"],offer]

func execute(id:String):
	var d:Dictionary=c.d
	if PAGES.has(id) and not (id=="store" and page=="store"):
		if id=="members" and d.bonds.is_empty():
			s.say("先与一位同学聊聊，添加联系人")
			return
		enter(s,id)
		return
	if page=="armory":
		Armory.execute(s,id)
		return
	match id:
		"page":index+=1
		"track":
			c.track()
			s.say(c.goal())
		"owner":c.mark(d.job)
		"bike","cart":
			if c.site!="":
				s.say("回到校园后查找车辆")
				return
			c._vehicle(c.world.trip.fleet.nearest("assist" if id=="bike" else "cart"))
		"publish":
			if d.step=="print" and d.photo!="":c._settle(5)
		"near","shop":
			if c.near in Book.STORE:enter(s,"store")
			else:
				c.mark(c.nearby("shop"))
				s.say("已标记最近市集  ·  到摊位旁交易")
		"studio":c.mark(c.nearby("tape"))
		"join_photo","join_tape":c.join(id.trim_prefix("join_"))
		"locker":
			if d.locker>0:c.mark(d.locker_at)
			else:s.say("还没有寄存零件")
		"buy","drink","sell","retrieve","store":c.trade(id)
		"use":
			if d.drinks==0:s.say("去市集买果汁吧")
			elif d.energy>=99.:s.say("已恢复体力")
			else:
				d.drinks-=1
				s.rest(50.)
				s.changed()
				s.say("喝了一杯果汁，恢复体力")
		"credit":s.say("信用 3 或情谊 2 可免押借录音机，值班可恢复信用")
		"ledger":s.say("累计完成 %d 份委托，值班和委托共收入 %d 币"%[d.completed,d.earned])
		"locate":
			if d.carrier in ["","hand"]:s.say("当前没有装车的校邮包裹")
			else:c._vehicle(d.carrier)
		"quit":
			if d.job<0 or ALL[d.job].kind=="tape":return
			if Time.get_ticks_msec()>=confirm:
				confirm=Time.get_ticks_msec()+3500
				return
			c._reset()
			s.say("委托已撤，任务物品已退还")
		_:
			if id.begins_with("clip"):
				var clip:=int(id.right(1))
				s.say(d.clips[clip] if clip<d.clips.size() else d.bulletin)
				return
			var call:=id.begins_with("call")
			var i:=int(id.substr(4 if call else 3))
			var row:Dictionary=ALL[i]
			c.mark(i)
			if call:
				if c.bond(i)>=2 and d.calls.get(i,0)!=s.d.day and d.kits<3:
					d.kits+=1
					d.calls[i]=s.d.day
					s.post(row.person+"  ·  我给你留了一个备用零件。需要时用上吧。")
				else:s.say(row.person+"  ·  "+row.line)
			else:
				c.focus()
				s.say(row.title+"  ·  "+row.ask)
