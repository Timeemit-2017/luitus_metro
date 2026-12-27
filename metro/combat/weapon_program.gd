extends RefCounted
## A single trigger pull. Preview and authority run the same interpreter.
## Only the returned balance and effects are committed by the caller.
const WEAPONS = ["hammer", "gun", "switch"]
const FRAMES = {
	"hammer":{"name":"维修锤", "delay":0.42, "amplifier":0, "lanes":[[0,1,2]]},
	"gun":{"name":"力场枪", "delay":0.55, "lanes":[[0,1,2,3,4]]},
	"switch":{"name":"道岔枪", "delay":0.70, "gate":0, "lanes":[[1,2],[3,4]], "join":[5]}
}
const VERB = "谓词"
const MOD = "定语"
const TEST = "条件"
const LOOP = "循环"
const CARDS = {
	"swing":{"name":"挥击","type":VERB,"for":"hammer","cost":0,"power":10,"school":"physical","tip":"对锤击范围内无遮挡的怪物各造成 10 点基础物理伤害"},
	"smash":{"name":"重锤","type":VERB,"for":"hammer","cost":1,"power":30,"school":"physical","tip":"对锤击范围内无遮挡的怪物各造成 30 点基础物理伤害"},
	"chime":{"name":"谐振","type":VERB,"for":"hammer","cost":1,"power":30,"school":"magic","tip":"30 点基础法术伤害，普通锤击命中获得 1 枚电芯","guide":"范围内无遮挡的怪物各受 30 点基础法术伤害。普通锤击命中时每锤获得 1 枚电芯。"},
	"guide":{"name":"引导弹","type":VERB,"for":"gun","cost":0,"power":10,"school":"magic","tip":"造成 10 点基础法术伤害，直击能量体时增加 20 点","guide":"造成 10 点基础法术伤害。直击能量体时先增加 20 点，再计算群攻和溅射的伤害。"},
	"round":{"name":"普通子弹","type":VERB,"for":"gun","cost":1,"power":30,"school":"physical","tip":"发射 1 枚子弹，造成 30 点基础物理伤害"},
	"info":{"name":"信息子弹","type":VERB,"for":"gun","cost":1,"power":40,"school":"magic","tip":"发射 1 枚子弹，造成 40 点基础法术伤害"},
	"true":{"name":"真伤子弹","type":VERB,"for":"gun","cost":2,"power":40,"school":"true","tip":"造成 40 点基础真实伤害，忽略抗性和护甲","guide":"造成 40 点基础真实伤害。子弹可被掩体挡住，但会忽略物理抗性、法术抗性和护甲。"},
	"splash":{"name":"溅射","type":MOD,"for":"gun","tip":"溅射半径 2.6 米，伤害减半后按 10 点向上取整","guide":"波及直击目标周围 2.6 米内无遮挡的其他怪物。整十伤害减半后按 10 点向上取整。"},
	"fan":{"name":"群攻","type":MOD,"for":"gun","tip":"三向散射，每发伤害减半后按 10 点向上取整","guide":"3 枚子弹相邻夹角为 15°，技力只扣 1 次。整十伤害减半后按 10 点向上取整。"},
	"long":{"name":"长柄","type":MOD,"for":"hammer","tip":"本段锤击半径增加 1.75 米","guide":"本段锤击半径增加 1.75 米。装备伸缩锤柄时，半径从 4 米增至 5.75 米。"},
	"boost":{"name":"加压","type":MOD,"tip":"受修饰的谓词多消耗 1 点技力，基础伤害增加 20 点"},
	"ready":{"name":"有余量","type":TEST,"tip":"当前技力至少为 1 点","guide":"当前技力至少为 1 点。条件成立后，若技力不足以执行支路中的谓词，仍会报错。"},
	"full":{"name":"满载","type":TEST,"tip":"当前技力等于技力上限"},
	"low":{"name":"背水","type":TEST,"tip":"当前生命值不超过生命上限的一半"},
	"follow":{"name":"补射","type":TEST,"tip":"本次攻击已成功执行至少 1 个谓词，无需命中","guide":"本次攻击已成功执行过谓词，无需命中。道岔枪首槽最先判定，此条件在该槽始终不成立。"},
	"faulted":{"name":"上次报错","type":TEST,"tip":"这把武器上次攻击发生过报错，包括已旁路的报错","guide":"这把武器上次攻击发生过报错，包含旁路夹跳过的报错。每把武器独立记录。"},
	"wounded":{"name":"伤后应答","type":TEST,"tip":"当前生命值低于生命上限"},
	"twice":{"name":"双发","type":LOOP,"count":2,"tip":"下一个完整表达式共执行 2 次，每次单独结算技力","guide":"下一个完整表达式共执行 2 次。每次重新判断条件，按实际执行的谓词消耗技力。"},
	"thrice":{"name":"三发","type":LOOP,"count":3,"tip":"下一个完整表达式共执行 3 次，每次单独结算技力","guide":"下一个完整表达式共执行 3 次。每次重新判断条件，按实际执行的谓词消耗技力。"},
	"while":{"name":"条件循环","type":LOOP,"tip":"每轮判断下一张条件牌，条件成立时执行其支路","guide":"每轮判断条件，成立则执行子槽，否则继续主路。未消耗技力且条件仍成立时触发死循环报错。"}
}
const EXAMPLES = {
	"hammer":[
		["基础挥击",["swing","",""]],
		["受伤反击",["wounded","swing",""],{0:"chime"}],
		["长柄重锤",["long","smash",""]]
	],
	"gun":[
		["标准引导",["guide","","","",""]],
		["保底溅射",["splash","ready","guide","",""],{1:"info"}],
		["用完再停",["while","ready","guide","",""],{1:"round"}],
		["过载连射",["thrice","round","guide","",""]],
		["循环故障",["while","ready","round","",""],{1:"guide"}]
	],
	"switch":[
		["余量追击",["ready","splash","info","guide","",""]],
		["满载贯通",["full","true","","guide","",""]],
		["双路齐射",["","fan","round","splash","info",""]],
		["故障补射",["faulted","guide","","info","",""]]
	]
}
const CHARMS = ["未佩戴", "旁路夹", "回收保险"]
const CHARM_TIPS = ["报错时停止本次攻击", "首次技力不足或空指针时跳过当前表达式", "报错停机，退回本次已花的 1 点技力"]
const ERRORS = {"points":"技力不足","null":"空指针","condition":"条件缺失","cycle":"死循环","limit":"超出执行上限"}
const MAX_STEPS = 64
const MAX_EFFECTS = 8
const EXTRA_DELAY = 0.12
const SHOT_GAP = 0.09
const SPLASH_RADIUS = 2.6
const EXTRA_REACH = 1.75

static func example(frame:String, index:=0) -> Dictionary:
	var sample = EXAMPLES[frame][index]
	return {"slots":sample[1].duplicate(), "sockets":sample[2].duplicate() if sample.size()>2 else {}}

static func defaults(training:=false) -> Dictionary:
	var kits = {}
	for frame in WEAPONS: kits[frame] = example(frame)
	if not training:
		kits.switch.slots[1]="round"
		kits.switch.slots[2]=""
	return kits

static func is_condition(key:String) -> bool:
	return CARDS.has(key) and CARDS[key].type==TEST

static func has_socket(frame:String, slot:int, key:String) -> bool:
	return is_condition(key) and FRAMES[frame].get("gate",-1)!=slot

static func allowed(frame:String, slot:int, child:bool, key:String) -> bool:
	if key=="": return true
	if not CARDS.has(key): return false
	var card = CARDS[key]
	if FRAMES[frame].get("gate",-1)==slot: return not child and is_condition(key)
	if child and card.type!=VERB: return false
	return not card.has("for") or card["for"]==("hammer" if frame=="hammer" else "gun")

static func amplify_bonus(key:String) -> int:
	if key=="" or not allowed("hammer",FRAMES.hammer.amplifier,false,key): return 0
	return 20 if key=="smash" else 10

static func valid(frame:String, kit:Dictionary) -> bool:
	if not FRAMES.has(frame) or not (kit.get("slots") is Array and kit.get("sockets") is Dictionary): return false
	var layout=FRAMES[frame]
	var count:int=int(layout.has("gate"))+layout.get("join",[]).size()
	for lane in layout.lanes: count+=lane.size()
	if kit.slots.size()!=count: return false
	for i in kit.slots.size():
		if not kit.slots[i] is String or not allowed(frame,i,false,kit.slots[i]): return false
	for i in kit.sockets:
		if not i is int or i<0 or i>=kit.slots.size() or not has_socket(frame,i,kit.slots[i]): return false
		if not kit.sockets[i] is String or not allowed(frame,i,true,kit.sockets[i]): return false
	return true

var _kit:Dictionary
var _actor:Dictionary
var _charm:int
var _previous_fault:bool
var _result:Dictionary
var _stopped:bool

func run(frame:String, kit:Dictionary, actor:Dictionary, charm:int) -> Dictionary:
	_actor = actor
	_kit = kit
	_charm = charm
	_previous_fault = actor.get("faulted",{}).get(frame,false)
	_stopped = false
	_result = {"points":actor.points,"effects":[],"errors":[],"visited":[],"branches":[],"steps":0,"refund":0}
	var layout = FRAMES[frame]
	var extra := true
	if layout.has("gate"):
		var gate = kit.slots[layout.gate]
		_result.visited.append(layout.gate)
		if gate!="": extra = _test(gate)
	# The switch's upper lane is its built-in extra branch. The lower
	# lane and the join remain on the original path in either case.
	for i in layout.lanes.size():
		if i!=0 or extra: _lane(layout.lanes[i],layout.get("amplifier",-1))
	if layout.has("join") and kit.slots[layout.join[0]]!="": _lane(layout.join)
	_result.extra_delay = maxi(0,_result.effects.size()-1)*EXTRA_DELAY
	return _result

func _test(key:String) -> bool:
	match key:
		"ready": return _result.points>0
		"full": return _result.points==_actor.capacity
		"low": return _actor.hp*2<=_actor.max_hp
		"follow": return not _result.effects.is_empty()
		"faulted": return _previous_fault
		"wounded": return _actor.hp<_actor.max_hp
	return false

func _fault(code:String, slot:int, child:=false) -> bool:
	var bypass = _charm==1 and _result.errors.is_empty() and code in ["points","null"]
	var where = "%d%s"%[slot+1,"子" if child else ""]
	_result.errors.append({"code":code,"slot":slot,"child":child,"bypassed":bypass,
		"text":"槽 %s · %s%s"%[where,ERRORS[code],"（已旁路）" if bypass else ""]})
	_stopped = not bypass
	if _charm==2 and _result.points<_actor.points:
		_result.points+=1
		_result.refund=1
	return false

func _lane(path:Array, amplifier:=-1):
	var last = path.size()-1
	while last>0 and _kit.slots[path[last]]=="": last-=1
	var pos := 0
	while pos<=last and not _stopped:
		var expr = _read(path,pos)
		var first = _result.effects.size()
		_eval(expr,{})
		# Only the first effect produced inside this complete expression qualifies.
		# A false guard or bypass must not pass the bonus to the next expression.
		if expr.slot==amplifier and _result.effects.size()>first:
			_result.effects[first].amp=amplify_bonus(expr.key)
		pos = expr.after

# Parse only within one physical lane. Missing operands remain inert until
# evaluated, so a false guard can skip an empty socket without a fault.
func _read(path:Array, pos:int) -> Dictionary:
	var slot = path[mini(pos,path.size()-1)]
	var key = _kit.slots[slot] if pos<path.size() else ""
	var expr = {"slot":slot,"key":key,"after":pos+1}
	if key=="" or CARDS[key].type==VERB: return expr
	if is_condition(key):
		expr.body = {"slot":slot,"key":_kit.sockets.get(slot,""),"child":true}
		return expr
	if key=="while":
		expr.test = _kit.slots[path[pos+1]] if pos+1<path.size() else ""
		if not is_condition(expr.test): return expr
		expr.test_slot = path[pos+1]
		expr.after = pos+2
		expr.body = {"slot":expr.test_slot,"key":_kit.sockets.get(expr.test_slot,""),"child":true}
		return expr
	expr.body = _read(path,pos+1)
	expr.after = expr.body.after
	return expr

func _eval(expr:Dictionary, mods:Dictionary) -> bool:
	var slot:int = expr.slot
	var key:String = expr.key
	_result.steps+=1
	if _result.steps>MAX_STEPS: return _fault("limit",slot)
	if slot not in _result.visited: _result.visited.append(slot)
	if expr.get("child",false) and slot not in _result.branches: _result.branches.append(slot)
	if key=="": return _fault("null",slot,expr.get("child",false))
	var card = CARDS[key]
	match card.type:
		VERB:
			if _result.effects.size()>=MAX_EFFECTS: return _fault("limit",slot)
			var cost:int = card.cost + int(mods.has("boost"))
			if cost>_result.points: return _fault("points",slot,expr.get("child",false))
			_result.points-=cost
			_result.effects.append({"key":key,"slot":slot,"school":card.school,"cost":cost,"amp":0,
				"power":card.power+(20 if mods.has("boost") else 0), "splash":mods.has("splash"),
				"fan":mods.has("fan"),"long":mods.has("long")})
		MOD:
			var scoped = mods.duplicate()
			scoped[key] = true
			return _eval(expr.body,scoped)
		TEST:
			if _test(key): return _eval(expr.body,mods)
		LOOP:
			if key=="while":
				if not is_condition(expr.test): return _fault("condition",slot)
				if expr.test_slot not in _result.visited: _result.visited.append(expr.test_slot)
				while _test(expr.test):
					var before:int = _result.points
					if not _eval(expr.body,mods): return false
					# None of the current guards can turn false without a
					# spend. Hits and recharge occur after interpretation.
					if _result.points==before and _test(expr.test): return _fault("cycle",slot)
			else:
				for i in card.count:
					if not _eval(expr.body,mods): return false
	return true
