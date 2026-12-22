extends Node3D
## Original skinned college student. Toes point toward -Z and the root stays
## at floor height. The caller handles world travel and bicycle bank.
const BODY := preload("res://actor/student.res")
const THREADS := preload("res://actor/student.gdshader")
const NAMES := [&"Hips",&"Chest",&"Head",&"ThighL",&"CalfL",&"ShoeL",&"SleeveL",&"ForearmL",&"FingersL",&"GraspL",&"ThighR",&"CalfR",&"ShoeR",&"SleeveR",&"ForearmR",&"FingersR",&"GraspR",&"Mobile",&"CurlL",&"CurlR",&"Daypack"]
var rig: Skeleton3D
var anchors: PackedVector3Array
var body: MeshInstance3D
# Only the player needs support anchors in world space. Background walkers
# can be culled for long intervals and only use the analytical cycle.
var _previous_time:=-1.
var _previous_yaw:=0.
var _previous_mode:=""
var _previous_position:=Vector3.ZERO
var _last_speed:=0.
var _turn:=0.
var _pivot:=0.
var _plant:=[false,false]
var _anchors:=[Vector3.ZERO,Vector3.ZERO]
var _settle:=-1.
var _landing:=[Vector3.ZERO,Vector3.ZERO]
var _toe_first:=0
var _soft_speed:=0.

func _update_motion(mode:String,speed:float,clock:float)->bool:
	if not is_inside_tree() or body.mesh!=BODY:return false
	var dt:=clock-_previous_time
	var delta_yaw:=angle_difference(_previous_yaw,rotation.y)
	var active:=mode=="walk" and _previous_mode==mode and dt>0. and dt<.15 and position.distance_squared_to(_previous_position)<.68
	if active:
		var target:=clampf(delta_yaw/(7.*dt),-1.,1.)
		_turn=lerpf(_turn,target,1.-exp(-dt*13.5))
		_pivot+=absf(delta_yaw)*2.8
		_soft_speed=lerpf(_soft_speed,speed,1.-exp(-dt*21.))
		if speed<.14 and _last_speed>=.14:
			# Finish the raised step first. The other foot remains planted
			# until the body has transferred its weight.
			_settle=clock
			_landing[0]=rig.get_bone_pose(5).origin
			_landing[1]=rig.get_bone_pose(12).origin
			_toe_first=0 if _landing[0].y>_landing[1].y else 1
		elif speed>=.14:
			_settle=-1.
	else:
		_soft_speed=speed
		_turn=0.
		_settle=-1.
		_plant[0]=false
		_plant[1]=false
	_previous_yaw=rotation.y
	_previous_time=clock
	_previous_mode=mode
	_previous_position=position
	_last_speed=speed
	return active

func _foot_contact(i:int,ankle:Vector3,t:float,stance:float,pace:float)->Vector3:
	if t>stance or pace<.43:
		_plant[i]=false
		return ankle
	if not _plant[i]:
		_anchors[i]=transform*ankle
		_plant[i]=true
	var correction:Vector3=transform.affine_inverse()*_anchors[i]-ankle
	correction.y=0.
	# Release the old support during toe-off, abrupt pivots or a change
	# of speed. The bounded correction keeps steps inside the hip span.
	var contact:=(1.-smoothstep(.74,1.,t/stance))*smoothstep(.43,.88,pace)
	contact*=1.-smoothstep(.05,.173,correction.length())
	return ankle+correction.limit_length(.047)*contact


func _ready() -> void:
	if not rig:
		_prepare()
		pose("walk",0.,0.,0.,0.,0.,0.)

func _prepare() -> void:
	rig=Skeleton3D.new()
	rig.name="StudentRig"
	add_child(rig)
	var skin:=Skin.new()
	anchors=BODY.get_meta("anchor")
	for i in anchors.size():
		rig.add_bone(NAMES[i])
		var rest:=Transform3D(Basis.IDENTITY,anchors[i])
		rig.set_bone_rest(i,rest)
		skin.add_bind(i,rest.affine_inverse())
	body=MeshInstance3D.new()
	body.name="Summer Student"
	body.mesh=BODY
	body.skin=skin
	body.skeleton=NodePath("..")
	body.custom_aabb=AABB(Vector3(-1,-.08,-1.),Vector3(2.,2.1,2.))
	var cloth:=ShaderMaterial.new()
	cloth.shader=THREADS
	cloth.set_shader_parameter("threadmap",BODY.get_meta("fiber"))
	body.material_override=cloth
	rig.add_child(body)

func _part(i:int,p:Vector3,b:Basis=Basis.IDENTITY) -> void:
	rig.set_bone_pose(i,Transform3D(b,p))

func _hide(i:int,p:Vector3) -> void:
	_part(i,p,Basis.IDENTITY.scaled(Vector3.ONE * .0001))

func _align(direction:Vector3) -> Basis:
	return Basis(Quaternion(Vector3.DOWN,direction.normalized()))

## Analytic two-link inverse kinematics. Pole is perpendicularized against
## the direction of travel, so the elbow and knee have a stable bend plane.
func _joint(a:Vector3,b:Vector3,L:float,H:float,pole:Vector3) -> Vector3:
	var reach:=b-a
	var r:=maxf(reach.length(),.025)
	var v:=reach/r
	var d:=clampf((L*L-H*H+r*r)/(2*r),0.0,L)
	var offset:=sqrt(maxf(0.0,L*L-d*d))
	var e:=(pole-v*pole.dot(v)).normalized()
	return a+v*d+e*offset


func _leg(i:int,side:float,hip:Vector3,ankle:Vector3,rot:Basis,spread:float) -> void:
	# Softly extend both links together at full reach. A healthy minimum
	# bend keeps the knee from snapping across the singular straight pose.
	var edge:=hip.distance_to(ankle)-.854
	var extra:=.25*(edge+sqrt(edge*edge+.000064))
	var knee:=_joint(hip,ankle,.442+extra,.415+extra,Vector3(side*spread,0,-1))
	var thigh_axis:=knee-hip
	var calf_axis:=ankle-knee
	_part(i,hip,_align(thigh_axis).scaled_local(Vector3(1,thigh_axis.length()/.442,1)))
	_part(i+1,knee,_align(calf_axis).scaled_local(Vector3(1,calf_axis.length()/.415,1)))
	_part(i+2,ankle,rot)

func _fingers(i:int,s:float,wrist:Vector3,rotation:Basis,curl:float=0.) -> void:
	_part(i+5,wrist,rotation)
	_part(18 if s<0 else 19,wrist+rotation*Vector3(0.,-.083,0.),rotation*Basis(Vector3.BACK,-s*curl))

func _arm(i:int,s:float,shoulder:Vector3,wrist:Vector3,bend:float,hand_to_grip:float,grip:Vector3,bar:Basis,is_phone:bool,sit:float) -> void:
	var elbow:=_joint(shoulder,wrist,.293,.261,Vector3(s*lerpf(.21,.61,bend),-.32,1.))
	var humerus:=elbow-shoulder
	var forearm:=wrist-elbow
	var forearm_basis:=_align(forearm)
	_part(i+3,shoulder,_align(humerus).scaled_local(Vector3(1,humerus.length()/.293,1)))
	_part(i+4,elbow,forearm_basis.scaled_local(Vector3(1,forearm.length()/.261,1)))
	if hand_to_grip>.51 or is_phone:
		_hide(i+5,wrist)
		_hide(18 if s<0 else 19,wrist)
	else:
		var palm:=Basis(Vector3.RIGHT,1.357)*Basis(Vector3.UP,s*1.444)
		_fingers(i,s,wrist,forearm_basis.slerp(palm,sit))
	if hand_to_grip>.51:
		_part(i+6,(wrist+forearm.normalized()*.048+Vector3(0.,-.018,0.)).lerp(grip,smoothstep(.51,1.,hand_to_grip)),bar)
	else:
		_hide(i+6,wrist)

func pose(mode:String,phase:float,gait:float,speed:float,steer:float,_lean:float,clock:float,compression:=0.) -> void:
	if not rig:
		_prepare()
	phase=clampf(phase,0.,1.)
	var tracked:=_update_motion(mode,speed,clock)
	var walk:=mode=="walk"
	var run:=smoothstep(2.25,4.35,speed) if walk else 0.
	var pace:=smoothstep(.027,1.01,_soft_speed if tracked else speed) if walk else 0.
	var cycle:=mode=="ride" or mode=="mount"
	var mount:=phase if mode=="mount" else float(cycle)
	var bike:=smoothstep(.13,.96,mount)
	var transfer:=smoothstep(0.,1.,mount)
	var seated:=mode=="sit"
	var sit:=smoothstep(.08,.94,phase) if seated else 0.
	var squat:=sin(sit*PI)
	var approach:=smoothstep(0.,.39,phase) if seated else 0.
	var scan:=mode=="scan"
	var reach:=smoothstep(.125,.398,phase)*(1.-smoothstep(.69,.91,phase)) if scan else 0.
	var take:=smoothstep(.013,.15,phase)*(1.-smoothstep(.89,.983,phase)) if scan else 0.
	var breathing:=.74*sin(clock*1.91+.23*sin(clock*.34))+.26*sin(clock*2.46)
	var idle:=(1.-pace)*(1.-absf(_turn)) if walk else 0.
	var pause:=idle*(.68*sin(clock*.854)+.32*sin(clock*1.553+.47))
	var seat_rest:=smoothstep(.8,1.,sit)*sin(clock*.74+.32)
	var cadence:=smoothstep(.4,2.95,speed)*bike
	var glance_time:=fposmod(clock+1.6,11.3)
	var attention:=(smoothstep(2.1,2.8,glance_time)-smoothstep(4.2,5.06,glance_time))-.58*(smoothstep(7.8,8.55,glance_time)-smoothstep(9.,9.65,glance_time))
	var rolling:=pace*sin(gait-.26)
	var sway:=pace*cos(gait-.26)
	var crank:=sin(gait)*smoothstep(.28,2.2,speed)*bike
	var wobble:=sin(mount*PI) if cycle else 0.
	var hip:=Vector3(.003*sin(clock*1.7)+.029*rolling+.022*pause,.932+.0027*breathing-.003*absf(pause),.006*pause)
	hip.y-=compression
	hip.y+=pace*(-.046-.023*cos(2.*gait-.23)+.004*sin(4.*gait-.19)+run*(-.012-.028*cos(2.*gait-.62)))
	hip.z+=pace*.018
	if seated:
		var step_beat:=sin(approach*TAU)
		hip=Vector3(.005*seat_rest+.032*step_beat,lerpf(.932,.562,sit)-.017*absf(step_beat)-.007*sin(sit*PI*1.12),lerpf(-.415,-.064,sit)+.045*squat)
	elif cycle:
		hip=Vector3(-.069*wobble+.011*crank,.932+.034*bike-.032*wobble+.003*cadence*cos(2.*gait-.75),.189*bike)
	var hips:=Basis(Vector3.UP,.113*sway+.033*crank+.025*pause-.061*_turn)*Basis(Vector3.BACK,-.034*rolling+.017*crank-.025*pause)
	var yaw:=-.109*sway+.29*steer*bike+.205*reach+.144*_turn+.052*pause+.047*seat_rest+.028*cadence*sin(gait-.8)
	var pitch:=-.027-.022*pace-.22*run-.412*bike-.181*sit-.59*squat-.102*reach+.013*breathing+.014*seat_rest-.022*cadence+.012*sin(gait*2.+.4)*pace
	var roll:=-.022*rolling-.015*crank+.012*sin(clock*1.7)+.032*wobble+.083*_turn*pace+.022*pause+.017*seat_rest
	var thorax:=Basis(Vector3.UP,yaw)*Basis(Vector3.BACK,roll)*Basis(Vector3.RIGHT,pitch)
	var upper:=hip+thorax*Vector3(0,.05+.003*breathing,0)
	var neck:=upper+thorax*Vector3(0,.51,-.023)
	var glance:=(.085*sin(clock*.71)*cos(clock*.31)+.296*attention*(idle+sit))*(1.-pace)*(1.-reach)+.345*_turn
	var look:=Basis(Vector3.UP,glance-.285*reach+.65*steer*bike+.035*sway)*Basis(Vector3.RIGHT,pitch*.31-.37*reach-.072+.016*sin(clock*1.79)+.043*attention*idle+.023*seat_rest+.014*pace*sin(2.*gait-.21))*Basis(Vector3.BACK,.046*_turn+.023*pause-.38*_lean*bike)
	_part(0,hip,hips)
	_part(1,upper,thorax)
	_part(2,neck,look)
	# The pack is attached near the shoulder straps. A short delayed
	# bounce comes from each footfall and a lateral shift from each pedal.
	var motion:=pace*(1.+.5*run)
	var shift:=Vector3(0,.405+.006*cos(gait*2.-.85)*motion,.11)
	var pack:=Basis(Vector3.BACK,.028*pace*sin(gait-.77)+crank*.019)*Basis(Vector3.RIGHT,-.019*motion*(1.+sin(2.*gait-.16)))
	_part(20,upper+thorax*shift,thorax*pack)
	var phone_on:=scan and phase>.118 and phase<.917
	var mobile:=Vector3(.221,1.008,-.034).lerp(Vector3(.143,1.304,-.391),reach)
	mobile+=Vector3(.087,-.046,-.112)*sin(PI*reach)
	mobile.y+=.004*sin(clock*3.5)
	var screen:=Basis(Vector3.UP,-.527*reach)*Basis(Vector3.RIGHT,.15-.58*reach)
	if phone_on:
		_part(17,mobile,screen)
	else:
		_hide(17,hip)
	for i in range(2):
		var s:=float(i*2-1)
		var b:=3+7*i
		var hip_side:=hip+hips*Vector3(.093*s,0,0)
		var shoulder:=upper+thorax*Vector3(.195*s,.443+s*(.007*rolling+.005*pause),0)
		var ankle:=Vector3(.133*s,.083,-.047*s)
		var shoe_angle:=0.
		var knee_pole:=.08
		var foot_turn:=0.
		if walk and pace>0.:
			var t:=fposmod(gait/TAU+(.5 if i==0 else 0.),1.)
			var splay:=lerpf(.133,.077,pace)
			var stride:=lerpf(1.40,2.7,run)
			var leg_gap:=lerpf(.374,.419,run)
			var stance:=2.*leg_gap/stride
			var swing:=clampf((t-stance)/(1.-stance),0.,1.)
			var airborne:=sin(PI*swing)
			# During stance the foot travels at ground speed. Carry the
			# boundary velocity into the swing for heel strike and toe off.
			var z:=lerpf(-leg_gap,leg_gap,t/stance) if t<stance else leg_gap*cos(PI*swing)
			z+=stride*(1.-stance)*swing*(1.-swing)*(1.-2.*swing)*exp(-22.*swing*(1.-swing))
			var lift:=airborne*(.106+run*.188)*(.995+.426*cos(PI*swing))
			var heel:=.203-.069*run
			var toe:=-.308-.197*run
			var support:=clampf(t/stance,0.,1.)
			shoe_angle=heel*(1.-smoothstep(.0,.267,support))+toe*smoothstep(.64,1.,support)
			if t>=stance:
				shoe_angle=lerpf(toe,heel,smoothstep(.24,.98,swing))-(.315+.49*run)*airborne*(1.-swing)
			shoe_angle*=pace
			var rock:=maxf(-sin(shoe_angle)*.187-.011,sin(shoe_angle)*.055-.005)
			ankle=Vector3(s*(splay+.012*airborne),.081+maxf(rock,pace*lift),lerpf(ankle.z,z,pace))
			if tracked:ankle=_foot_contact(i,ankle,t,stance,pace)
			# The sole pivots at the heel on landing and at the forefoot on
			# push-off. This is a geometric correction, not root translation.
			var edge:=Vector3(0,-.079,.054 if shoe_angle>0. else -.165)
			var rocker:=edge-Basis(Vector3.RIGHT,shoe_angle)*edge
			ankle.z+=rocker.z*clampf(1.-airborne*1.65,0.,1.)
			foot_turn=_turn*(.21*airborne-.064*support)
			knee_pole+=.024*airborne
		elif cycle:
			var pedal:=Vector3(s*.133,.306+s*.167*cos(gait),.062-s*.167*sin(gait))
			shoe_angle=-.064-.146*s*sin(gait)
			var shoe:=pedal+Basis(Vector3.RIGHT,shoe_angle)*Vector3(0,.08,.119)
			var xfer:=smoothstep(.54,.986,mount) if s<0 else smoothstep(.151,.797,mount)
			var travel:=Vector3(.64,0.,-.1)*transfer
			if s>0:
				ankle-=travel*(1.-smoothstep(.151,.469,mount))
				ankle=ankle.lerp(shoe,xfer)+Vector3(.169,.531,-.158)*sin(xfer*PI)
				knee_pole=.14+.44*sin(PI*xfer)
			else:
				var shift_foot:=smoothstep(.002,.159,mount)
				ankle+=Vector3(.097*shift_foot,.042*sin(PI*shift_foot),.04*shift_foot)-travel
				ankle=ankle.lerp(shoe,xfer)+Vector3(0,.114,-.061)*sin(PI*xfer)
				knee_pole=.19
			shoe_angle*=xfer
		elif seated:
			# Counter the caller's 27.5 cm approach translation. Step
			# backwards one foot at a time before settling on the bench.
			var planted:=smoothstep(.0,.222,phase) if s<0 else smoothstep(.178,.389,phase)
			ankle=Vector3(.137*s,.083+.066*sin(PI*planted),-.42-.035*s+.275*(planted-approach))
			knee_pole=.124
		if tracked and _settle>=0.:
			var elapsed:=clock-_settle-(0. if i==_toe_first else .115)
			var rest:=smoothstep(.0,.188,elapsed)
			var target:=Vector3(.133*s,.083,-.047*s)
			var from:Vector3=_landing[i]
			ankle=from.lerp(target,rest)
			ankle.y+=sin(rest*PI)*clampf(target.distance_to(from)*.21,0.,.057)
			shoe_angle*=1.-rest
			_plant[i]=false
		if tracked and pace<.3:
			var pivot_step:=maxf(0.,s*sin(_pivot))*absf(_turn)
			ankle.y+=.041*pivot_step
			foot_turn+=.25*pivot_step*signf(_turn)
		_leg(b,s,hip_side,ankle,Basis(Vector3.UP,foot_turn-s*.084*(1.-bike))*Basis(Vector3.RIGHT,shoe_angle),knee_pole)
		var wrist:=Vector3(s*(.255+.006*sin(clock*1.7))+.02*pause,.918+.006*pause*s,-.039-.009*breathing-.012*s*pause)
		if walk:
			# Contralateral swing is constrained by shoulder and elbow length.
			var angle:=-s*cos(gait-.17)*(.39+.345*run)-.117-.137*run+.035*s*sin(2.*gait-.5)+.081*_turn*s
			var axis:=Basis(Vector3.BACK,s*(.149+.11*run))
			var lift_arm:=axis*Basis(Vector3.RIGHT,angle)*Vector3.DOWN
			var swing_arm:=Basis(Vector3.BACK,-s*.018)*Basis(Vector3.RIGHT,angle+.406+.886*run+.086*s*sin(gait+.31))*Vector3.DOWN
			if pace<1.:
				var resting:=_joint(shoulder,wrist,.293,.261,Vector3(s*.21,-.32,1.))
				lift_arm=shoulder.direction_to(resting).slerp(lift_arm,pace)
				swing_arm=resting.direction_to(wrist).slerp(swing_arm,pace)
			var elbow:=shoulder+lift_arm*.293
			wrist=elbow+swing_arm*.261
			_part(b+3,shoulder,_align(elbow-shoulder))
			_part(b+4,elbow,_align(wrist-elbow))
			_fingers(b,s,wrist,_align(wrist-elbow)*Basis(Vector3.RIGHT,-.085*pace+.049*sin(gait+.46)*pace),.092*pace+.84*run+.054*idle)
			_hide(b+6,wrist)
			continue
		var bar:=Basis(Vector3.UP,steer)
		var grip:=Vector3(0,1.087,-.416)+bar*Vector3(s*.267,0,.084)
		var grasp:=0.
		if cycle:
			grasp=smoothstep(.05,.71,mount) if s<0 else smoothstep(.245,.86,mount)
			grip+=Vector3(.64,0.,-.1)*(1.-transfer)
			var aim:=grip+Vector3(s*.008,.057,.044)
			wrist=wrist.lerp(aim,grasp)+Vector3(.03*s,.083,0)*sin(PI*grasp)
		elif seated:
			wrist.z-=.415*(1.-sit)
			var arm_time:=smoothstep(.075,.94,phase)
			wrist=wrist.lerp(Vector3(s*.113,.639,-.314+.009*seat_rest*s),arm_time)+Vector3(.036*s,.106,-.289)*squat
		elif scan and i==1:
			var hand_anchor:=mobile+screen*Vector3(.046,-.064,-.017)
			wrist=wrist.lerp(hand_anchor,take)
		_arm(b,s,shoulder,wrist,maxf(run,maxf(grasp,sit)),grasp,grip,bar,phone_on and i==1,smoothstep(.6,.95,sit))

## The cart seat and handwheel move as one with the chassis. Solve the
## hands against opposite grips on the inclined steering plane.
func drive(phase:float,steer:float,clock:float,side:float):
	_update_motion("drive",0.,clock)
	var u:=smoothstep(.0,1.,phase)
	var lean:=sin(u*PI)
	var breath:=sin(clock*1.88)
	var hip:=Vector3.ZERO.lerp(Vector3(-.248,.0,-.033),u)
	hip.y=lerpf(.932,.816,u)+.055*lean
	var thorax:=Basis(Vector3.RIGHT,-.058+.008*breath-.25*lean)
	var upper:=hip+thorax*Vector3(0,.048,0)
	_part(0,hip)
	_part(1,upper,thorax)
	_part(2,upper+thorax*Vector3(0,.51,-.023),Basis(Vector3.UP,steer*.59)*Basis(Vector3.RIGHT,-.098))
	_part(20,upper+thorax*Vector3(0,.405,.107),thorax)
	_hide(17,hip)
	var wheel:=Basis(Vector3.RIGHT,-.52)*Basis(Vector3.BACK,steer*1.8)
	var offset:=Vector3(side*1.14,0,-.335)*(1.-u)
	for i in 2:
		var b:=3+7*i
		var sign_x:=float(i*2-1)
		var ankle:=Vector3(.135*sign_x,.083,-.047*sign_x).lerp(Vector3(-.248+.126*sign_x,.448,-.411),u)
		ankle.y+=.178*lean
		var base:=hip+Vector3(.093*sign_x,0,0)
		_leg(b,sign_x,base,ankle,Basis(Vector3.RIGHT,.13*u),.062)
		var shoulder:=upper+thorax*Vector3(.195*sign_x,.443,0)
		var grip:=Vector3(-.248,1.074,-.475)+wheel*Vector3(.16*sign_x,.041,0)-offset
		var reach:=smoothstep(.36,.92,phase)
		var wrist:=(hip+Vector3(.25*sign_x,.025,-.1)).lerp(grip+Vector3(0,.034,.047),reach)
		_arm(b,sign_x,shoulder,wrist,.42,reach,grip,wheel*Basis(Vector3.BACK,sign_x*1.36),false,0.)

## Keep the student's centre of mass on the physical arc. Fold the legs,
## lead with one knee and use both arms for balance before landing.
func leap(lift:float,vertical:float,brace:float,clock:float):
	_update_motion("jump",0.,clock)
	var tuck:=smoothstep(.0,.42,lift)
	var upswing:=smoothstep(-2.,2.,vertical)
	var hip:=Vector3(0,.932-.124*brace-.043*tuck,0)
	var chest:=Basis(Vector3.RIGHT,-.054-.26*brace-.142*tuck)
	var upper:=hip+chest*Vector3(0,.05,0)
	_part(0,hip)
	_part(1,upper,chest)
	_part(2,upper+chest*Vector3(0,.51,-.023),Basis(Vector3.RIGHT,-.105-.09*brace))
	_part(20,upper+chest*Vector3(0,.405+.019*tuck,.11),chest)
	_hide(17,hip)
	for i in 2:
		var b:=3+i*7
		var side:=float(i*2-1)
		var ankle:=Vector3(.135*side,.083+.179*tuck,-.048*side+.191*tuck*side)
		_leg(b,side,hip+Vector3(.093*side,0,0),ankle,Basis(Vector3.RIGHT,-tuck*(.31+.16*side)),.14)
		var shoulder:=upper+chest*Vector3(.195*side,.443,0)
		var wrist:=shoulder+Vector3((.09+.19*tuck)*side,-.491+.318*tuck,-.085-tuck*(.074+.242*side*upswing))
		_arm(b,side,shoulder,wrist,.6,0.,Vector3.ZERO,Basis.IDENTITY,false,0.)

## Overlay a prop pose after locomotion. Preserve the original spine pivot
## and ground contacts. Turn the shoulder straps and the daypack together.
func hold_prop(direction:Vector3,twist:float,lean:float,attention:float):
	var upper:=rig.get_bone_pose(1).origin
	var chest:=Basis(Vector3.UP,twist)*Basis(Vector3.RIGHT,lean)
	var glance:=clampf(atan2(-direction.x,-direction.z),-.68,.68)
	var pitch:=asin(clampf(direction.y,-1.,1.))*attention
	var head:=Basis(Vector3.UP,glance)*Basis(Vector3.RIGHT,clampf(pitch-.072,-.78,.83))
	head*=Basis(Vector3.BACK,-.12*attention)
	_part(1,upper,chest)
	var tuck:=Vector3(.013,-.015,.008)*attention
	_part(2,upper+chest*Vector3(0,.51,-.023)+tuck,head)
	_part(20,upper+chest*Vector3(0,.405,.11),chest)
	_hide(17,upper)

func prop_hand(side:float,grip:Transform3D,open:=false):
	var index:=3 if side<0. else 10
	var shoulder:=rig.get_bone_pose(1)*Vector3(side*.195,.443,0)
	# The skinned grasp is authored around the X axis of a handlebar.
	# Rotating the socket also rotates the palm offset to the wrist joint.
	var wrist:=grip*Vector3(side*.025,.037,.038)
	if open:wrist=grip.origin
	var pole:=Vector3(side*.54,-.96,.45)
	var elbow:=_joint(shoulder,wrist,.293,.261,pole)
	var upper:=elbow-shoulder
	var lower:=wrist-elbow
	_part(index+3,shoulder,_align(upper).scaled_local(Vector3(1,upper.length()/.293,1)))
	_part(index+4,elbow,_align(lower).scaled_local(Vector3(1,lower.length()/.261,1)))
	if open:
		_fingers(index,side,wrist,_align(lower),.64)
		_hide(index+6,wrist)
	else:
		_hide(index+5,wrist)
		_hide(18 if side<0 else 19,wrist)
		_part(index+6,grip.origin,grip.basis)
