extends RefCounted
## Single-player adapter for the authority rules. Aim and collision use world
## positions, never the screen coordinates of a particular camera.
const Rules = preload("res://combat/session.gd")
const Program = preload("res://combat/weapon_program.gd")
const LOCAL_ID = 1
const SHOT_HEIGHT = 1.32
const WINDUP = [0.52,0.38,0.86]
const RANGE = [4.6,1.65,12.0]
const RECOVERY = [1.18,0.84,1.52]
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
var error_text := ""
var error_time := 0.0

func _init(game):
	world = game
	rules.register_actor(LOCAL_ID,world.BASE_HP)
	local_actor = rules.bind_authority(LOCAL_ID)

func reset_room():
	bullets.clear()
	waves.clear()
	fields.clear()
	recoil = 0.0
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
		"basic":
			if result.weapon=="hammer":
				world.start_swing()
			else:
				report(result.program)
				if not result.program.effects.is_empty(): fire_gun(result.actor_id,result.program.effects)
		"pulse":
			wave(pos,Rules.PULSE_RADIUS,"pulse")
			for m in targets:
				var powered=local_actor.relics.has("A4") and enemy_rate(m.body.position)<1
				strike(m,result.actor_id,result.power+(2 if powered else 0),"pulse")
		"slow":
			fields[result.actor_id] = {"pos":pos,"time":float(result.power)}
		"heal":
			wave(pos,1.8,"heal")
			world.notify("应急修复 · 生命 +%d"%result.restored,1.6)
		"module":
			world.pause = "pack"
	return true

func hammer():
	var program = rules.hammer_contact(LOCAL_ID)
	report(program)
	swing_reach = 0.0
	var landed := false
	var interrupted=null
	var nearest:=INF
	for effect in program.effects:
		var radius:float = world.loadout.reach() + (Program.EXTRA_REACH if effect.long else 0.0)
		swing_reach = maxf(radius,swing_reach)
		if effect.key=="chime": wave(world.player.position,radius,"chime")
		var targets = visible_targets(radius)
		if targets.is_empty(): continue
		var charged:bool = not landed and world.strikes>0
		var amount:int = effect.power+world.loadout.damage()-1+int(charged)
		for m in targets:
			if local_actor.relics.has("A3") and m.windup>0:
				var distance=world.player.position.distance_squared_to(m.body.position)
				if distance<nearest:
					nearest=distance
					interrupted=m
			strike(m,LOCAL_ID,amount,"hammer",effect.school,effect.key)
		if charged: world.strikes-=1
		landed = true
	if interrupted!=null:
		var origin=interrupted.body.position
		wave(origin,3.0,"pulse")
		for m in world.enemies.duplicate():
			if m!=interrupted and origin.distance_to(m.body.position)<=3.0 and world.plan.clear_path(origin,m.body.position):
				strike(m,LOCAL_ID,1,"hammer","physical","A3")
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
	gun_dir=aim()
	recoil=0.24
	var base:Vector3=world.player.position
	var muzzle:Vector3=world.fire_pose(gun_dir)
	var tip=Vector3(muzzle.x,base.y,muzzle.z)
	var delta:Vector3=world.gun_target()-tip
	# A click inside the barrel should not send the round back at the actor.
	if delta.dot(gun_dir)<0.05:delta=gun_dir*Rules.GUN_RANGE
	var trigger = {"landed":false}
	var reach:Vector3=tip-base
	for i in effects.size():
		var spread = [0,-15,15] if effects[i].fan else [0]
		for angle in spread:
			var b=launch(tip,delta.rotated(Vector3.UP,deg_to_rad(angle)),false,actor_id)
			b.muzzle=muzzle
			b.aim_distance=delta.length()
			b.effect=effects[i]
			b.trigger=trigger
			b.base=base
			b.delay=i*Program.SHOT_GAP
			# Keep range measured from the actor, independent of the pose.
			var along=reach.dot(b.dir)
			b.left=sqrt(Rules.GUN_RANGE*Rules.GUN_RANGE-reach.length_squared()+along*along)-along
			if i==0 and barrel_blocked(b): bullets.erase(b)

# The hand-to-muzzle section must also collide for every delayed round.
func barrel_blocked(b:Dictionary) -> bool:
	return hit_segment(b.base,b.pos,b) or not world.plan.clear_path(b.base,b.pos)

func launch(pos:Vector3, dir:Vector3, hostile:bool, source_id) -> Dictionary:
	if dir.is_zero_approx(): dir = Vector3.FORWARD
	var b={"pos":pos,"dir":dir.normalized(),"hostile":hostile,"source_id":source_id,
		"left":16.0 if hostile else Rules.GUN_RANGE, "speed":9.0 if hostile else 25.0,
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
	if effect.key=="guide" and target.hp==1 and world.strikes>0 and local_actor.relics.has("A2"):
		world.strikes-=1
		strike(target,b.source_id,1,"gun","true","A2")
	if effect.splash:
		wave(pos,Program.SPLASH_RADIUS,"splash")
		for m in world.enemies.duplicate():
			if m==target or pos.distance_to(m.body.position)>Program.SPLASH_RADIUS: continue
			if world.plan.clear_path(pos,m.body.position):
				strike(m,b.source_id,ceili(amount*0.5),"gun",effect.school,effect.key)
	if not b.trigger.landed:
		b.trigger.landed=true
		rules.basic_landed(b.source_id)
	return true

func step_bullet(b:Dictionary,dt:float) -> bool:
	if b.delay>0:
		b.delay-=dt
		if b.delay>0: return false
		dt=-b.delay
		b.delay=0.0
		if barrel_blocked(b): return true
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
						world.strikes+=2
						world.notify("司机的尖嘴钳  /  强击电芯 +2")
				return true
		if crosses(a,end,world.player.position,0.58) and world.plan.clear_path(a,world.player.position):
			world.hurt_player(b.source_id)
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

func begin_windup(m:Dictionary, diff:Vector3):
	m.sprite.face(diff)
	m.sprite.pose("windup",0.0)
	m.windup = WINDUP[m.kind]
	m.aim = world.player.position

func resolve_windup(m:Dictionary):
	m.cooldown = RECOVERY[m.kind]
	m.sprite.pose("strike",0.0)
	var pos:Vector3 = m.body.position
	var player_pos:Vector3 = world.player.position
	match m.kind:
		0:
			m.lunge = m.aim-pos
		1:
			if m.aim.distance_to(player_pos)<1.6 and pos.distance_to(player_pos)<2.35 and world.plan.clear_path(pos,player_pos):
				world.hurt_player(m.combat_id)
		2:
			launch(pos,m.aim-pos,true,m.combat_id)

func lunge(m:Dictionary, dt:float):
	var from:Vector3 = m.body.position
	var step:Vector3 = m.lunge.limit_length(18.0*dt)
	var end:Vector3 = world.plan.move_actor(from,step)
	m.body.position = end
	m.lunge -= step
	if m.has("unit"): m.unit.pos = end
	m.sprite.pose("strike",1.0-clampf(m.lunge.length()/RANGE[0],0,1))
	if not end.is_equal_approx(from+step): m.lunge = Vector3.ZERO
	if crosses(from,end,world.player.position,0.85) and world.plan.clear_path(end,world.player.position):
		world.hurt_player(m.combat_id)
		m.lunge = Vector3.ZERO
