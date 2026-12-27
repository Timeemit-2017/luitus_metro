extends RefCounted
## Inventory is the total number of physical copies. Availability is derived
## from the whole draft so moving, swapping and cancelling need no refunds.
const Program=preload("res://combat/weapon_program.gd")
const Rail=preload("res://rail.gd")
const START={"swing":1,"guide":2,"round":1,"ready":1,"splash":1,"twice":1}
const BASIC=["swing","guide","round","ready","splash","twice","smash","long","full","low"]
const ADVANCED=["info","true","chime","fan","boost","follow","faulted","wounded","thrice","while"]

static func used(kits:Dictionary) -> Dictionary:
	var count={}
	for kit in kits.values():
		for key in kit.slots+kit.sockets.values():
			if key!="": count[key]=count.get(key,0)+1
	return count

static func shortage(actor:Dictionary,kits:Dictionary) -> String:
	if actor.training: return ""
	var count=used(kits)
	for key in count:
		if count[key]>actor.inventory.get(key,0): return key
	return ""

static func holders(kits:Dictionary,key:String) -> String:
	var names=PackedStringArray()
	for frame in Program.WEAPONS:
		var kit=kits[frame]
		var n=kit.slots.count(key)+kit.sockets.values().count(key)
		if n>0: names.append(Program.FRAMES[frame].name+("×%d"%n if n>1 else ""))
	return "、".join(names)

static func order(run_seed:int,source:String,pool:Array) -> Array:
	var rng=RandomNumberGenerator.new()
	rng.seed=("%d/%s"%[run_seed,source]).hash()
	return Rail.shuffled(pool,rng)

static func drop(run_seed:int,source:String) -> String:
	return order(run_seed,source,BASIC+ADVANCED)[0]

static func box(run_seed:int,source:String) -> Array:
	var result=[order(run_seed,source+"/basic",BASIC)[0],order(run_seed,source+"/advanced",ADVANCED)[0]]
	for key in order(run_seed,source+"/wild",BASIC+ADVANCED):
		if key not in result:
			result.append(key)
			break
	return result
