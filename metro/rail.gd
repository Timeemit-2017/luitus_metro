extends RefCounted

const NAMES = ["望海台","研究中心","星湖里","白石公园","市立医院","旧港口"]
const EN = ["WANGHAITAI","RESEARCH CENTER","XINGHULI","BAISHI PARK","CITY HOSPITAL","OLD PORT"]
# Reference topology used only by the original campaign regression and capture.
const CLASSIC_ROUTES = [[0,1,3,2],[2,4,1,5]]
const COLORS = [Color("ff8078"),Color("ffad4c"),Color("53d6c0")]
const CODES = ["03","02","01"]
# Two trains a half-lap apart per track. At hubs both lines share a
# boarding window, so changing platforms never creates a shorter gap.
const STEP = 168.0
const DWELL = 18.0
const DOOR_TIME = 0.72
const PERIOD = STEP*2
const REVERSE_DELAY = STEP
const STAGE_TIME = 1800.0
const LIMIT = 3*STAGE_TIME
var offsets = [12.0,12.0+STEP,12.0]
# Area 2 already belongs to the concourse in saved room scenes.
const PLATFORMS = [0,1,9]
enum Layout { CLASSIC, LOOPS, CORRIDOR, CROSS }
enum Role { NORMAL, BATTLE, RADIO, TRADE, MARKET, RESCUE }
const HINTS=["","闸外有成群的脚步声","广播在反复呼叫","有人在清点货箱","柜灯成排亮着","隧道口挂着救援灯"]
const DEALERS=["巡线员阿梁","跑商的老陈","护工小江"]
var seed_id=0
var layout=Layout.CLASSIC
var routes=CLASSIC_ROUTES.duplicate(true)
var slots=[1,2,0,3,4,5]
var roles=[0,0,0,0,0,0]
var rescue=0
var rescue_line=0
var dealer=0

static func line_for(area:int) -> int:
	return PLATFORMS.find(area)

static func shuffled(values:Array,rng:RandomNumberGenerator) -> Array:
	var order=values.duplicate()
	for i in range(order.size()-1,0,-1):
		var j=rng.randi_range(0,i)
		var tmp=order[i]
		order[i]=order[j]
		order[j]=tmp
	return order

func generate(run_seed:int):
	seed_id=run_seed
	var rng=RandomNumberGenerator.new()
	rng.seed=run_seed+19271
	layout=rng.randi_range(Layout.LOOPS,Layout.CROSS)
	# Two distinct hubs connect the two branches. Keep the departure on 03.
	slots=shuffled(range(NAMES.size()),rng)
	if slots.find(0)>=4:
		var j=rng.randi_range(0,3)
		slots[slots.find(0)]=slots[j]
		slots[j]=0
	var a=slots[0]
	var b=slots[1]
	var u=slots[2]
	var v=slots[3]
	var w=slots[4]
	var x=slots[5]
	if layout==Layout.CORRIDOR:
		routes=[[a,u,v,b],[a,b,x,w]]
	else:
		routes=[[a,u,b,v],[a,w,b,x]]
		if layout==Layout.CROSS:routes.append([a,u,v,w])
	for route in routes:
		if rng.randi()%2:route.reverse()
		for i in rng.randi_range(0,3):route.append(route.pop_front())
	# Independent streams keep event assignments stable if layout retries change.
	rng.seed=run_seed+37153
	var pool=shuffled([Role.RADIO,Role.TRADE,Role.MARKET],rng)
	var first=pool.pop_back()
	pool.append_array([Role.BATTLE,Role.BATTLE,Role.RESCUE])
	roles=[first]+shuffled(pool,rng)
	rescue=roles.find(Role.RESCUE)
	var usable=lines_at(rescue)
	rescue_line=usable[rng.randi_range(0,usable.size()-1)]
	dealer=rng.randi_range(0,DEALERS.size()-1)

func lines_at(station:int) -> Array:
	var result=[]
	for i in routes.size():
		if station in routes[i]:result.append(i)
	return result

func primary(station:int) -> int:
	return lines_at(station)[0]

func shelter_neighbor() -> int:
	var path=routes[rescue_line]
	return path[(path.find(rescue)+1)%path.size()]

func rescue_hint() -> String:
	return NAMES[rescue]+" · "+CODES[rescue_line]+" 线上轨往"+NAMES[shelter_neighbor()]

# One record per physical train for the network view. The same identifiers
# and arrival calculation drive on-platform boarding and cabin movement.
func positions(t:float) -> Array:
	var active=[]
	for line in routes.size():
		for track in 2:
			for station in routes[line]:
				var trip=service(station,line,track,t)
				if trip.arrival>t:trip=service(station,line,track,trip.arrival-PERIOD+0.01)
				var age=t-trip.arrival
				if age>=STEP:continue
				trip.from_stop=station
				trip.progress=clampf((age-DWELL)/(STEP-DWELL),0,1)
				active.append(trip)
	return active

# Both the outside model and the cabin read the same timetable, even
# when the player skips time, boards mid-stop, or rotates the camera.
static func door_fraction(age:float) -> float:
	return smoothstep(0.0,DOOR_TIME,minf(age,DWELL-age))

static func can_pass(age:float) -> bool:
	return door_fraction(age)>=0.5-0.00001

static func clock(t:float) -> String:
	var s = posmod(floori(t)+81000,86400)
	return "%02d:%02d:%02d" % [s/3600,s/60%60,s%60]

static func duration(t:float) -> String:
	var s = ceili(maxf(0,t))
	return "%02d:%02d" % [s/60,s%60]

# Track 0 is the far (upper) rail, track 1 runs the reverse loop.
func service(station:int,line:int,track:int,t:float) -> Dictionary:
	var route = routes[line]
	var index = route.find(station)
	assert(index>=0)
	var dir = 1-2*track
	var origin = offsets[line] + track*REVERSE_DELAY + STEP*posmod(index*dir,route.size())
	var trip = floori((t-origin)/PERIOD)
	var arrival = origin+trip*PERIOD
	if t>=arrival+DWELL:
		trip += 1
		arrival += PERIOD
	return {"line":line,"track":track,"id":(3-line)*100+1+2*track+posmod(trip,2),
		"previous":route[posmod(index-dir,route.size())],"next":route[posmod(index+dir,route.size())],"arrival":arrival,"left":arrival+DWELL-t}

func trains(station:int,t:float,line_filter:=-1) -> Array:
	var out = []
	for line in lines_at(station):
		if line_filter>=0 and line_filter!=line:continue
		for track in 2:out.append(service(station,line,track,t))
	return out

func electricity(station:int,t:float,line_filter:int) -> bool:
	for s in trains(station,t,line_filter):
		if s.arrival-t<=2.5 or s.arrival-t>PERIOD-DWELL-1.4:return true
	return false
