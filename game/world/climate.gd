extends Node3D
## Local solar time for the four representative seasons in Changchun.
## The survey's north arrow is rotated 15 degrees from the model's +Z.
const NORTH := Vector3(.257,0.,.9664)
const EAST := Vector3(-.9664,0.,.257)
const LATITUDE := deg_to_rad(43.83)
const DECLINATIONS := Vector4(14.,21.,-8.,-22.)
const Grade = preload("res://world/grade.gd")

var hour := 18.14:
	set(value):hour=fposmod(value,24.)
var season := 1:
	set(value):
		season=clampi(value,0,3)
		if season!=3 and weather==2:weather=0
var weather := 0:
	set(value):
		weather=value if value>=0 and (value<=1 or (season==3 and value==2)) else 0
var rate := 1.0
var auto_season := true
var ev := 0.
var wetness:=0.
var _iris:=1.
var _clearing:=0.
var _aerial_mist:=false
var _steam:=0.
var _late:=0.
var weights:=Vector4(0,1,0,0)
var air:=Vector4.ZERO
var sun_dir:=Vector3.UP
var _time:=0.
var _fall:=Vector2.ZERO
var _season_seconds:=1.6
var _auto_target:=-1
var _game
var _lamp_sites:=FileAccess.get_file_as_bytes("res://world/lamps.jlu").to_vector3_array()
var _pool:Array[OmniLight3D]=[]
var _last_eye:=Vector3.INF
var _outer_radius:=90.
var _rain:=preload("res://world/precipitation.gd").new()

func _ready():
	_game=get_parent()
	_lamp_sites.append_array(_game.town.architecture.lamps)
	_lamp_sites.append_array(_game.town.annex.lamps)
	add_child(_rain)
	# Only the surrounding fixtures need local lighting. Bulbs remain emissive
	# at all distances. The positions come from the actual exported fixtures.
	for i in 36:
		var lamp:=OmniLight3D.new()
		lamp.visible=false
		lamp.light_color=Color("ffbf7f")
		lamp.light_specular=.26
		lamp.light_volumetric_fog_energy=.28
		lamp.omni_attenuation=1.31
		lamp.distance_fade_enabled=true
		lamp.distance_fade_begin=62.
		lamp.distance_fade_length=28.
		add_child(lamp)
		_pool.append(lamp)
	apply(0.,true)

func _process(dt:float):
	if not _game.ready_to_play:return
	if not _game.waiting_for_intro and not _game.atlas.visible and not _game.photo.active:
		advance(dt)
	apply(dt)

func advance(dt:float):
	var before:=hour
	hour+=dt*rate/60.
	if auto_season and hour<before:
		season=(season+1)%4
		_auto_target=season
		_season_seconds=48.

func direction(hours:float, blend:Vector4)->Vector3:
	var ha:float=(hours-11.65)*PI/12.
	var dec:=deg_to_rad(blend.dot(DECLINATIONS))
	var north:=cos(LATITUDE)*sin(dec)-sin(LATITUDE)*cos(dec)*cos(ha)
	var vertical:=sin(LATITUDE)*sin(dec)+cos(LATITUDE)*cos(dec)*cos(ha)
	return (NORTH*north-EAST*(sin(ha)*cos(dec))+Vector3.UP*vertical).normalized()

func settle_shutter():
	var damp:=wetness
	var soft:=_clearing
	apply(0.,true)
	if weather==0:
		wetness=damp
		_clearing=soft
		apply(0.)

func apply(dt:float, snap:=false):
	_time+=dt
	var goal:=Vector4.ZERO
	goal[season]=1.
	if _auto_target!=season or _game.photo.active:
		_auto_target=-1
		_season_seconds=1.6
	weights=goal if snap else weights.lerp(goal,1.-exp(-4.2*dt/_season_seconds))
	if weights.distance_squared_to(goal)<.000001:weights=goal
	var drops:=Vector2(float(weather==1),float(weather==2))
	_fall=drops if snap else _fall.lerp(drops,1.-exp(-2.8*dt))
	if _fall.distance_squared_to(drops)<.000001:_fall=drops
	var rain:=_fall.x
	var snow:=_fall.y*weights.w
	# Puddles outlast showers. Wet stone dries slowly in the shade.
	if snap:
		wetness=rain
		_clearing=0.
	else:
		var dry:=.018+.022*maxf(0.,sun_dir.y)
		wetness=maxf(rain,wetness*exp(-dt*(dry+weights.w*.57)))
		_clearing=maxf(rain,_clearing*exp(-dt*.104))
		if wetness<.002:wetness=0.
	var cloud:=clampf(.69*rain+.31*_clearing+snow,0.,1.)
	sun_dir=direction(hour,weights)
	var y:=sun_dir.y
	var day:=smoothstep(-.155,.075,y)
	var high:=smoothstep(.065,.47,y)
	var night:=1.-smoothstep(-.17,.025,y)
	var warm:=(1.-high)*smoothstep(-.19,.085,y)
	var direct:=smoothstep(-.028,.135,y)*(1.-cloud*.91)
	var gust:=.19+.15*sin(_time*.61)+.08*sin(_time*1.14)+.39*cloud
	gust+=weights.z*.49*pow(maxf(0.,sin(_time*.79)),6.)
	air=Vector4(rain,snow,night,clampf(gust,0.,1.))
	var haze:=(1.-smoothstep(.018,.365,absf(y)))*float(hour<12.)
	var break_in_clouds:=maxf(0.,wetness-rain)*(1.-weights.w)
	_steam=day*clampf(.71*haze+.55*break_in_clouds+.163*warm+.42*rain+.34*snow,0.,1.)
	_late=smoothstep(21.35,23.99,hour) if hour>12. else 1.-smoothstep(4.8,7.35,hour)
	RenderingServer.global_shader_parameter_set("campus_local",Vector4(wetness,direct,_steam,_late))
	RenderingServer.global_shader_parameter_set("campus_season",weights)
	RenderingServer.global_shader_parameter_set("campus_air",air)
	RenderingServer.global_shader_parameter_set("campus_sun",Vector4(sun_dir.x,sun_dir.y,sun_dir.z,direct))
	RenderingServer.global_shader_parameter_set("campus_sky",Vector4(high,warm,day,cloud))
	var town=_game.town
	var env:Environment=town.env
	var sun:DirectionalLight3D=town.sun
	# At twilight both contributions reach zero before the shadow map is
	# aimed at the opposing moon. No rotation across the horizon is visible.
	# As the sky becomes a diffuse source, soften directional cast shadows.
	# Release the cascades only at zero opacity. Local contact, SSAO and
	# mist remain. During clearing the map is back before shadows emerge.
	sun.shadow_opacity=1.-smoothstep(.76,1.,cloud)
	sun.shadow_enabled=sun.shadow_opacity>0.
	var moon:=y<-.028
	sun.look_at(sun.global_position+(sun_dir if moon else -sun_dir),Vector3.UP)
	if moon:
		sun.light_energy=.26*night*(1.-.87*cloud)*smoothstep(.028,.23,-y)
		sun.light_color=Color("91b7ff")
	else:
		sun.light_energy=direct*lerpf(2.61,2.08,high)
		sun.light_color=Color("ff9d54").lerp(Color("fff1d7"),smoothstep(.0,.43,y)).lerp(Color("c6d9f3"),cloud)
	town.shafts.toward_sun=sun_dir
	town.shafts.enabled=direct>.12
	town.shafts.strength=direct
	var blue:=Color("b0c5f3").lerp(Color("d9e4ff"),day)
	env.ambient_light_color=blue.lerp(Color("cedff2"),cloud*.8)
	env.ambient_light_energy=lerpf(.191,.494,day)+cloud*(.148*day+.063)
	env.background_energy_multiplier=lerpf(.92,.81,day)
	var pupil:=1.
	if _game.audio and not _game.photo.active:
		var sound=_game.audio.space
		pupil+=direct*(.16*sound.shelter+.136*(1.-sound.exposure))
	_iris=pupil if snap or _game.photo.active else lerpf(_iris,pupil,1.-exp(-dt*(2.35 if pupil>_iris else 4.3)))
	env.tonemap_exposure=(.903-.061*high+(.186+.087*rain)*night-.105*weights.w*day)*pow(2.,ev)*_iris
	var mist:=Color("95bce0").lerp(Color("ffd4bc"),warm)
	mist=mist.lerp(Color("b8c9de"),cloud).lerp(Color("426290"),night)
	env.fog_light_color=mist
	env.fog_light_energy=lerpf(.153,.492,day)
	env.fog_sun_scatter=.085*direct
	var dawn:=(1.-smoothstep(.03,.33,absf(y)))*float(hour<12.)
	env.fog_density=.00086+.00037*warm+.00108*dawn+.0039*rain+.0055*snow+.00053*night
	# The wind thickens the horizon beyond the last street. Turning back
	# opens the view toward campus even before the pilot flies home.
	env.fog_sky_affect=.012
	var horizon:=0.
	if not _game.photo.active or _game.flight.active:
		var observer:Vector3=_game.cam.position if _game.flight.active else _game.avatar.position
		if _game.flight.active:
			var aerial:=smoothstep(20.,110.,observer.y)
			env.fog_density+=.00136*aerial
			horizon=smoothstep(10.,73.,observer.y)
			env.fog_sky_affect+=.22*aerial
		var edge:float=_game.boundary.strength(observer)
		if edge>.0:
			var toward:float=-_game.cam.basis.z.dot(_game.boundary.inward(observer))
			var veil:=edge*lerpf(1.,.095,smoothstep(-.42,.88,toward))
			env.fog_density+=.016*veil
			env.fog_sky_affect=lerpf(env.fog_sky_affect,.95,sqrt(veil))
			horizon=maxf(horizon,sqrt(veil))
	if horizon>0. or _aerial_mist:
		_aerial_mist=horizon>0.
		var sky_tint:Color=mist.srgb_to_linear()*(env.fog_light_energy/env.background_energy_multiplier)
		env.sky.sky_material.set_shader_parameter("flight_horizon",Vector4(sky_tint.r,sky_tint.g,sky_tint.b,horizon))
	# Short near-field volume catches real shadow cascades.
	var volume:=_steam*.0054
	env.volumetric_fog_enabled=volume>.000035
	if env.volumetric_fog_enabled:
		env.volumetric_fog_density=volume
		env.volumetric_fog_albedo=Color("c3d8f6").lerp(Color("ffe3ba"),warm*.55)
		env.volumetric_fog_ambient_inject=.253
		env.volumetric_fog_anisotropy=.61
		env.volumetric_fog_length=66.
		env.volumetric_fog_sky_affect=.28
		env.volumetric_fog_temporal_reprojection_enabled=false
		sun.light_volumetric_fog_energy=1.71
	env.glow_intensity=.395+.155*night
	env.adjustment_contrast=1.032-.049*night
	env.glow_hdr_threshold=1.18-.48*night
	env.adjustment_saturation=1.035-.086*cloud-.046*weights.w
	var eye:Vector3=_game.cam.global_position
	_update_lights(eye,night)
	town.doors.after_dark(night)
	_game.tracks.thaw(weights.w,dt,snow)
	_rain.visible=rain+snow>.002
	_rain.position=eye
	_game.swifts.visible=weights.w<.25 and night<.45 and cloud<.35
	town.gates.fountain.visible=weights.w<.76
	town.lotus.visible=weights.y+weights.z>.05
	town.swans.set_climate(weights,air)
	_game.trees.set_climate(weights,air)
	if _game.audio:_game.audio.atmosphere(weights,air,eye,dt)

func _update_lights(eye:Vector3,night:float):
	if night<.003:
		if _last_eye.is_finite():
			_last_eye=Vector3.INF
			for lamp in _pool:lamp.visible=false
		return
	if _last_eye.distance_squared_to(eye)>4.:
		_last_eye=eye
		var nearby:Array[Vector3]=[]
		for point in _lamp_sites:
			if point.distance_squared_to(eye)<90.*90.:nearby.append(point)
		nearby.sort_custom(func(a,b):return a.distance_squared_to(eye)<b.distance_squared_to(eye))
		# Begin the falloff before the first unassigned lamp. The nearest
		# sources keep their full reach in sparsely lit streets.
		_outer_radius=90. if nearby.size()<=_pool.size() else eye.distance_to(nearby[_pool.size()])
		for i in _pool.size():
			var lamp:=_pool[i]
			lamp.visible=i<nearby.size()
			if not lamp.visible:continue
			var p:=nearby[i]
			var height:=1.74 if p in _game.town.annex.lamps else clampf(p.y-Grade.at(p),.5,9.)
			lamp.position=p-Vector3.UP*minf(.42,height*.23)
			lamp.omni_range=2.1+height*1.84
	for lamp in _pool:
		if lamp.visible:
			var d:=eye.distance_to(lamp.position)
			var fade:=1.-smoothstep(maxf(4.,_outer_radius*.59),maxf(5.,_outer_radius-2.6),d)
			lamp.light_energy=night*(.64+.44*lamp.omni_range)*fade
