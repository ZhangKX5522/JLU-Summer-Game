extends SceneTree
## Script-level rules, slot recovery and late-join checks, independent of GPU.
const Campaign=preload("res://after/session.gd")
const Chapter=preload("res://after/qinghu.gd")
var errors:=0

func expect(ok:bool,label:String):
	if not ok:
		errors+=1
		push_error(label)

func _initialize():
	if not "--check" in OS.get_cmdline_user_args():
		quit(2)
		return
	var outcomes:={}
	for code in 32:
		var s:=Campaign.new()
		s.start(bool(code&1))
		s.d.room=bool(code&2)
		s.d.notice=bool(code&4)
		if code&8:
			s.d.box="screen"
			s.d.loan="taken" if code&16 else "photo"
		var rain:=bool(code&1)
		var expected:="silent"
		if code&2:expected="room" if code&4 else "preview"
		elif rain:expected="delay"
		elif code&8:expected="lake"
		s.advance(34.99)
		expect(not s.wet() and s.d.result=="","premature event")
		s.advance(.02)
		expect(s.wet()==rain and s.d.result=="","rain at departure")
		var loan:String=s.d.loan
		s.advance(24.99)
		expect(s.d.result==expected and s.d.loan==loan,"outcome %d"%code)
		outcomes[expected]=true
		var messages:int=s.d.messages.size()
		s.act("notice")
		s.advance(1.)
		expect(s.d.messages.size()==messages,"no late changes")
		s.advance(29.)
		s.act("sleep")
		expect(s.d.day==2 and s.d.minute==480. and not s.wet(),"morning")
		expect(s.d.history.size()==6,"one entry per deadline")
		expect(s.d.result==expected and s.d.loan==loan,"debt survived the show")
	var a:=Campaign.new()
	a.start(true)
	# Register another district between the weather change and the show,
	# followed by a simultaneous event after it, with no active scene.
	var order:=[]
	a.agenda.at("test.next",1,1140.,func(s,_m):order.append(s.d.result))
	a.agenda.at("test.first",1,1120.,func(s,_m):order.append(s.wet()))
	a.advance(800.)
	expect(order==[true,"delay"],"chronological cross-district events")
	expect(a.d.day==2 and a.d.result=="delay","jump across unobserved show")
	a.d.photo=1
	Chapter.borrow(a,true)
	expect(a.d.loan=="" and a.d.cash==50,"expired photograph")
	a.d.photo=2
	Chapter.borrow(a,true)
	expect(a.d.loan=="photo" and a.d.cash==50,"valid photograph")
	Chapter.give_back(a)
	expect(a.d.invite,"invitation")
	Chapter.borrow(a,false)
	Chapter.borrow(a,false)
	expect(a.d.cash==20 and a.d.deposit==30,"debit once")
	a.d.ride={"rack":Transform3D(Basis.IDENTITY,Vector3(1,2,3))}
	a.d.npc={"site":"hupan","pos":Vector3(7.12,0,9.)}
	a.d.inside="湖畔餐厅"
	expect(a.save(),"first save")
	var b:=Campaign.new()
	expect(b.restore(),"restore")
	if b.d.is_empty():
		quit(1)
		return
	expect(b.d==a.d and b.directory==a.directory,"typed save roundtrip")
	expect(b.d.history.has("test.next"),"other districts retained")
	Chapter.give_back(b)
	Chapter.give_back(b)
	expect(b.d.cash==50 and b.d.deposit==0,"refund once")
	expect(b.save() and b.save(),"rolling backup")
	var file:=FileAccess.open(b.slot.path+"save.bin",FileAccess.WRITE)
	file.store_32(22)
	file.close()
	var c:=Campaign.new()
	expect(c.restore() and c.d==b.d,"backup after truncation")
	expect(c.save(),"repair after corruption")
	var e:=Campaign.new()
	expect(e.restore() and e.d==b.d,"reopen repaired save")
	print("Qinghu: 32 combinations, outcomes ",outcomes.keys(),", failures ",errors)
	quit(int(errors!=0))
