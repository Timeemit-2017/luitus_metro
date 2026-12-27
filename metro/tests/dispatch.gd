extends SceneTree
# godot --headless --script res://tests/dispatch.gd
const NIGHT=preload("res://night.tscn")
const Rules=preload("res://combat/session.gd")
const Crew=preload("res://crew.gd")
const Rooms=preload("res://rooms.gd")
const Rail=preload("res://rail.gd")
var g

func _initialize():
	call_deferred("run")

func press(key):
	var ev=InputEventKey.new()
	ev.pressed=true
	ev.keycode=key
	g._unhandled_input(ev)

func click(rect):
	var ev=InputEventMouseButton.new()
	ev.pressed=true
	ev.button_index=MOUSE_BUTTON_LEFT
	ev.position=rect.get_center()*g.hud.size/Vector2(1440,810)
	g._unhandled_input(ev)

func open(seed_id):
	g=NIGHT.instantiate()
	root.add_child(g)
	g.set_process(false)
	g.setup_run(seed_id)
	assert(g.pause=="intro" and g.driver.scene_file_path=="res://actors/trench.tscn")
	assert(g.battle.state().member==-1 and g.visited==[0])
	var initial=g.battle.state()
	g._process(12.0)
	assert(g.t==0.0 and g.battle.state()==initial)

func roster():
	var r=Rules.new()
	for id in [1,2,3]:assert(r.register_actor(id))
	assert(not r.deploy(0,0,0) and not r.deploy(1,-1,0) and not r.deploy(1,3,1) and not r.deploy(1,0,2))
	for id in [1,2,3]:
		assert(r.deploy(id,id-1,0))
		assert(not r.deploy(id,0,1))
		assert(r.submit(id,1,"slow").ok)
		r.hurt_actor(id,"foe",20)
		for k in 2:
			var foe={"combat_id":str(k),"hp":10,"kind":1}
			var e=r.damage(id,foe,10,"pulse")
			assert(e.recovered==int(id==2 and k==1))
			assert(r.damage(id,foe,10,"pulse").is_empty())
		assert(r.award_chip(id,"slow").restored==0)
		assert(r.award_chip(id,"heal",true).restored==10*int(id==3))
	for id in [1,2,3]:
		var p=r.snapshot(id)
		assert(p.member==id-1 and p.points==1+int(id==2) and p.hp==30+10*int(id==3))
		assert(p.kills==2 and p.coins==2 and p.weapon=="hammer")
		assert(bytes_to_var(var_to_bytes(p))==p)
	print("PASS actor isolation, invalid and repeated choices, passive payouts and serializable snapshots")

func navigation():
	open(0)
	var release_title="%s v%s"%[ProjectSettings.get_setting("application/config/name"),ProjectSettings.get_setting("application/config/version")]
	assert(g.window_title(false)==release_title)
	assert(g.window_title(true)==release_title+"（开发版）")
	assert(root.title==g.window_title(OS.has_feature("editor")))
	print("PASS window title: ",root.title)
	var initial=g.battle.state()
	var seed_id=g.run_seed
	click(g.dispatch.nav_rect(2))
	assert(g.pause=="help")
	click(g.dispatch.BACK)
	assert(g.pause=="intro")
	press(KEY_UP)
	press(KEY_UP)
	assert(g.dispatch.cursor==0)
	press(KEY_ENTER)
	press(KEY_3)
	press(KEY_TAB)
	assert(g.pause=="prep" and g.dispatch.member==2 and g.driver.action=="field")
	g._process(50.0)
	assert(g.battle.state()==initial and g.t==0.0 and g.visited==[0])
	assert(not g.battle.input("basic"))
	press(KEY_ESCAPE)
	assert(g.pause=="intro" and g.stop==0 and g.battle.state()==initial)
	click(g.dispatch.nav_rect(0))
	assert(g.run_seed==seed_id)
	click(g.dispatch.member_rect(1))
	click(g.dispatch.weapon_rect(0))
	click(g.dispatch.weapon_rect(1))
	click(g.dispatch.BAR)
	assert(g.battle.state().weapon=="gun" and g.battle.state().member==Crew.Member.LIN)
	assert(g.driver.action=="field" and g.t==0.0 and g.pause=="")
	assert(not g.portrait_light.visible and g.art.markers.stash.visible)
	assert(g.stop==2 and g.area==Rooms.ANNEX and g.enemies.is_empty() and g.visited==[2])
	press(KEY_TAB)
	press(KEY_B)
	assert(g.pause=="abandon")
	press(KEY_ESCAPE)
	assert(g.pause=="map")
	click(g.dispatch.MAP_MENU)
	assert(g.pause=="abandon")
	click(g.dispatch.CANCEL)
	click(g.dispatch.MAP_BACK)
	assert(g.pause=="")
	g.at_site("stash")
	g.at_site("hall")
	assert(g.stop==2 and g.area==Rooms.HALL and g.medkits==1)
	g.at_site("line"+str(g.rail.primary(2)))
	assert(g.area in Rail.PLATFORMS and g.battle.state().member==1)
	press(KEY_F)
	assert(g.battle.state().points==1)
	for i in 2:g.battle.strike(g.enemies[0],1,200,"gun")
	assert(g.battle.state().points==2 and g.passive_time>0 and g.killed==2)
	g.free()
	print("PASS menu, preparation clock, mouse and keyboard, undo, start in refuge, station exit, driver recharge")

func abilities():
	for who in [0,2]:
		open(3+who)
		press(KEY_ENTER)
		press(KEY_1+who)
		press(KEY_ENTER)
		assert(g.pause=="" and g.battle.state().member==who)
		assert(g.battle.state().weapon=="hammer" and g.battle.state().seq==0)
		g.stamina_tick(1.0,true,true)
		assert(g.stamina==(92.0 if who==0 else 84.0))
		g.try_dash()
		assert(g.stamina==(66.0 if who==0 else 58.0))
		g.hp=20
		g.enter(2,Rail.PLATFORMS[g.rail.primary(2)],Rooms.HALL)
		g.battle.strike(g.enemies[0],1,100,"hammer")
		assert(g.hp==20)
		g.clear_test_room()
		var expected=30 if who==2 else 20
		assert(g.hp==expected)
		g.enter(2,Rooms.ANNEX,Rooms.HALL)
		g.enter(2,Rail.PLATFORMS[g.rail.primary(2)],Rooms.HALL)
		assert(g.hp==expected and g.enemies.is_empty() and g.battle.state().member==who)
		g.free()
	print("PASS sprint cost, unchanged dash, one heal per actual station zone clear, no heal on re-entry")

func refuge_layouts():
	var sample=Rooms.new()
	var room=Rooms.scene(2,Rooms.ANNEX).instantiate()
	var mark=room.get_node("Briefing").position
	room.free()
	for seed_id in 64:
		sample.build(2,Rooms.ANNEX,Rooms.HALL,0,seed_id)
		assert(sample.cells.get(Vector2i(roundi(mark.x),roundi(mark.z)),false))
		assert(sample.constrain(mark)==mark)
	print("PASS reachable briefing location in 64 randomized refuges")

func run():
	roster()
	navigation()
	abilities()
	refuge_layouts()
	quit()
