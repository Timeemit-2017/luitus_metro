extends RefCounted
## Single-player adapter for the authority rules. Aim and collision use world
## positions, never the screen coordinates of a particular camera.
const Rules = preload("res://combat/session.gd")
const Program = preload("res://combat/weapon_program.gd")
const Effects = preload("res://combat/relic_effects.gd")
const LOCAL_ID = 1
const SHOT_HEIGHT = 1.32
const MonsterActions = preload("res://combat/monster_actions.gd")
var monsters:MonsterActions
var rules = Rules.new()
var world
var local_actor: Dictionary
var seq := 0
var bullets: Array = []
var fields: Dictionary = {}
var waves: Array = []
var gun_dir := Vector3.FORWARD
var recoil := 0.0
var swing_reach := 0.0
var amplify_pending := false
var error_text := ""
var error_time := 0.0

func _init(game):
	world = game
	monsters=MonsterActions.new(game)
	rules.register_actor(LOCAL_ID)
	local_actor = rules.bind_authority(LOCAL_ID)

func reset_room():
	monsters.marks.clear()
	bullets.clear()
	waves.clear()
	fields.clear()
	recoil = 0.0
	cancel_swing()
	error_time = 0.0

func state() -> Dictionary:
	return rules.snapshot(LOCAL_ID)

func visible_targets(reach:float) -> Array:
	var start:Vector3 = world.player.position
	var targets = []
	for m in world.enemies:
		if start.distance_to(m.body.position)<=reach and world.plan.clear_path(start,m.body.position):
			targets.append(m)
	return targets

func aim() -> Vector3:
	return world.gun_aim()

func equip(index:int, kits:Dictionary, charm:int) -> bool:
	seq+=1
	var result = rules.submit(LOCAL_ID,seq,"equip",index,{
		"editing":world.pause=="cards","busy":world.winding,"kits":kits,"charm":charm})
	if not result.ok: return false
	world.hit = 0
	world.swing.visible = false
	recoil = 0
	error_time = 0
	return true

func report(program:Dictionary):
	if program.errors.is_empty(): return
	error_time = 2.1
	error_text = "报错  /  %s    已执行 %d 段"%[program.errors.back().text,program.effects.size()]
	if program.refund: error_text+="    退回 1 点"

func input(op:String, choice:int=-1):
	var at_bench:bool = world.pause=="module" and not world.riding.is_empty() and world.enemies.is_empty()
	if op=="module":
		if not at_bench: return false
	elif world.pause!="" or world.waiting>world.t: return false
	var targets = visible_targets(Rules.PULSE_RADIUS) if op=="pulse" else []
	var locked:bool = world.dash>0 or world.winding or world.hit_stop>0
	seq += 1
	var result = rules.submit(LOCAL_ID,seq,op,choice,{
		"busy":op!="module" and locked, "at_bench":at_bench,
		"target":not targets.is_empty()})
	if not result.ok:
		if op!="basic": world.notify(result.reason,1.25)
		return false
	var pos = world.player.position
	match op:
		"hammer","gun":
			world.hit = 0
			world.swing.visible = false
			recoil = 0
		"basic","amplify":
			if result.weapon=="hammer":
				amplify_pending = op=="amplify"
				world.start_swing()
			else:
				report(result.program)
				if not result.program.effects.is_empty(): fire_gun(result.actor_id,result.program.effects)
		"pulse":
			wave(pos,Rules.PULSE_RADIUS,"pulse")
			for m in targets:
				var powered=local_actor.relics.has("A4") and enemy_rate(m.body.position)<1
				strike(m,result.actor_id,result.power+(Effects.A4_BONUS if powered else 0),"pulse")
		"slow":
			fields[result.actor_id] = {"pos":pos,"time":float(result.power)}
		"heal":
			wave(pos,1.8,"heal")
			world.notify("应急修复 · 生命 +%d"%result.restored,1.6)
		"module":
			world.pause = "pack"
	return true

func cancel_swing():
	amplify_pending=false
	rules.cancel_hammer(LOCAL_ID)

func hammer():
	var amplified=amplify_pending
	amplify_pending=false
	var program = rules.hammer_contact(LOCAL_ID)
	report(program)
	swing_reach = 0.0
	var landed := false
	var chime_hit := false
	var interrupted=null
	var nearest:=INF
	for effect in program.effects:
		var radius:float = world.loadout.reach() + (Program.EXTRA_REACH if effect.long else 0.0)
		swing_reach = maxf(radius,swing_reach)
		if effect.key=="chime": wave(world.player.position,radius,"chime")
		var targets = visible_targets(radius)
		if targets.is_empty(): continue
		var bonus:int = effect.amp if amplified and local_actor.cells>0 else 0
		var amount=Rules.hammer_power(effect.power,world.loadout.damage(),bonus)
		for m in targets:
			if local_actor.relics.has("A3") and m.windup>0:
				var distance=world.player.position.distance_squared_to(m.body.position)
				if distance<nearest:
					nearest=distance
					interrupted=m
			strike(m,LOCAL_ID,amount,"hammer",effect.school,effect.key)
		if bonus>0: local_actor.cells-=1
		if effect.key=="chime": chime_hit=true
		landed = true
	if chime_hit and not amplified: local_actor.cells+=1
	if interrupted!=null:
		var origin=interrupted.body.position
		wave(origin,Effects.A3_RADIUS,"pulse")
		for m in world.enemies.duplicate():
			if m!=interrupted and origin.distance_to(m.body.position)<=Effects.A3_RADIUS and world.plan.clear_path(origin,m.body.position):
				strike(m,LOCAL_ID,Effects.A3_DAMAGE,"hammer","physical","A3")
	if landed: rules.basic_landed(LOCAL_ID)

func strike(m:Dictionary, id:int, amount:int, source:String, school:="", card:=""):
	var event = rules.damage(id,m,amount,source,school,card)
	if event.is_empty(): return
	if m.has("unit"): m.unit.hp = event.hp
	var diff:Vector3 = m.body.position-world.player.position
	world.hit_feedback(m,diff.normalized() if diff.length()>0.01 else world.facing,event.amount,event.school)
	if event.lethal: world.defeat(m,event)

func wave(pos:Vector3, radius:float, style:String):
	waves.append({"pos":pos,"radius":radius,"style":style,"age":0.0})

func fire_gun(actor_id:int, effects:Array):
	var trigger = {"landed":false}
	for i in effects.size():
		# The program and its costs are final. Only the firing pose and aim
		# wait for release. All pellets of one effect share one live sample.
		var effect:Dictionary=effects[i].duplicate()
		var volley={}
		var spread = [0,-15,15] if effect.fan else [0]
		for angle in spread:
			var b=launch(Vector3.ZERO,Vector3.FORWARD,false,actor_id)
			b.effect=effect
			b.trigger=trigger
			b.volley=volley
			b.angle=deg_to_rad(angle)
			b.delay=i*Program.SHOT_GAP
			if i==0 and _release_round(b,0.0): bullets.erase(b)

func _release_round(b:Dictionary,age:float) -> bool:
	var volley:Dictionary=b.volley
	if volley.is_empty():
		gun_dir=aim()
		recoil=maxf(0.0,0.24-age) if local_actor.weapon=="gun" else 0.0
		var base:Vector3=world.player.position
		var muzzle:Vector3=world.fire_pose(gun_dir)
		var tip=Vector3(muzzle.x,base.y,muzzle.z)
		var delta:Vector3=world.gun_target()-tip
		# A click inside the barrel should not send the round back at the actor.
		if delta.dot(gun_dir)<0.05:delta=gun_dir*Rules.GUN_RANGE
		volley.base=base
		volley.muzzle=muzzle
		volley.tip=tip
		volley.aim_distance=delta.length()
		volley.dir=delta.normalized()
	b.base=volley.base
	b.muzzle=volley.muzzle
	b.pos=volley.tip
	b.aim_distance=volley.aim_distance
	b.dir=volley.dir.rotated(Vector3.UP,b.angle)
	b.from_barrel=true
	b.erase("volley")
	b.erase("angle")
	# Each pellet's range starts at the actor's position at release.
	var reach:Vector3=b.pos-b.base
	var along=reach.dot(b.dir)
	b.left=sqrt(Rules.GUN_RANGE*Rules.GUN_RANGE-reach.length_squared()+along*along)-along
	return barrel_blocked(b)

# The hand-to-muzzle section must also collide for every delayed round.
func barrel_blocked(b:Dictionary) -> bool:
	return hit_segment(b.base,b.pos,b) or not world.plan.clear_path(b.base,b.pos)

func launch(pos:Vector3, dir:Vector3, hostile:bool, source_id) -> Dictionary:
	if dir.is_zero_approx(): dir = Vector3.FORWARD
	var b={"pos":pos,"dir":dir.normalized(),"hostile":hostile,"source_id":source_id,
		"left":Rules.Bestiary.SHOT_RANGE if hostile else Rules.GUN_RANGE, "speed":Rules.Bestiary.SHOT_SPEED if hostile else 25.0,
		"damage":10,"drain":0,
		"muzzle":pos+Vector3.UP*SHOT_HEIGHT,"aim_distance":1.0,"travel":0.0,"delay":0.0}
	bullets.append(b)
	return b

# Both ends of the trail start at the recorded muzzle. The shot reaches the
# cursor plane at the clicked distance, then continues at that height.
static func tracer_point(b:Dictionary,back:float=0.0) -> Vector3:
	var distance=maxf(0,b.travel-back)
	var point:Vector3=b.muzzle+b.dir*distance
	point.y=lerpf(b.muzzle.y,b.pos.y+SHOT_HEIGHT,minf(1.0,distance/b.aim_distance))
	return point

func crosses(a:Vector3,b:Vector3,p:Vector3,r:float) -> bool:
	return Geometry3D.get_closest_point_to_segment(p,a,b).distance_squared_to(p)<=r*r

func enemy_rate(pos:Vector3) -> float:
	for zone in fields.values():
		if zone.pos.distance_to(pos)<=Rules.FIELD_RADIUS: return 0.4
	return 1.0

func hit_segment(a:Vector3,end:Vector3,b:Dictionary) -> bool:
	var target=null
	var nearest:=INF
	for m in world.enemies:
		var center:Vector3=m.body.position
		var d=a.distance_squared_to(center)
		if d<nearest and crosses(a,end,center,0.62*m.body.scale.x) and world.plan.clear_path(a,center):
			target=m
			nearest=d
	if target==null:return false
	var effect:Dictionary=b.effect
	var pos:Vector3=target.body.position
	var amount=Rules.projectile_power(effect.power,effect.key,target.kind,effect.fan)
	strike(target,b.source_id,amount,"gun",effect.school,effect.key)
	if effect.splash:
		wave(pos,Program.SPLASH_RADIUS,"splash")
		for m in world.enemies.duplicate():
			if m==target or pos.distance_to(m.body.position)>Program.SPLASH_RADIUS: continue
			if world.plan.clear_path(pos,m.body.position):
				strike(m,b.source_id,Rules.half_power(amount),"gun",effect.school,effect.key)
	if not b.trigger.landed:
		b.trigger.landed=true
		rules.basic_landed(b.source_id)
	return true

func step_bullet(b:Dictionary,dt:float) -> bool:
	if b.delay>0:
		b.delay-=dt
		# Repeated 90 ms ticks can leave a positive floating-point residue.
		if b.delay>0.00000001: return false
		dt=maxf(0.0,-b.delay)
		b.delay=0.0
		if b.has("volley") and _release_round(b,dt): return true
	var dist:float = minf(b.left,b.speed*dt)
	var a:Vector3 = b.pos
	var end:Vector3 = a+b.dir*dist
	if b.hostile:
		for zone in fields.values():
			if crosses(a,end,zone.pos,Rules.FIELD_RADIUS):
				wave(a,0.65,"absorb")
				if local_actor.relics.has("A1") and not zone.has("disarmed"):
					zone.disarmed=true
					if not local_actor.relics.A1.has(b.source_id):
						local_actor.relics.A1[b.source_id]=true
						world.strikes+=Effects.A1_CELLS
						world.notify("司机的尖嘴钳  /  强击电芯 +%d"%Effects.A1_CELLS)
				return true
		if crosses(a,end,world.player.position,0.58) and world.plan.clear_path(a,world.player.position):
			world.hurt_player(b.source_id,b.damage,b.drain)
			return true
	elif hit_segment(a,end,b):return true
	if not world.plan.clear_path(a,end): return true
	b.pos = end
	b.travel += dist
	b.left -= dist
	return b.left<=0.001

func advance(dt:float):
	rules.advance(dt)
	error_time=maxf(0,error_time-dt)
	for id in fields.keys():
		fields[id].time -= dt
		if fields[id].time<=0: fields.erase(id)
	for fx in waves.duplicate():
		fx.age += dt
		if fx.age>0.38: waves.erase(fx)

func fly(dt:float):
	recoil = maxf(0,recoil-dt)
	for b in bullets.duplicate():
		if b.hostile and world.enemies.is_empty():
			bullets.erase(b)
			continue
		if step_bullet(b,dt): bullets.erase(b)
		if world.hp<=0: return
