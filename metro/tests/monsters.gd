extends SceneTree

const NIGHT=preload("res://night.tscn")
const Bestiary=preload("res://combat/bestiary.gd")
const Rooms=preload("res://rooms.gd")
const Rail=preload("res://rail.gd")
const Rules=preload("res://combat/session.gd")
const HERE=Vector3(1,0,-3)
var g
var actions

func _initialize():
	call_deferred("run")

func press(code):
	var key=InputEventKey.new()
	key.pressed=true
	key.keycode=code
	g._unhandled_input(key)

func run():
	g=NIGHT.instantiate()
	root.add_child(g)
	g.set_process(false)
	g.setup_run(0)
	press(KEY_N)
	assert(g.pause=="bestiary" and g.guide.from_title)
	press(KEY_ESCAPE)
	assert(g.pause=="intro")
	press(KEY_T)
	actions=g.battle.monsters
	rosters()
	defenses()
	illusions()
	entities()
	energy()
	aggregation()
	freezer()
	guide()
	trials()
	g.free()
	quit()

func rosters():
	var seen={}
	for seed_id in [0,7,17]:
		g.setup_run(seed_id)
		for phase in 3:
			g.threats.start(phase)
			var first=g.threats.groups.duplicate(true)
			g.threats.start(phase)
			assert(first==g.threats.groups)
			for station in 6:
				var groups=first[station]
				assert(groups[Rooms.WING][0].species==Bestiary.WINGS[station])
				if station==2:assert(groups[Rooms.ANNEX].is_empty())
				else:assert(groups[Rooms.ANNEX][0].species==Bestiary.ANNEXES[station])
				assert(first[4][Rooms.ANNEX][0].pos.z<Bestiary.CURTAIN_Z)
				for z in groups:
					var group=groups[z]
					var ranged=0
					var reserves=0
					for u in group:
						seen[u.species]=true
						ranged+=int(u.kind==Bestiary.ENERGY)
						reserves+=int(u.reserve)
						assert(u.hp==Bestiary.BOOK[u.species].hp and u.kind==Bestiary.BOOK[u.species].kind)
					assert(ranged<=(1 if phase==0 else 2))
					assert(reserves==(2 if z==Rooms.HALL and g.rail.roles[station]==Rail.Role.BATTLE else 0))
					if phase==0 and z in Rail.PLATFORMS:
						if station==0:assert(group.is_empty())
						if station==2:assert(group[0].species=="scrap" and group[1].species=="arc")
					if phase==2 and z in Rail.PLATFORMS+[Rooms.HALL]:assert(group[0].species=="shell")
					if phase>=1 and group.size()>=2:assert(group[1].species in ["return","gate"])
	assert(seen.size()==Bestiary.BOOK.size() and seen.size()==17)
	g.setup_run(0)
	g.enter(2,Rail.PLATFORMS[g.rail.primary(2)],-1)
	print("PASS 17 species, 11 exits, all three phases, seeded mixes, reserves, safety and ranged caps")

func add(id:String,pos:Vector3):
	var u=g.threats.unit(pos,id)
	g.add_enemy(pos,u.kind,g.enemies.size(),u)
	return g.enemies.back()

func solo(id:String,distance:=4.0):
	g.clear_mobs()
	g.invuln=0
	g.hp=50
	g.player.position=HERE
	return add(id,HERE+Vector3.RIGHT*distance)

func cast(m):
	actions.begin(m,g.player.position)
	m.windup=0
	actions.release(m)

func defenses():
	var r=Rules.new()
	r.register_actor(1)
	for key in Bestiary.BOOK:
		var m=solo(key)
		for school in ["physical","magic","true"]:
			for base in [10,30,40]:
				m.hp=m.max_hp
				var event=r.damage(1,m,base,"gun",school)
				var expected=base
				if school!="true":
					# Round in the original units before scaling the result.
					var old_hit=roundi((base/10.0)*(100-m.spec[school])/100.0)
					var old_armor=roundi(m.spec.armor/10.0)
					expected=maxi(1,old_hit-old_armor)*10
				assert(event.amount==expected)
	var gate=solo("gate",1.5)
	assert(r.damage(1,gate,30,"gun","physical").amount==20)
	actions.begin(gate,HERE)
	assert(r.damage(1,gate,30,"gun","physical").amount==30)
	for key in ["gate","copy","shell"]:
		var m=solo(key)
		actions.begin(m,HERE)
		g.battle.strike(m,1,10,"hammer")
		assert(m.windup==0 and m.stun>0 and m.casts==0)
		assert(m.push.is_zero_approx()==(key!="gate"))
	print("PASS physical, magic, flat armor, minimum damage, true damage, windup interruption and knockback")

func illusions():
	var m=solo("return")
	var origin=m.body.position
	cast(m)
	g.player.position.z+=2
	for i in 5:actions.lunge(m,0.05)
	assert(m.returning and m.aim==origin and m.windup==0.5)
	m.windup=0
	actions.release(m)
	g.player.position=HERE+Vector3.RIGHT*2
	for i in 3:
		if not m.lunge.is_zero_approx():actions.lunge(m,0.05)
	assert(g.hp==40 and not m.returning)
	m=solo("return")
	cast(m)
	g.player.position.z+=2
	for i in 5:actions.lunge(m,0.05)
	g.battle.strike(m,1,10,"hammer")
	assert(m.windup==0 and not m.returning and m.lunge==Vector3.ZERO)
	m=solo("copy")
	cast(m)
	actions.tick(1.4)
	assert(g.hp==50)
	actions.tick(0.06)
	assert(g.hp==40 and actions.marks.is_empty())
	cast(m)
	g.battle.strike(m,1,30,"hammer")
	assert(actions.marks.is_empty())
	m=solo("monitor")
	assert(Bestiary.reach(m,true)==8 and Bestiary.reach(m,false)==4.6)
	m=solo("window")
	assert(Bestiary.speed(m,Vector3.LEFT,Vector3.LEFT)==4.8 and Bestiary.speed(m,Vector3.RIGHT,Vector3.LEFT)==1.2)
	print("PASS return line, break on hit, delayed copy, removal on death, powered monitor and facing")

func entities():
	var m=solo("pump",1.5)
	cast(m)
	assert(g.hp==40 and is_equal_approx(g.player.position.x,HERE.x-2.4))
	m=solo("winch")
	cast(m)
	assert(g.hp==40 and is_equal_approx(g.player.position.x,HERE.x+2.5))
	m=solo("winch")
	g.invuln=1
	cast(m)
	assert(g.hp==50 and g.player.position==HERE)
	m=solo("drill")
	cast(m)
	assert(g.hp==30)
	m=solo("drill")
	actions.begin(m,HERE)
	g.player.position.z+=2.3
	actions.release(m)
	assert(g.hp==50)
	m=solo("drill")
	g.plan.wall(3,-3,0.6,2,2,"cover")
	cast(m)
	assert(g.hp==50)
	g.plan.walls.pop_back()
	g.plan.obstacles.pop_back()
	m=solo("nursery",1.5)
	var friend=add("scrap",HERE+Vector3.RIGHT*3.0)
	friend.hp=10
	var wounded=add("arc",HERE+Vector3.RIGHT*2.0)
	wounded.hp=20
	var nearly_full=add("gate",HERE+Vector3.RIGHT*2.5)
	nearly_full.hp=35
	m.hp=20
	cast(m)
	actions.tick(1.81)
	assert(friend.hp==20 and friend.unit.hp==20 and m.hp==20)
	assert(wounded.hp==30 and wounded.unit.hp==30)
	assert(nearly_full.hp==40 and nearly_full.unit.hp==40)
	print("PASS pressure and cable displacement, invulnerability, delayed drill dodge, cover and ally-only irrigation")

func energy():
	var m=solo("prism")
	cast(m)
	assert(g.battle.bullets.size()==3 and m.rays.size()==3)
	for i in 3:assert(g.battle.bullets[i].dir.is_equal_approx(m.rays[i].dir))
	g.battle.fly(0.6)
	assert(g.hp==30)
	m=solo("tide")
	cast(m)
	assert(m.rays.size()==2 and m.casts==1)
	g.battle.fly(0.6)
	assert(g.hp==50)
	cast(m)
	assert(m.rays.size()==1 and m.unit.casts==2)
	g.battle.fly(0.6)
	assert(g.hp==30)
	m=solo("bell")
	g.battle.local_actor.points=1
	g.battle.fields[1]={"pos":HERE,"time":2.0}
	cast(m)
	g.battle.fly(0.6)
	assert(g.hp==50 and g.battle.local_actor.points==1 and g.battle.bullets.is_empty())
	g.battle.fields.clear()
	cast(m)
	g.battle.fly(0.6)
	assert(g.hp==30 and g.battle.local_actor.points==0)
	g.battle.local_actor.points=1
	cast(m)
	g.battle.fly(0.6)
	assert(g.hp==30 and g.battle.local_actor.points==1)
	print("PASS fan preview and damage, alternating tide, absorption, skill drain and immunity")

func aggregation():
	g.threats.start(2)
	var platform=Rail.PLATFORMS[g.rail.primary(2)]
	g.enter(2,platform,-1)
	var m=g.enemies[0]
	var identity=m.combat_id
	var count=g.threats.count(2,platform)
	var coins=g.coins
	m.body.position=HERE+Vector3.RIGHT*4
	g.player.position=HERE
	g.battle.strike(m,1,10,"gun")
	assert(m.species=="shell" and m.hp==10)
	cast(m)
	assert(m.casts==1 and m.unit.casts==1)
	g.enter(2,Rooms.HALL,platform)
	g.enter(2,platform,Rooms.HALL)
	m=g.enemies[0]
	assert(m.hp==10 and m.casts==1 and m.combat_id==identity)
	cast(m)
	assert(m.species=="gate" and m.hp==10 and m.kind==1 and m.max_hp==40)
	assert(g.threats.count(2,platform)==count and g.coins==coins)
	g.enter(2,Rooms.HALL,platform)
	g.enter(2,platform,Rooms.HALL)
	m=g.enemies[0]
	assert(m.species=="gate" and m.hp==10 and m.combat_id==identity)
	g.battle.strike(m,1,10,"gun")
	g.battle.strike(m,1,10,"gun")
	assert(g.coins==coins+1 and g.threats.count(2,platform)==count-1)
	print("PASS two discharges, aggregation with retained HP and identity, revisit and single payout")

func freezer():
	g.threats.start(0)
	g.enter(4,Rooms.ANNEX,Rooms.HALL)
	var m=g.enemies[0]
	assert(m.species=="rime" and m.body.position.z<Bestiary.CURTAIN_Z)
	m.body.position=Vector3(-8,0,4.0)
	g.player.position=Vector3(-8,0,5.5)
	assert(g.plan.clear_path(m.body.position,g.player.position))
	cast(m)
	cast(m)
	assert(actions.marks.size()==2 and actions.player_rate(g.player.position)==0.6)
	assert(actions.player_rate(Vector3(-8,0,6.1))==1.0)
	g.player.position.z=6.1
	cast(m)
	assert(actions.marks.size()==2)
	actions.tick(4.01)
	assert(actions.marks.is_empty())
	g.player.position.z=5.5
	cast(m)
	g.enter(4,Rooms.HALL,Rooms.ANNEX)
	assert(actions.marks.is_empty())
	print("PASS actual freezer curtain, ice expiry, no stacking, warm side and room reset")

func guide():
	var m=solo("arc")
	var time=g.t
	press(KEY_N)
	assert(g.pause=="bestiary" and g.guide.entries[g.guide.cursor]==m.species)
	for i in Bestiary.BOOK.size():
		press(KEY_RIGHT)
		assert(g.guide.is_visible(g.guide.cursor))
		assert(g.guide.portrait!=null and g.guide.portrait.get_height()==8*144)
	g._process(0.1)
	assert(g.t==time)
	press(KEY_ESCAPE)
	assert(g.pause=="")
	print("PASS N opens on nearest active enemy, all portraits, paused clock and resume")

func trials():
	for key in Bestiary.BOOK:
		var target=g.threats.trial_room(key)
		g.enter(target.x,target.y,-1 if target.y in Rail.PLATFORMS else Rooms.HALL)
		if target.y in Rooms.INTERIORS:g.place_trial_enemies()
		var m=g.enemies[0]
		assert(m.species==key and m.unit.pos==m.body.position)
		assert(g.enemies.size()==(2 if key=="nursery" else 1))
		assert(g.plan.constrain(m.body.position).is_equal_approx(m.body.position))
		if key=="nursery":
			assert(g.enemies[1].hp==10 and g.enemies[1].body.position.distance_to(m.body.position)<4)
		if key=="rime":assert(m.body.position.z<6 and g.player.position.z>6)
		for i in 100:
			g.advance(0.05)
			if g.hp<50:break
		assert(g.hp<50 or key=="tide","no attack in trial: "+key)
		g.hp=50
	g.free()
	g=NIGHT.instantiate()
	root.add_child(g)
	g.set_process(false)
	press(KEY_N)
	for i in 3:press(KEY_LEFT)
	assert(g.guide.entries[g.guide.cursor]=="rime")
	var wheel=InputEventMouseButton.new()
	wheel.button_index=MOUSE_BUTTON_WHEEL_DOWN
	wheel.pressed=true
	wheel.position=g.guide.row(g.guide.cursor).get_center()*g.hud.size/Vector2(1440,810)
	g._unhandled_input(wheel)
	press(KEY_ENTER)
	assert(g.pause=="" and g.stop==4 and g.area==Rooms.ANNEX)
	assert(g.battle.local_actor.training and g.enemies.size()==1 and g.enemies[0].species=="rime")
	press(KEY_N)
	assert(not g.guide.from_title)
	press(KEY_ENTER)
	assert(g.pause=="bestiary")
	print("PASS every species in a live trial, title N / Enter, freezer gate, full cards and in-game isolation")
