extends SceneTree
const Rail=preload("res://rail.gd")
const Rooms=preload("res://rooms.gd")
const NIGHT=preload("res://night.tscn")
var g

func _initialize():
	call_deferred("run")

func press(code):
	var key=InputEventKey.new()
	key.pressed=true
	key.keycode=code
	g._unhandled_input(key)

func hall(station):
	g.enter(station,Rooms.HALL,Rail.PLATFORMS[g.rail.primary(station)])

func ride_to(station,track):
	var a=g.rail.service(g.stop,Rail.line_for(g.area),track,g.t)
	assert(a.next==station)
	g.t=a.arrival+1.0
	g.update_world()
	g.test_ride(track)
	g.test_wait(0)
	g.test_exit()
	assert(g.stop==station)

# Follow the documented seed through the same fixtures, doors and task gates.
func campaign():
	g.setup_run(0)
	press(KEY_ENTER)
	assert(g.pause=="prep" and g.stop==2)
	press(KEY_ENTER)
	assert(g.pause=="" and g.area==Rooms.ANNEX and g.t==0)
	g.at_site("stash")
	g.at_site("hall")
	g.at_site("line0")
	g.clear_test_room()
	ride_to(0,1)
	ride_to(3,1)
	g.at_site("hall")
	g.at_site("wing")
	g.clear_test_room()
	g.at_site("job")
	assert(g.box)
	g.at_site("hall")
	g.at_site("line1")
	ride_to(4,0)
	g.at_site("hall")
	g.at_site("contact")
	press(KEY_1)
	assert(g.frequency)
	g.at_site("wing")
	g.clear_test_room()
	g.at_site("switch")
	g.at_site("job")
	assert(g.meds)
	g.at_site("hall")
	g.at_site("line1")
	ride_to(2,0)
	g.t+=24.0
	g.player.position=Vector3(0,0,-5)
	g.drop_to_track()
	assert(g.tunnel.has_shelter())
	g.player.position=g.tunnel.doors[0].pos
	g.use_door()
	g.at_site("job")
	assert(g.pause=="ending")
	press(KEY_2)
	assert(g.pause=="win" and g.broadcast and g.battle.state().member==0)
	print("PASS seed 0 dispatch from Xinghuli, transfers, greenhouse, radio, hospital and rescue broadcast")

func run():
	g=NIGHT.instantiate()
	root.add_child(g)
	g.set_process(false)
	campaign()
	g.free()
	g=NIGHT.instantiate()
	root.add_child(g)
	g.set_process(false)
	g.leave_intro()
	g.setup_run(0)
	var hub=g.rail.slots[0]
	assert(g.rail.lines_at(hub).size()==3)
	hall(hub)
	for line in 3:
		g.at_site("line"+str(line))
		assert(g.area==Rail.PLATFORMS[line] and g.plan.tracks.size()==2)
		g.at_site("hall")
		assert(g.plan.hall.is_paid(g.player.position))
	g.at_site("line2")
	var a=g.rail.service(hub,2,0,0)
	g.t=a.arrival+2
	g.update_world()
	g.test_ride(0)
	assert(g.riding.line==2 and g.riding.id==a.id)
	var windows=g.art.stage.get_node("Walls")
	assert(windows.tube.right==a.next and windows.tube.left==hub)
	g.test_wait(0)
	g.test_exit()
	assert(g.stop==a.next and g.area==9)
	g.t+=24
	g.player.position=Vector3(0,0,7)
	g.drop_to_track()
	assert(g.area==Rooms.TUNNEL and g.tunnel.line==2 and g.tunnel.left==hub)
	for d in g.tunnel.doors:
		if d.id=="west":
			g.player.position=d.pos
			g.use_door()
			break
	assert(g.stop==hub and g.area==9)
	print("PASS three paid staircases, 01 service, windows, exit, opposite track and tunnel return")
	var combat=g.rail.roles.find(Rail.Role.BATTLE)
	hall(combat)
	var count=g.threats.count(combat,Rooms.HALL)
	assert(count==g.enemies.size()+2 and count>g.Threats.HALL_COUNTS[combat])
	g.check_encounter()
	assert(g.enemies.size()==count-2)
	g.player.position+=Vector3.RIGHT*5
	g.check_encounter()
	assert(g.enemies.size()==count)
	g.check_encounter()
	assert(g.enemies.size()==count)
	hall(combat)
	assert(g.enemies.size()==count)
	g.clear_test_room()
	hall(combat)
	assert(g.enemies.is_empty())
	g.threats.start(1)
	hall(combat)
	assert(g.enemies.size()+2==g.threats.count(combat,Rooms.HALL))
	print("PASS ambush budget, persistent activation, clear and next stage")
	var store=g.rail.roles.find(Rail.Role.MARKET)
	hall(store)
	g.coins=30
	var unique=[]
	for key in ["shop","shop_alt","dealer"]:
		g.at_site(key)
		assert(g.pause=="shop" and g.shop_id==key)
		var item=g.shop_stock[2].item.id
		assert(not item in unique)
		unique.append(item)
		press(KEY_3)
		assert(g.shop_unavailable(g.shop_stock[2])=="已售罄")
		press(KEY_ESCAPE)
		hall(store)
		g.at_site(key)
		assert(g.shop_stock[2].item.id==item and g.shop_unavailable(g.shop_stock[2])=="已售罄")
		press(KEY_ESCAPE)
	assert(g.coins==13)
	print("PASS two cabinets, seeded dealer, stock and coin persistence")
	var trade=g.rail.roles.find(Rail.Role.TRADE)
	hall(trade)
	g.at_site("contact")
	press(KEY_1)
	assert(g.pause=="event" and not trade in g.completed_events)
	g.medkits=1
	var before_trade=[g.strikes,g.coins]
	press(KEY_1)
	assert(g.pause=="" and g.medkits==0 and g.strikes==before_trade[0] and g.coins==before_trade[1]+5)
	hall(trade)
	assert(not g.art.markers.contact.visible)
	g.at_site("contact")
	assert(g.pause=="")
	var radio=g.rail.roles.find(Rail.Role.RADIO)
	hall(radio)
	g.at_site("contact")
	press(KEY_ESCAPE)
	assert(not g.frequency)
	g.at_site("contact")
	press(KEY_1)
	assert(g.frequency and radio in g.completed_events)
	print("PASS optional events, trade cost, cancellation, radio and one-time rewards")
	var covered=[]
	var third=false
	for seed_id in 64:
		var query=Rail.new()
		query.generate(seed_id)
		if query.rescue in covered and (third or query.rescue_line!=2):continue
		g.setup_run(seed_id)
		var rescue=g.rail.rescue
		covered.append(rescue)
		var line=g.rail.rescue_line
		if line==2:third=true
		g.t=58
		g.pause=""
		g.used=[1,2,3,4,5]
		g.box=true
		g.meds=true
		g.enter(rescue,Rail.PLATFORMS[line],-1)
		g.player.position=Vector3(0,0,-5)
		g.drop_to_track()
		assert(g.tunnel.has_shelter() and g.area==Rooms.TUNNEL)
		var entry=g.tunnel.doors[0]
		assert(entry.id=="shelter" and entry.pos.x==-g.tunnel.half+92)
		g.player.position=entry.pos
		g.use_door()
		assert(g.area==Rooms.SHELTER and g.stop==rescue)
		g.at_site("job")
		assert(g.pause=="ending")
		press(KEY_2)
		assert(g.pause=="win" and g.broadcast)
		g.pause=""
		g.frequency=false
		g.broadcast=false
		g.at_site("job")
		assert(g.pause=="win" and not g.broadcast)
		g.frequency=true
		if third and covered.size()>=5 and 1 in covered and 2 in covered and 3 in covered and 4 in covered and 5 in covered:break
	assert(third and 1 in covered and 2 in covered and 3 in covered and 4 in covered and 5 in covered)
	print("PASS both endings even on consumed quest sites, rescue stations ",covered,", 01 shelter ",third)
	quit()
