extends SceneTree

const Rules=preload("res://combat/session.gd")
const NIGHT=preload("res://night.tscn")
var g
var events=[]

func _initialize():
	call_deferred("run")

func press(code):
	var event=InputEventKey.new()
	event.pressed=true
	event.keycode=code
	g._unhandled_input(event)

func damage_scale():
	# Compare every whole-ten input to the previous one-point rules.
	for old in range(1,13):
		assert(Rules.half_power(old*10)==ceili(old*0.5)*10)
		for resist in [0,25,50,60,75,100]:
			for armor in [0,1,2]:
				var expected=maxi(1,roundi(old*(100-resist)/100.0)-armor)
				assert(Rules.after_resist(old*10,resist,armor*10)==expected*10)
	assert(Rules.after_resist(0,75,10)==0 and Rules.half_power(0)==0)
	assert(Rules.after_resist(1,75)==1 and Rules.after_resist(7,0)==7)
	assert(Rules.after_resist(23,50)==13 and Rules.after_resist(33,50)==20)
	assert(Rules.half_power(27)==17 and Rules.half_power(35)==20)
	assert(Rules.after_resist(30,50,1)==19 and Rules.after_resist(37,0,10)==27)
	assert(Rules.after_resist(25,50,1)==15) # 14.5 rounds up.
	assert(Rules.hammer_power(30,10,0)==30 and Rules.hammer_power(30,20,10)==50)
	assert(Rules.hammer_power(30,20,20)==60 and Rules.hammer_power(13,11,10)==24)
	for level in range(1,4):
		assert(Rules.skill_power("pulse",level)==[20,30,40][level-1])
		assert(Rules.skill_power("heal",level)==[20,30,40][level-1])
		assert(Rules.skill_power("slow",level)==[3,4,5][level-1])
	var rules=Rules.new()
	assert(rules.register_actor(1) and rules.deploy(1,Rules.Crew.Member.YUZHI,0))
	assert(rules.snapshot(1).hp==50 and rules.snapshot(1).max_hp==50)
	assert(rules.hurt_actor(1,"unit",13).hp==37)
	assert(rules.award_chip(1,"pulse",true).restored==10)
	assert(rules.award_chip(1,"pulse",true).restored==3)
	assert(rules.award_chip(1,"pulse",true).restored==0 and rules.snapshot(1).hp==50)
	assert(rules.hurt_actor(1,"unit",7).hp==43 and rules.submit(1,1,"heal").restored==7)
	var foe={"hp":38,"kind":2,"combat_id":"armored","spec":{"armor":1}}
	assert(rules.damage(1,foe,30,"gun","physical").amount==19)
	assert(rules.damage(1,foe,18,"gun","true").hp==1)
	assert(rules.damage(1,foe,1,"gun","true").lethal)
	assert(rules.hurt_actor(1,"unit",50).lethal)
	assert(rules.award_chip(1,"heal",true).restored==0 and rules.snapshot(1).hp==0)

func cells():
	var r=Rules.new()
	assert(r.register_actor(1) and r.register_actor(2))
	var actor=r.bind_authority(1)
	assert(actor.cells==3 and r.snapshot(2).cells==Rules.START_CELLS)
	assert(not r.submit(1,1,"amplify",-1,{"busy":true}).ok)
	assert(r.submit(1,2,"gun").ok and not r.submit(1,3,"amplify").ok)
	assert(r.submit(1,4,"hammer").ok and actor.cd.basic==0)
	actor.cells=0
	r.advance(600.0)
	assert(actor.cells==0 and not r.submit(1,5,"amplify").ok)
	assert(r.submit(1,6,"basic").ok)
	actor.cells=31
	assert(not r.submit(1,7,"amplify").ok)
	r.advance(Rules.HAMMER_DELAY)
	assert(r.submit(1,8,"amplify").ok and actor.cells==31)
	assert(not r.submit(1,9,"basic").ok)
	assert(r.snapshot(2).cells==3 and r.snapshot(2).cd.basic==0)
	print("PASS per-actor cells, no automatic refill, weapon, busy and shared cooldown checks")

func attack_snapshot():
	var rules=Rules.new()
	for id in [1,2]:
		rules.register_actor(id)
		var actor=rules.bind_authority(id)
		actor.kits.hammer={"slots":["full","smash",""],"sockets":{0:"chime"}}
	var one=rules.bind_authority(1)
	var two=rules.bind_authority(2)
	one.points=1
	one.elapsed=4.95
	assert(rules.submit(1,1,"basic").ok and rules.submit(2,1,"amplify").ok)
	assert(one.points==1 and two.points==2)
	rules.advance(0.1)
	assert(one.points==2 and rules.hurt_actor(2,"drain",1,1).drained==1)
	assert(not rules.submit(1,2,"basic").ok)
	var first=rules.hammer_contact(1)
	var second=rules.hammer_contact(2)
	# Recharging to full cannot open a branch mid-swing. A drain cannot
	# remove an available branch or be undone by a detached side path.
	assert(first.start_points==1 and first.effects.size()==1 and first.side_paths.is_empty() and first.merges.is_empty())
	assert(first.points==0 and one.points==1)
	assert(second.start_points==2 and second.effects.size()==2 and second.merges.is_empty())
	assert(second.side_paths[0].main==2 and second.side_paths[0].points==1)
	assert(second.points==1 and two.points==0)
	rules.advance(1.0)
	one.points=0
	assert(rules.submit(1,3,"amplify").ok)
	rules.cancel_hammer(1)
	assert(one.points==0)
	one.points=2
	rules.advance(1.0)
	assert(rules.submit(1,4,"basic").ok)
	var retry=rules.hammer_contact(1)
	assert(retry.start_points==2 and retry.merges.is_empty() and retry.side_paths[0].points==1)
	assert(retry.effects.size()==2 and retry.points==1 and one.points==1)
	print("PASS hammer attack snapshots across wind-up recharge, drain, cancellation and separate actors")

func players():
	var rules=Rules.new()
	rules.resolved.connect(func(event):events.append(event))
	assert(rules.register_actor(8) and rules.register_actor(13))
	assert(not rules.register_actor(8) and not rules.submit(99,1,"gun").ok)
	assert(rules.submit(8,1,"gun").ok)
	assert(rules.submit(8,2,"slow").ok)
	assert(not rules.submit(8,2,"slow").ok and not rules.submit(8,1,"hammer").ok)
	assert(not rules.submit(8,3,"slow").ok)
	assert(rules.snapshot(8).points==1 and rules.snapshot(13).points==2)
	assert(rules.snapshot(13).weapon=="hammer" and rules.snapshot(13).cd.slow==0)
	assert(rules.hurt_actor(13,"car/302/0",30).hp==20)
	assert(rules.submit(13,1,"heal").restored==20)
	assert(rules.snapshot(13).hp==40 and rules.snapshot(8).hp==50)
	assert(not rules.submit(13,2,"slow").ok)
	assert(not rules.submit(8,4,"module",4).ok)
	assert(rules.award_chip(13,"pulse").level==2)
	assert(rules.award_chip(13,"pulse").level==3)
	assert(rules.award_chip(13,"pulse").coins==1)
	var copy=rules.snapshot(8)
	copy.level.pulse=99
	assert(rules.snapshot(8).level.pulse==1 and rules.snapshot(13).level.pulse==3)
	var enemy={"hp":40,"kind":2,"combat_id":"0/2/0/1"}
	var first=rules.damage(8,enemy,10,"gun")
	assert(first.school=="magic" and first.amount==30 and first.hp==10 and not first.lethal)
	var last=rules.damage(13,enemy,10,"hammer")
	assert(last.actor_id==13 and last.lethal and last.school=="physical")
	assert(rules.damage(8,enemy,10,"gun").is_empty())
	assert(rules.snapshot(13).kills==1 and rules.snapshot(8).kills==0)
	assert(rules.snapshot(13).coins==2 and rules.snapshot(8).coins==0)
	assert(events.filter(func(e):return e.get("lethal",false)).size()==1)
	assert(bytes_to_var(var_to_bytes(events))==events)
	assert(bytes_to_var(var_to_bytes(rules.snapshot(8)))==rules.snapshot(8))
	print("PASS two actors, replay protection, separate skills and costs, serializable events, one credited kill")

func recovery():
	var r=Rules.new()
	r.register_actor(1)
	var bench={"at_bench":true}
	r.advance(75)
	assert(r.submit(1,1,"slow").ok)
	r.advance(4.99)
	assert(r.snapshot(1).points==1)
	r.advance(0.02)
	assert(r.snapshot(1).points==2 and r.snapshot(1).elapsed==0)
	assert(r.submit(1,2,"module",2,bench).ok)
	assert(r.snapshot(1).capacity==3 and r.snapshot(1).points==2)
	r.advance(5)
	assert(r.snapshot(1).points==3)
	r.submit(1,3,"module",1,bench)
	assert(r.snapshot(1).points==2)
	r.submit(1,4,"slow")
	r.advance(3)
	assert(r.snapshot(1).points==2)
	r.submit(1,5,"module",3,bench)
	for i in 3:
		assert(r.submit(1,6+i,"slow").ok)
		r.advance(5)
	r.hurt_actor(1,"unit",10)
	assert(r.submit(1,9,"heal").restored==10)
	r.advance(5)
	assert(r.snapshot(1).points==2)
	assert(r.submit(1,10,"module",4,bench).ok)
	assert(r.submit(1,11,"slow").ok)
	r.advance(200)
	assert(r.snapshot(1).points==1)
	r.basic_landed(1)
	assert(r.snapshot(1).points==2)
	print("PASS no stockpiled time, five modules, fourth recovery bonus, hit-only recovery")

func weapons():
	press(KEY_T)
	assert(g.pause=="" and g.stop==2 and g.enemies[1].kind==2)
	g.enter(1,0,-1)
	g.clear_mobs()
	g.player.position=Vector3(7,0,0)
	g.facing=Vector3.LEFT
	g.add_enemy(Vector3(5,0,0),2,0)
	var m=g.enemies[0]
	press(KEY_2)
	assert(g.battle.state().weapon=="gun")
	press(KEY_Q)
	press(KEY_R)
	assert(g.battle.state().points==2 and g.battle.state().cd.pulse==0)
	g.update_camera(1.0)
	g.aim_cursor=g.art.camera.unproject_position(m.body.position+Vector3.UP*g.battle.SHOT_HEIGHT)
	assert(g.battle.input("basic"))
	assert(not g.battle.input("basic"))
	g.fight(0.08,Vector3.ZERO)
	assert(g.battle.bullets.is_empty() and m.hp==40)
	assert(g.driver.action=="field" and g.driver.field_upper.get_size()==Vector2(704,1152))
	for i in 8:
		g.driver.heading=TAU*i/8
		g.driver.hold_gun(0.24,true,0.23)
		g.driver.sync_view(0)
		assert(g.driver.gait_frame>=16 and g.driver.frame==i*4+1)
	g.player.position=Vector3(1,0,0)
	g.battle.advance(0.56)
	g.aim_cursor=g.art.camera.unproject_position(m.body.position+Vector3.UP*g.battle.SHOT_HEIGHT)
	g.battle.input("basic")
	g.battle.fly(0.2)
	assert(m.hp==10 and m.stun>0)
	g.hit_stop=0
	press(KEY_Q)
	assert(g.enemies.is_empty() and g.battle.state().points==1 and g.coins==1)
	g.hit_stop=0
	g.battle.advance(6)
	g.hp=20
	press(KEY_R)
	assert(g.hp==40 and g.battle.state().points==0)
	press(KEY_TAB)
	var now=g.t
	g._process(1)
	assert(g.t==now and g.battle.state().elapsed==0 and g.pause=="map")
	press(KEY_TAB)
	g.battle.advance(12)
	press(KEY_F)
	assert(g.battle.enemy_rate(g.player.position)==0.4)
	assert(g.battle.enemy_rate(g.player.position+Vector3.RIGHT*7)==1.0)
	g.battle.launch(g.player.position+Vector3.RIGHT*2,Vector3.LEFT,true,"test")
	g.invuln=0
	g.battle.fly(0.25)
	assert(g.hp==40 and g.battle.bullets.is_empty())
	g.battle.advance(3.1)
	assert(g.battle.fields.is_empty())
	print("PASS weapon input, walls, projectile sweep, 8 firing views, SP checks, pause, healing and bullet absorption")

func cursor_aim():
	g.enter(0,0,-1)
	g.clear_mobs()
	g.player.position=Vector3(0,0,3.2)
	# Keep the decoy nearer than the cursor, but out of reach of the barrel.
	g.add_enemy(g.player.position+Vector3.RIGHT*2.5,1,0)
	press(KEY_2)
	var original_yaw=g.yaw
	var original_zoom=g.zoom
	var click=InputEventMouseButton.new()
	click.button_index=MOUSE_BUTTON_LEFT
	click.pressed=true
	for i in 8:
		for distance in [13.0,35.5]:
			g.yaw=TAU*i/8
			g.zoom=distance
			g.update_camera(1.0)
			var dir=Vector3.BACK.rotated(Vector3.UP,g.yaw+TAU*i/8)
			var start=g.player.position+Vector3.UP*g.battle.SHOT_HEIGHT
			click.position=g.art.camera.unproject_position(start+dir*4.0)
			g.battle.bullets.clear()
			g.battle.advance(1.0)
			g.driver.hold_gun(0.23,distance==13.0,0.0,Vector3.RIGHT)
			g._unhandled_input(click)
			assert(g.battle.bullets.size()==1)
			var shot=g.battle.bullets[0]
			assert(g.battle.gun_dir.dot(dir)>0.99999 and is_zero_approx(shot.dir.y))
			assert(g.driver.sector==i and g.driver.column==1)
			var tip=g.driver.muzzle_position()
			assert(shot.muzzle.is_equal_approx(tip) and tip.distance_to(start)>0.1)
			assert(shot.pos.is_equal_approx(Vector3(tip.x,g.player.position.y,tip.z)))
			assert(g.Battlefield.tracer_point(shot,1.25).is_equal_approx(tip))
			assert(is_equal_approx((shot.pos+shot.dir*shot.left).distance_to(g.player.position),Rules.GUN_RANGE))
			var sample=shot.duplicate()
			sample.travel=shot.aim_distance
			var target=g.Battlefield.tracer_point(sample)
			assert(g.art.camera.unproject_position(target).distance_to(click.position)<0.1)
			assert((shot.pos+shot.dir*shot.aim_distance).distance_to(g.player.position+dir*4.0)<0.001)
	g.battle.advance(1.0)
	g.battle.bullets.clear()
	g.aim_cursor=g.art.camera.unproject_position(g.player.position+Vector3.UP*g.battle.SHOT_HEIGHT)
	assert(g.battle.aim().is_equal_approx(g.facing))
	press(KEY_TAB)
	g._unhandled_input(click)
	assert(g.battle.bullets.is_empty())
	click.pressed=false
	g._unhandled_input(click)
	press(KEY_TAB)
	g.yaw=original_yaw
	g.zoom=original_zoom
	g.clear_mobs()
	print("PASS moving muzzle, 8 yaws and directions, 2 zooms, reticle, range, pause and centre fallback")

func close_range():
	g.enter(0,0,-1)
	g.clear_mobs()
	g.player.position=Vector3(0,0,3.2)
	g.yaw=0
	g.update_camera(1)
	g.aim_cursor=g.art.camera.unproject_position(g.player.position+Vector3(6,g.Battlefield.SHOT_HEIGHT,0))
	# A thin wall between the hand and the muzzle must block the shot.
	g.plan.walls.append(Rect2(0.72,3.2,0.50,1.2))
	g.add_enemy(g.player.position+Vector3.RIGHT*1.1,2,0)
	var m=g.enemies[0]
	g.battle.advance(1.0)
	assert(g.battle.input("basic"))
	assert(g.battle.bullets.is_empty() and m.hp==40)
	g.plan.walls.pop_back()
	g.battle.advance(1.0)
	assert(g.battle.input("basic"))
	assert(g.battle.bullets.is_empty() and m.hp==10)
	print("PASS point-blank target hit once and wall between hand and muzzle blocks firing")

func hostiles():
	g.clear_mobs()
	g.player.position=Vector3(1,0,-3)
	g.add_enemy(Vector3(5,0,-3),2,0)
	var enemy=g.enemies[0]
	g.invuln=0
	g.fight(0.05,Vector3.ZERO)
	assert(enemy.windup>0)
	g.player.position.z=-1
	for i in 21:g.fight(0.075,Vector3.ZERO)
	assert(g.hp==40)
	g.player.position=Vector3(1,0,-3)
	g.battle.launch(enemy.body.position,Vector3.LEFT,true,enemy.combat_id)
	g.battle.fly(0.5)
	assert(g.hp==30 and g.last_attacker==enemy.combat_id)
	g.clear_mobs()
	g.add_enemy(Vector3(5,0,-3),0,1)
	g.invuln=0
	for i in 14:g.fight(0.07,Vector3.ZERO)
	assert(g.hp==20 and g.enemies[0].body.position.x<2.0)
	g.clear_mobs()
	g.invuln=0
	g.add_enemy(g.player.position+Vector3.RIGHT,1,0)
	for i in 9:g.fight(0.06,Vector3.ZERO)
	assert(g.hp==10)
	print("PASS dodge locked shot, ranged hit, tracking attacker, lunge, melee")

func trip():
	g.hp=50
	g.t=14
	g.riding=g.rail.service(0,0,0,g.t)
	g.safe_cars.append(g.riding.id)
	g.enter(0,4,0,0)
	g.at_site("wait")
	press(KEY_3)
	assert(g.pause=="map")
	press(KEY_TAB)
	assert(g.pause=="wait")
	press(KEY_E)
	g.at_site("pack")
	press(KEY_3)
	assert(g.pause=="module")
	press(KEY_5)
	assert(g.pause=="pack" and g.battle.state().module==4)
	press(KEY_E)
	g.riding={}
	g.enter(1,0,-1)
	var saved=g.battle.state().points
	g.battle.advance(5)
	assert(g.battle.state().points==saved)
	g.hp=30
	press(KEY_R)
	assert(g.hp==30 and g.battle.state().points==1)
	press(KEY_F)
	assert(g.battle.state().points==0)
	press(KEY_1)
	g.player.position=Vector3(0,0,-3)
	g.attack()
	assert(g.battle.state().points==0)
	for m in g.enemies:m.body.position=g.player.position+Vector3.RIGHT
	g.attack()
	assert(g.battle.state().points==1)
	g.attack()
	assert(g.battle.state().points==2 and g.battle.state().level.slow==2)
	var coins=g.coins
	g.enter(1,0,-1)
	g.attack()
	assert(g.battle.state().level.slow==2 and g.enemies.is_empty() and g.coins==coins)
	print("PASS seat map return, module selection, empty and multi-hit swings, room chip once per clear")

func run():
	damage_scale()
	cells()
	attack_snapshot()
	players()
	recovery()
	g=NIGHT.instantiate()
	root.add_child(g)
	g.set_process(false)
	g.run_seed=41
	g.setup_run(g.run_seed,true)
	weapons()
	hostiles()
	trip()
	g.free()
	g=NIGHT.instantiate()
	root.add_child(g)
	g.set_process(false)
	g.setup_run(41,true)
	press(KEY_T)
	cursor_aim()
	close_range()
	quit()
