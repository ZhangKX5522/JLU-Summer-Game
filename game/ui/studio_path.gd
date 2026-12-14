extends RefCounted
## One normalized timeline drives the preview and the exported movie.
## Monotone cubic interpolation avoids the overshoot of a plain Catmull
## spline at a tight corner. Angles unwrap and focus travels in log space.
enum Mode { DAY, YEAR, KEYS }
const MODES:=["昼夜","四季","运镜"]
const CAPACITY:=6
const DURATIONS:=[3,6,10,15]
const HEIGHTS:=[720,1080,2160]
const FPS:=24
var keys:Array[Dictionary]=[]
var selected:=-1
var mode:=Mode.DAY
var duration_index:=1
var resolution_index:=0

func add(state:Dictionary)->bool:
	if keys.size()>=CAPACITY:return false
	keys.append(state.duplicate())
	selected=keys.size()-1
	mode=Mode.KEYS
	return true

func erase():
	if selected<0:return
	keys.remove_at(selected)
	selected=mini(selected,keys.size()-1)

static func _slope(a:float,b:float)->float:
	return 2.*a*b/(a+b) if a*b>0. else 0.

func _curve(name:String,i:int,t:float,period:=0.,log_scale:=false)->float:
	var a:float=keys[maxi(i-1,0)][name]
	var b:float=keys[i][name]
	var c:float=keys[i+1][name]
	var d:float=keys[mini(i+2,keys.size()-1)][name]
	if period>0.:
		a=b+wrapf(a-b,-period*.5,period*.5)
		var step:=wrapf(d-c,-period*.5,period*.5)
		c=b+wrapf(c-b,-period*.5,period*.5)
		d=c+step
	if log_scale:
		a=log(a)
		b=log(b)
		c=log(c)
		d=log(d)
	var start:=_slope(b-a,c-b)
	var end:=_slope(c-b,d-c)
	var value:=lerpf(b,c,t*t*(3.-2.*t))+t*(1.-t)*((1.-t)*start-t*end)
	return exp(value) if log_scale else value

static func _weather(state:Dictionary)->Vector2:
	return Vector2(float(state.weather==1),float(state.weather==2))

static func _season(id:int)->Vector4:
	var result:=Vector4.ZERO
	result[id]=1.
	return result

func frame(normalized:float,base:Dictionary)->Dictionary:
	var p:=clampf(normalized,0.,1.)
	var result:=base.duplicate()
	result["blend"]=_season(base.season)
	result["rain_snow"]=_weather(base)
	if mode==Mode.DAY:
		result.hour=fposmod(base.hour+p*24.,24.)
	elif mode==Mode.YEAR:
		var stage:=p*4.
		var left:=(int(base.season)+floori(stage))%4
		var right:=(left+1)%4
		var mix_amount:=smoothstep(.12,.88,fposmod(stage,1.))
		result.season=left if mix_amount<.5 else right
		result.blend=_season(left).lerp(_season(right),mix_amount)
		if result.weather==2 and result.season!=3:result.weather=0
	elif keys.size()>=2:
		var stage:=p*(keys.size()-1)
		var i:=mini(floori(stage),keys.size()-2)
		var t:=stage-i
		var mix_amount:=smoothstep(0.,1.,t)
		var a:=keys[i]
		var b:=keys[i+1]
		for param in ["x","y","z","pitch","roll","ev","blur","wetness","clearing"]:
			result[param]=_curve(param,i,t)
		for param in ["focal","depth","aperture"]:
			result[param]=_curve(param,i,t,0.,true)
		result.yaw=_curve("yaw",i,t,TAU)
		result.hour=fposmod(_curve("hour",i,t,24.),24.)
		result.season=a.season if mix_amount<.5 else b.season
		result.weather=a.weather if mix_amount<.5 else b.weather
		result.blend=_season(a.season).lerp(_season(b.season),mix_amount)
		result.rain_snow=_weather(a).lerp(_weather(b),mix_amount)
	return result
