extends RefCounted
const Rooms=preload("res://rooms.gd")
const Rail=preload("res://rail.gd")
const Bestiary=preload("res://combat/bestiary.gd")
const NAMES=["余震","增援","停电"]
const EVENTS=["清除区域怪物可恢复任务柜供电","全站出现增援，清空一站恢复 20 点生命","应急供电中断，敌人加速，清区可开柜"]
# Same totals across seeds. Type and placement can still vary.
const HALL_COUNTS=[2,4,4,3,3,3]
const WING_COUNTS=[1,3,5,2,3,2]
const ANNEX_COUNTS=[1,2,0,2,2,2]
var network=Rail.new()
var phase=-1
var groups={}
var initial={}
var seed_id=0

# Precompute the roster for every zone, including rooms not visited yet.
# The dictionaries are shared with active actors. Health survives room changes.
func setup(run_seed,rail=null):
	if rail!=null:network=rail
	seed_id=run_seed
	var sample=Rooms.new()
	sample.network=network
	initial.clear()
	for station in 6:
		initial[station]={}
		for line in network.lines_at(station):
			var z=Rail.PLATFORMS[line]
			sample.build(station,z,-1,0,run_seed)
			initial[station][z]=sample.spawns.duplicate(true)
		for z in [Rooms.HALL,Rooms.WING,Rooms.ANNEX]:
			sample.build(station,z,Rail.PLATFORMS[network.primary(station)],0,run_seed)
			initial[station][z]=sample.spawns.duplicate(true)
			if z==Rooms.ANNEX and Bestiary.ANNEXES[station]=="rime":
				# Prefer a validated cold-side spawn without adding a new actor.
				var points=initial[station][z]
				for i in points.size():
					if points[i][0].z<Bestiary.CURTAIN_Z:
						points.push_front(points.pop_at(i))
						break
	start(0)

func start(index):
	phase=index
	groups={}
	var rng=RandomNumberGenerator.new()
	rng.seed=seed_id+index*9941
	for station in initial:
		groups[station]={}
		for z in initial[station]:
			var group=[]
			var count_here=2
			match z:
				Rooms.HALL:count_here=HALL_COUNTS[station]
				Rooms.WING:count_here=WING_COUNTS[station]
				Rooms.ANNEX:count_here=ANNEX_COUNTS[station]
			var hostile=network.roles[station]==Rail.Role.BATTLE
			if hostile and count_here>0:count_here+=2 if z==Rooms.HALL else 1
			if count_here>0:count_here+=index
			if station==0 and index==0 and z in Rail.PLATFORMS:count_here=0
			count_here=mini(count_here,initial[station][z].size())
			var spawns=initial[station][z]
			var ranged=0
			for i in count_here:
				var pair=spawns[i]
				var species=choose_species(station,z,i,pair[1],rng)
				if Bestiary.BOOK[species].kind==Bestiary.ENERGY:
					if ranged>=(1 if index==0 else 2):
						species=Bestiary.BASE[rng.randi_range(0,1)]
					else:
						ranged+=1
				var enemy=unit(pair[0],species)
				enemy.reserve=hostile and z==Rooms.HALL and i>=count_here-2
				group.append(enemy)
			groups[station][z]=group

func choose_species(station:int,z:int,i:int,base:int,rng:RandomNumberGenerator) -> String:
	if i==0:
		if z==Rooms.WING:return Bestiary.WINGS[station]
		if z==Rooms.ANNEX:return Bestiary.ANNEXES[station]
		if phase==2:return "shell"
	if phase==0:
		if station==2 and z in Rail.PLATFORMS and i==1:return "arc"
		return Bestiary.BASE[base]
	if i==1:return "return" if rng.randi_range(0,1)==0 else "gate"
	return Bestiary.BASE[rng.randi_range(0,2)]

func unit(pos:Vector3,species:String) -> Dictionary:
	var spec=Bestiary.BOOK[species]
	return {"pos":pos,"species":species,"kind":spec.kind,"hp":spec.hp,"casts":0}

# Only called at the start of a new all-card trial. Keep the regular room
# ledger so leaving, returning and clearing this room work as in a night run.
func trial_room(species:String) -> Vector2i:
	var station=2
	var zone=Rail.PLATFORMS[network.primary(station)]
	if species in Bestiary.WINGS:
		station=Bestiary.WINGS.find(species)
		zone=Rooms.WING
	elif species in Bestiary.ANNEXES:
		station=Bestiary.ANNEXES.find(species)
		zone=Rooms.ANNEX
	var points=initial[station][zone]
	var pos=points[2 if zone in Rail.PLATFORMS else 0][0]
	var first=unit(pos,species)
	first.reserve=false
	var group=[first]
	if species=="nursery":
		var ally=unit(points[1][0],"scrap")
		ally.reserve=false
		ally.hp=10
		group.append(ally)
	groups[station][zone]=group
	return Vector2i(station,zone)

func count(station,zone=-1):
	var total=0
	for z in groups[station]:
		if zone!=-1 and zone!=z:continue
		for u in groups[station][z]:
			if u.hp>0:total+=1
	return total

func summary(station):
	var parts=PackedStringArray()
	for z in groups[station]:
		var title={0:"03月台",1:"02月台",9:"01月台",Rooms.HALL:"站厅",Rooms.WING:"A "+Rooms.NAMES[station],Rooms.ANNEX:"B "+Rooms.BRANCH_NAMES[station]}[z]
		parts.append(title+" "+str(count(station,z)))
	return "   ·   ".join(parts)
