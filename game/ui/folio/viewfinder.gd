extends RefCounted
const Mail=preload("res://ui/folio/letters.gd")
static func draw(p,book):
	var j=book.journal
	var n=j.stage
	var d=Mail.LETTERS[n]
	var cam=p.game.cam
	var delta=j.alignment(p.game)
	var f=p._factor()
	var at=p._origin().y
	var error=maxf(delta.x,maxf(delta.y,delta.z))
	var alpha=(1.-smoothstep(.45,3.5,error))*.44
	var photo=book.negative(n)
	if alpha>0.:
		# Horizontal film gate stays constant on tall and ultrawide windows.
		var h=p.size.x*9./16.
		var r=Rect2(0,(p.size.y-h)*.5,p.size.x,h)
		p.draw_texture_rect(photo,r,false,Color(1.,.91,.73,alpha))
	var v:Vector3=d[2]-cam.position
	var flat=Basis(Vector3.UP,p.yaw).inverse()*v
	var tip=""
	if delta.x>1.:
		if absf(flat.y)>d[8]*.45 and Vector2(flat.x,flat.z).length()<d[8]*2.:
			tip=("升高" if flat.y>0. else "降低")+" %.1f m"%absf(flat.y)
		elif delta.x<14. or v.length()<32.:
			tip=(("向右" if flat.x>0 else "向左") if absf(flat.x)>absf(flat.z) else ("后退" if flat.z>0 else "前进"))+" %.1f m"%maxf(absf(flat.x),absf(flat.z))
		else:
			var bearing=rad_to_deg(atan2(flat.x,-flat.z))
			var turn="前方" if absf(bearing)<12. else ("右转" if bearing>0 else "左转")+"约 %d°"%roundi(absf(bearing))
			tip="寻找旧照机位    %s   ·   %d m"%[turn,roundi(v.length())]
	elif delta.y>1.:
		var aim:Vector3=cam.global_basis.inverse()*(d[3]-d[2]).normalized()
		if absf(p.roll)>7.:tip="调平镜头"
		elif aim.z>0.:tip="转身看向照片里的景物"
		elif absf(aim.x)>absf(aim.y):tip="向右转" if aim.x>0 else "向左转"
		else:tip="向上仰拍" if aim.y>0 else "向下俯拍"
	elif delta.z>1.:tip="滚轮调整至约 %.0f mm"%Mail.mm(n)
	elif not j.match_light(p.game.climate):tip="构图已对齐，调整季节与时间"
	else:tip="构图重合    "+("Shift + Enter 复拍" if p.tab==3 else "Enter 复拍")
	p.draw_set_transform(Vector2(38.*f,at+76.*f if p.duration>0 else at),0.,Vector2.ONE*f)
	p._box(Rect2(0,0,622,112),p.GLASS,13)
	p.draw_texture_rect(photo,Rect2(14,14,149,84),false,Color("ffe8d1"))
	p._text(Vector2(180,43),d[0]+"    /    "+Mail.when(n),21,p.PAPER)
	p._text(Vector2(180,85),tip,23,p.GOLD)
	p.draw_set_transform(Vector2.ZERO,0.,Vector2.ONE)
