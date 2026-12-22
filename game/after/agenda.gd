extends RefCounted
## One timeline for every district. No scene nodes or Callables in the save.
## Order ties by registration order, e.g. weather before a simultaneous show.
var events:Array[Dictionary]=[]

func at(key:String,day:int,minute:float,callback:Callable):
	assert(day>0 and minute>=0. and minute<1440.)
	assert(not events.any(func(e):return e.key==key))
	var time:float=(day-1)*1440.+minute
	var i:=events.size()
	while i>0 and events[i-1].time>time:i-=1
	events.insert(i,{"key":key,"time":time,"callback":callback})

func advance(s,minutes:float):
	if minutes<=0.:return
	var start:float=s.absolute_time()
	var end:=start+minutes
	for event in events:
		if event.time>end:break
		if event.time<=start or s.d.history.has(event.key):continue
		_set_clock(s.d,event.time)
		s.d.history[event.key]=event.time
		event.callback.call(s,s.d.minute)
		s.changed()
	_set_clock(s.d,end)

func _set_clock(data:Dictionary,time:float):
	data.day=int(time/1440.)+1
	data.minute=fposmod(time,1440.)
