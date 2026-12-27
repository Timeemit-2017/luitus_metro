extends RefCounted
const Rooms=preload("res://rooms.gd")
const Rail=preload("res://rail.gd")
const NAMES=["余震","增援","停电"]
const EVENTS=["清除区域怪物可恢复任务柜供电","全站出现增援，清空一站恢复 2 点生命","应急供电中断，敌人加速，清区可开柜"]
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
	for station in 6:
		initial[station]={}
		for line in network.lines_at(station):
			var z=Rail.PLATFORMS[line]
			sample.build(station,z,-1,0,run_seed)
			initial[station][z]=sample.spawns.duplicate(true)
		for z in [Rooms.HALL,Rooms.WING,Rooms.ANNEX]:
			sample.build(station,z,Rail.PLATFORMS[network.primary(station)],0,run_seed)
			initial[station][z]=sample.spawns.duplicate(true)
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
			for i in count_here:
				var pair=initial[station][z][i]
				var kind=pair[1] if index==0 else rng.randi_range(0 if index==1 else 1,2)
				# First visit to the survivors' hub demonstrates the field gun counter.
				if station==2 and z in Rail.PLATFORMS and index==0 and i==1:kind=2
				var enemy=unit(pair[0],kind)
				enemy.reserve=hostile and z==Rooms.HALL and i>=count_here-2
				group.append(enemy)
			groups[station][z]=group

func unit(pos,kind):
	return {"pos":pos,"kind":kind,"hp":[1,2,4][kind]}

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
