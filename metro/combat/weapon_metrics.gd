extends RefCounted
## Isolated, stationary-target estimate for the field guide.
const Rules=preload("res://combat/session.gd")
const Program=Rules.Program
const Bestiary=Rules.Bestiary
const DURATION=30
const SECOND=1_000_000
const DUMMY={"kind":Bestiary.ILLUSION,"physical":0,"magic":0,"armor":0}

static func measure(frame:String,kit:Dictionary,trial:Dictionary,charm:int,enhanced:bool,target:String,group:bool)->Dictionary:
	var session=Rules.new()
	session.register_actor(1)
	var actor=session.bind_authority(1)
	for field in ["hp","max_hp","points","capacity","module","cycles","cells"]:
		actor[field]=trial.get(field,actor[field])
	actor.faulted[frame]=trial.get("faulted",{}).get(frame,false)
	# This session only advances recharge. Use integer microseconds for both
	# clocks so a charge due at exactly 30 s lands, but no new attack starts.
	actor.interval=maxi(1,roundi(trial.get("interval",actor.interval)*SECOND))
	actor.elapsed=roundi(trial.get("elapsed",0.0)*SECOND)
	var spec=Bestiary.BOOK.get(target,DUMMY)
	var armor=Bestiary.armor({"spec":spec})
	var targets=3 if group else 1
	var stats={"total":0,"spent":0,"attacks":0,"faults":0}
	var remaining=DURATION*SECOND
	var cache={}
	while remaining>0:
		var charged=frame=="hammer" and enhanced and actor.cells>0
		# Within one measurement these are the only changing inputs to a cast.
		var key=Vector3i(actor.points,int(actor.faulted[frame]),int(charged))
		if not cache.has(key):
			var program=Program.new().run(frame,kit,actor,charm)
			cache[key]=_resolve(frame,program,charged,spec,armor,targets)
		var cast=cache[key]
		var cost:int=actor.points-cast.points
		if stats.attacks==0:
			stats.damage=cast.damage
			stats.cost=cost
			stats.interval=cast.interval
			stats.dps=cast.damage/cast.interval
			stats.efficiency=float(cast.damage)/cost if cost>0 else 0.0
		stats.total+=cast.damage
		stats.spent+=cost
		stats.attacks+=1
		stats.faults+=cast.faults
		actor.faulted[frame]=cast.faults>0
		actor.points=cast.points
		actor.cells+=cast.cell_delta
		if cast.landed:session.basic_landed(1)
		var step=mini(remaining,roundi(cast.interval*SECOND))
		session.advance(step)
		remaining-=step
	stats.points=actor.points
	stats.cells=actor.cells
	stats.sustained=float(stats.total)/DURATION
	return stats

static func _resolve(frame:String,program:Dictionary,charged:bool,spec:Dictionary,armor:int,targets:int)->Dictionary:
	var damage=0
	var cell_delta=0
	for effect in program.effects:
		if frame=="hammer":
			var bonus:int=effect.amp if charged else 0
			var power=Rules.hammer_power(effect.power,Rules.Items.HAMMER_BASE,bonus)
			damage+=targets*_hit(power,effect.school,spec,armor)
			if bonus>0:cell_delta=-1
			elif not charged and effect.key=="chime":cell_delta=1
		else:
			var power=Rules.projectile_power(effect.power,effect.key,spec.kind,effect.fan)
			# All targets are identical. Apply resistance and armor to each hit
			# before multiplying, and halve splash from the pre-mitigation hit.
			var direct=_hit(power,effect.school,spec,armor)
			var splash=0
			if effect.splash and targets>1:
				splash=_hit(Rules.half_power(power),effect.school,spec,armor)
			damage+=(targets if effect.fan else 1)*(direct+(targets-1)*splash)
	return {"damage":damage,"points":program.points,"faults":program.errors.size(),
		"interval":Program.FRAMES[frame].delay+program.extra_delay,
		"cell_delta":cell_delta,"landed":not program.effects.is_empty()}

static func _hit(power:int,school:String,spec:Dictionary,armor:int)->int:
	return power if school=="true" else Rules.after_resist(power,spec[school],armor)
