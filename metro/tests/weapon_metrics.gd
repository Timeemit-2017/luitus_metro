extends SceneTree
## godot --headless --path metro --script res://tests/weapon_metrics.gd
const Metrics=preload("res://combat/weapon_metrics.gd")
const Rules=preload("res://combat/session.gd")
const Program=Rules.Program
const Bestiary=Rules.Bestiary
var trial:Dictionary

func measure(slots:Array,options:={})->Dictionary:
	var frame={3:"hammer",5:"gun",6:"switch"}[slots.size()]
	var kit={"slots":slots,"sockets":options.get("sockets",{})}
	assert(Program.valid(frame,kit))
	var actor=trial.duplicate(true)
	actor.merge(options.get("actor",{}),true)
	return Metrics.measure(frame,kit,actor,options.get("charm",0),options.get("enhanced",false),
		options.get("target",""),options.get("group",false))

func basic():
	var a=measure(["swing","",""])
	assert(a.damage==10 and a.cost==0 and a.efficiency==0 and is_equal_approx(a.interval,0.42))
	assert(is_equal_approx(a.dps,10/0.42) and a.sustained==24.0 and a.total==720)
	assert(a.attacks==72 and a.faults==0 and a.cells==3 and a.points==2 and a.spent==0)
	a=measure(["","guide","","guide","","guide"])
	assert(a.damage==30 and is_equal_approx(a.interval,0.94) and a.attacks==32 and a.total==960)
	a=measure(["thrice","round","guide","",""],{"charm":2,"actor":{"module":4}})
	assert(a.damage==60 and a.cost==1 and a.efficiency==60.0 and is_equal_approx(a.interval,0.67))
	assert(a.attacks==45 and a.total==2700 and a.faults==45 and a.spent==45 and a.points==2)
	a=measure(["round","true","","",""],{"charm":2})
	assert(a.damage==30 and a.cost==0 and a.efficiency==0 and a.spent==0 and a.faults==55)
	print("PASS first cast, free hits, branch join, cooldown, refunds and hit recharge")

func targets():
	var rules=Rules.new()
	rules.register_actor(1)
	for species in Bestiary.BOOK:
		var spec=Bestiary.BOOK[species]
		var dummy={"combat_id":"test","hp":1000,"kind":spec.kind,"spec":spec,"resists":spec}
		for key in ["guide","round","info","true"]:
			var card=Program.CARDS[key]
			var base=Rules.projectile_power(card.power,key,spec.kind,false)
			var hit=rules.damage(1,dummy,base,"gun",card.school,key)
			assert(measure([key,"","","",""],{"target":species}).damage==hit.amount)
	var fan=["fan","splash","guide","",""]
	assert(measure(fan,{"target":"arc"}).damage==20)
	assert(measure(fan,{"target":"arc","group":true}).damage==120)
	assert(measure(["splash","round","","",""],{"target":"gate","group":true}).damage==40)
	assert(measure(["fan","splash","round","",""],{"target":"gate","group":true}).damage==90)
	assert(measure(["splash","true","","",""],{"target":"gate","group":true}).damage==80)
	assert(measure(["info","","","",""],{"group":true}).damage==40)
	print("PASS all bestiary resistances against live hits, resonance, individual armor, spread and splash")

func recovery():
	var round_kit=["round","","","",""]
	# The double refill caps SP, so the next timer only starts when the
	# following trigger spends a point. No partial time is banked while full.
	# module, capacity, interval, initial SP, cycle, spent, final SP
	for row in [[0,2,5,2,0,7,1],[1,2,3,2,0,11,1],[2,3,5,3,0,8,1],
			[3,2,5,2,0,8,0],[3,2,5,0,3,7,0],[4,2,5,1,0,55,1],[4,2,5,0,0,0,0]]:
		var actor={"module":row[0],"capacity":row[1],"interval":row[2],
			"points":row[3],"cycles":row[4]}
		var a=measure(round_kit,{"actor":actor})
		assert(a.attacks==55 and a.spent==row[5] and a.total==row[5]*30 and a.points==row[6],str(row,a))
		assert(a.faults==55-row[5])
	var early=measure(round_kit,{"actor":{"points":0,"elapsed":4.45}})
	assert(early.damage==0 and early.spent==6 and early.points==0)
	var drain=measure(["twice","round","","",""],{"group":true,"actor":{"module":4}})
	assert(drain.cost==2 and drain.spent==56 and drain.faults==54 and drain.points==1)
	# 70 swings and 5 extra effects take exactly 30 s. The sixth charge at
	# the boundary is included in the balance, not spent on a 71st swing.
	var edge=measure(["ready","smash",""],{"sockets":{0:"swing"},"actor":{"points":0}})
	assert(edge.attacks==70 and edge.total==200 and edge.spent==5 and edge.points==1)
	print("PASS five recharge modules, elapsed time, cycles, one recharge per burst and exact 30 s cutoff")

func faults():
	var kit=["faulted","round","","",""]
	var opts={"actor":{"points":0,"module":4},"sockets":{0:"guide"}}
	var a=measure(kit,opts)
	assert(a.damage==0 and a.faults==2 and a.total==1610 and a.spent==53)
	opts.actor.faulted={"gun":true}
	a=measure(kit,opts)
	assert(a.damage==10 and a.faults==1 and a.total==1640 and a.spent==54)
	a=measure(["true","true","","",""],{"charm":1,"actor":{"module":4,"points":0}})
	assert(a.total==0 and a.faults==110 and a.attacks==55)
	a=measure(["while","ready","round","",""],{"sockets":{1:"guide"}})
	assert(a.total==550 and a.faults==55 and a.spent==0)
	a=measure(["","",""])
	assert(a.attacks==72 and a.faults==72 and a.total==0 and a.sustained==0.0)
	print("PASS prior faults, multiple errors per cast, cycle stops and empty slots")

func hammer():
	var a=measure(["twice","swing",""],{"enhanced":true,"group":true})
	assert(a.damage==90 and a.attacks==56 and a.cells==0 and a.total==3450)
	assert(measure(["smash","",""],{"enhanced":true}).damage==50)
	assert(measure(["long","smash",""],{"enhanced":true}).damage==40)
	a=measure(["wounded","swing",""],{"enhanced":true,"sockets":{0:"chime"}})
	assert(a.damage==10 and a.total==720 and a.cells==3)
	a=measure(["low","swing",""],{"enhanced":true,"sockets":{0:"chime"},"actor":{"hp":25}})
	assert(a.damage==50 and a.cost==0 and a.spent==0)
	a=measure(["chime","",""],{"enhanced":true,"actor":{"module":4,"cells":0}})
	assert(a.damage==30 and a.total==2520 and a.cells==0 and a.points==2)
	a=measure(["twice","chime",""],{"group":true,"actor":{"module":4}})
	assert(a.damage==180 and a.cells==3+a.attacks and a.points==1)
	print("PASS first expression bonus, skipped guards, fallback to normal, once-per-swing cells and drain")

func branch_costs():
	var a=measure(["ready","guide","","",""],{"sockets":{0:"round"},"actor":{"points":1}})
	assert(a.damage==40 and a.cost==0 and a.spent==0 and a.total==45*40 and a.faults==0)
	# Independent lanes pay in parallel. Only the smaller balance can fund slot 6.
	a=measure(["full","true","","round","","info"])
	assert(a.damage==70 and a.cost==2 and a.efficiency==35 and a.faults>0)
	a=measure(["full","true","","round","","guide"])
	assert(a.damage==80 and a.cost==2 and a.efficiency==40)
	a=measure(["","info","","true","",""])
	assert(a.damage==80 and a.cost==2 and a.efficiency==40)
	a=measure(["","info","","round","","round"])
	assert(a.damage==100 and a.cost==2 and a.efficiency==50)
	# The same costs on a detached path leave one point on the main lane.
	a=measure(["round","ready","guide","",""],{"sockets":{1:"true"}})
	assert(a.damage==80 and a.cost==1 and a.efficiency==80)
	a=measure(["round","ready","info","",""],{"sockets":{1:"true"}})
	assert(a.damage==110 and a.cost==2 and a.efficiency==55)
	a=measure(["while","ready","guide","",""],{"sockets":{1:"round"}})
	assert(a.damage==70 and a.cost==0 and a.spent==0 and a.total==38*70 and a.faults==0)
	# A socket on an upper lane can pay 2 SP without draining that lane.
	a=measure(["full","ready","","round","","info"],{"sockets":{1:"true"}})
	assert(a.damage==110 and a.cost==2 and a.efficiency==55)
	print("PASS independent condition sockets and loops, minimum SP only at the switch join")

func compare_session(frame:String,kit:Dictionary,charm:int,module:int):
	# Replay uncached attacks on the authority clock against one energy target.
	var live=Rules.new()
	live.register_actor(1)
	assert(live.submit(1,1,"module",module,{"at_bench":true}).ok)
	var actor=live.bind_authority(1)
	actor.weapon="gun"
	actor.gun_frame=frame
	actor.kits[frame]=kit
	actor.charm=charm
	actor.points=1
	actor.elapsed=0.375
	var expected=Metrics.measure(frame,kit,live.snapshot(1),charm,false,"arc",false)
	var spec=Bestiary.BOOK.arc
	var dummy={"combat_id":"arc","hp":100000,"kind":spec.kind,"spec":spec,"resists":spec}
	var time=0.0
	var spent=0
	var faults_seen=0
	while time<30.0:
		var before=actor.points
		var shot=live.submit(1,actor.seq+1,"basic")
		assert(shot.ok)
		spent+=before-actor.points
		faults_seen+=shot.program.errors.size()
		for effect in shot.program.effects:
			var power=Rules.projectile_power(effect.power,effect.key,spec.kind,effect.fan)
			live.damage(1,dummy,power,"gun",effect.school,effect.key)
		if not shot.program.effects.is_empty():live.basic_landed(1)
		var dt=minf(actor.cd.basic,30.0-time)
		live.advance(dt)
		time=snappedf(time+dt,0.01)
	assert(expected.total==100000-dummy.hp and expected.spent==spent and expected.points==actor.points)
	assert(expected.attacks==actor.seq-1 and expected.faults==faults_seen)

func timelines():
	var count=0
	for frame in ["gun","switch"]:
		for i in Program.EXAMPLES[frame].size():
			for charm in Program.CHARMS.size():
				for module in Rules.MODULES.size():
					compare_session(frame,Program.example(frame,i),charm,module)
					count+=1
	print("PASS ",count," full 30-second sessions across gun frames, charms and modules")

func examples():
	var before=trial.duplicate(true)
	var start=Time.get_ticks_usec()
	var count=0
	for frame in Program.WEAPONS:
		for i in Program.EXAMPLES[frame].size():
			var kit=Program.example(frame,i)
			var copy=kit.duplicate(true)
			for target in Bestiary.BOOK.keys()+[""]:
				for group in [true,false]:
					var a=Metrics.measure(frame,kit,trial,0,true,target,group)
					assert(a.total>=a.damage and a.spent>=a.cost and is_equal_approx(a.sustained,a.total/30.0))
					assert(a.points>=0 and a.points<=trial.capacity and a.cells>=0)
					count+=1
			assert(kit==copy)
	assert(trial==before)
	print("PASS immutable snapshots and kits, ",count," example measurements in ",(Time.get_ticks_usec()-start)/1000.0," ms")

func _initialize():
	var rules=Rules.new()
	rules.register_actor(1)
	trial=rules.snapshot(1)
	basic()
	targets()
	recovery()
	faults()
	hammer()
	branch_costs()
	timelines()
	examples()
	quit()
