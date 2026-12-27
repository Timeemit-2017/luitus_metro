extends SceneTree

const NIGHT=preload("res://night.tscn")
const Rooms=preload("res://rooms.gd")
var g

func _initialize():
	call_deferred("run")

func refresh(at:float):
	g.t=at
	g.update_world()
	g.update_camera(1.0)
	assert(g.plan.hall.gates_powered==g.powered)

func run():
	g=NIGHT.instantiate()
	root.add_child(g)
	g.set_process(false)
	g.setup_run(15)
	g.prepare_night()
	g.deploy()
	g.enter(2,Rooms.HALL,Rooms.ANNEX)
	g.clear_mobs()
	var hall=g.plan.hall
	var lanes=g.art.gate_lanes
	assert(lanes.size()==5)
	var arrival=-1
	var outage=-1
	for tick in range(360):
		if g.rail.electricity(g.stop,tick,-1):
			if arrival<0:arrival=tick
		elif arrival>=0:
			outage=tick
			break
	assert(arrival>=0 and outage>arrival)
	var away=g.player.position
	for lane in lanes:
		var center=lane.global_position
		var direction=hall.gate.basis.z*(1 if lane.get_meta("entry") else -1)
		var wrong_side=center+direction*2
		refresh(outage)
		assert(not g.powered)
		for gate in lanes:assert(not gate.visible)
		assert(g.plan.move_actor(wrong_side,-direction*4,true).distance_to(center-direction*2)<0.01)
		assert(hall.lane_hint(center+direction,-direction)=="")
		g.player.position=center+direction*0.4
		refresh(arrival)
		assert(g.powered and not lane.visible)
		for gate in lanes:
			if gate!=lane:assert(gate.visible)
		refresh(arrival+1)
		assert(not lane.visible)
		g.player.position=g.plan.move_actor(g.player.position,-direction*2.4,true)
		assert(g.player.position.distance_to(center-direction*2)<0.01)
		refresh(arrival+2)
		assert(lane.visible)
		g.player.position=away
		refresh(arrival+3)
		assert(lane.get_child(0).scale.x==1 and lane.get_child(1).scale.x==1)
		assert((g.plan.move_actor(wrong_side,-direction*4,true)-center).dot(direction)>=0)
		assert(hall.lane_hint(center+direction,-direction)!="")
	print("PASS all 5 gates, power from trains, restored passenger clearance, directional collision and hints")
	g.threats.phase=2
	refresh(arrival)
	assert(not g.powered)
	for lane in lanes:assert(not lane.visible)
	print("PASS late blackout overrides arriving train, all lanes stay open")
	quit()
