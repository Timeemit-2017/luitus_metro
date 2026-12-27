extends RefCounted
## Room-local enemy attacks. World time drives marks already on the floor.
## The individual actor's slowed clock drives movement, telegraphs and lunges.
const Bestiary = preload("res://combat/bestiary.gd")
var world
var marks:Array = []

func _init(game):
	world=game

func dismiss(source_id:String):
	marks=marks.filter(func(mark):return mark.source!=source_id)

func place(m:Dictionary,pos:Vector3,radius:float,delay:float):
	marks.append({"source":m.combat_id,"type":m.species,"pos":pos,"radius":radius,
		"time":delay,"duration":delay,"damage":m.spec.attack})

func within(mark:Dictionary,pos:Vector3) -> bool:
	return mark.pos.distance_to(pos)<=mark.radius and world.plan.clear_path(mark.pos,pos)

func player_rate(pos:Vector3) -> float:
	if pos.z>=Bestiary.CURTAIN_Z:return 1.0
	for mark in marks:
		if mark.type=="rime" and within(mark,pos):return 0.6
	return 1.0

func tick(dt:float):
	for i in range(marks.size()-1,-1,-1):
		var mark=marks[i]
		mark.time-=dt
		if mark.time>0:continue
		marks.remove_at(i)
		match mark.type:
			"copy":
				world.battle.wave(mark.pos,mark.radius,"copy")
				if within(mark,world.player.position):
					world.hurt_player(mark.source,mark.damage)
					if world.hp<=0:return
			"nursery":
				for other in world.enemies:
					if other.combat_id==mark.source or other.hp>=other.max_hp:continue
					if not within(mark,other.body.position):continue
					other.hp=mini(other.max_hp,other.hp+10)
					if other.has("unit"):other.unit.hp=other.hp
					world.battle.wave(other.body.position,1.1,"heal")

func begin(m:Dictionary,aim:Vector3,returning:=false):
	m.returning=returning
	m.origin=m.body.position
	m.aim=aim
	m.windup_time=Bestiary.RETURN_TIME if returning else m.spec.windup
	m.windup=m.windup_time
	m.sprite.face(aim-m.origin)
	m.sprite.pose("windup",0.0)
	if m.kind==Bestiary.ENERGY:
		# Lock the actual rays once. Both the HUD and the projectile use them.
		m.rays=[]
		var axis:Vector3=(aim-m.origin).normalized()
		if axis.is_zero_approx():axis=Vector3.FORWARD
		for angle in Bestiary.shot_angles(m):
			var dir=axis.rotated(Vector3.UP,deg_to_rad(angle))
			var length=Bestiary.SHOT_RANGE
			if not world.plan.clear_path(m.origin,m.origin+dir*length):
				var blocked=length
				length=0.0
				for i in 8:
					var mid=(length+blocked)*0.5
					if world.plan.clear_path(m.origin,m.origin+dir*mid):length=mid
					else:blocked=mid
			m.rays.append({"dir":dir,"end":m.origin+dir*length})

func release(m:Dictionary):
	m.cooldown=m.spec.recovery
	m.sprite.pose("strike",0.0)
	match m.kind:
		Bestiary.ILLUSION:
			if m.species=="copy":place(m,m.aim,1.6,1.45)
			m.lunge=m.aim-m.body.position
			# A player standing directly on the apparition still gets a hit test.
			if m.lunge.is_zero_approx():lunge(m,0.0)
		Bestiary.ENTITY:
			slam(m)
		Bestiary.ENERGY:
			shoot(m)

func slam(m:Dictionary):
	var pos:Vector3=m.body.position
	var target:Vector3=world.player.position
	if not world.plan.clear_path(pos,m.aim):return
	if m.species=="rime" and m.aim.z<Bestiary.CURTAIN_Z:
		place(m,m.aim,Bestiary.ICE_RADIUS,4.0)
	elif m.species=="nursery":
		place(m,pos,4.0,1.8)
	if m.aim.distance_to(target)>m.spec.radius or pos.distance_to(target)>m.spec.get("limit",INF):return
	if not world.plan.clear_path(pos,target) or not world.plan.clear_path(m.aim,target):return
	if not world.hurt_player(m.combat_id,m.spec.attack) or world.hp<=0:return
	var shift=Vector3.ZERO
	if m.species=="pump":shift=(target-pos).normalized()*2.4
	if m.species=="winch":shift=(pos-target).limit_length(2.5)
	if shift!=Vector3.ZERO:world.player.position=world.plan.move_actor(target,shift,true)

func shoot(m:Dictionary):
	var pos:Vector3=m.body.position
	for ray in m.rays:
		var b=world.battle.launch(pos,ray.dir,true,m.combat_id)
		b.damage=m.spec.attack
		b.drain=int(m.species=="bell")
	m.casts+=1
	if m.has("unit"):m.unit.casts=m.casts
	if m.species=="shell" and m.casts>=2:
		world.set_enemy_form(m,"gate",pos)
		m.cooldown=m.spec.recovery
		world.battle.wave(pos,1.9,"chime")

func lunge(m:Dictionary,dt:float):
	var from:Vector3=m.body.position
	var step:Vector3=m.lunge.limit_length(Bestiary.LUNGE_SPEED*dt)
	var end:Vector3=world.plan.move_actor(from,step)
	m.body.position=end
	m.lunge-=step
	if m.has("unit"):m.unit.pos=end
	m.sprite.pose("strike",1.0-clampf(m.lunge.length()/m.spec.reach,0,1))
	if not end.is_equal_approx(from+step):m.lunge=Vector3.ZERO
	var target:Vector3=world.player.position
	if world.battle.crosses(from,end,target,Bestiary.LUNGE_RADIUS) and world.plan.clear_path(end,target):
		world.hurt_player(m.combat_id,m.spec.attack)
		m.lunge=Vector3.ZERO
	if not m.lunge.is_zero_approx():return
	if m.species=="return" and not m.returning and not end.is_equal_approx(m.origin):
		begin(m,m.origin,true)
	else:
		m.returning=false
