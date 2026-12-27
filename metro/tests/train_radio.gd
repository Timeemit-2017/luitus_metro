extends SceneTree

const Radio=preload("res://ui/train_radio.gd")
const Rooms=preload("res://rooms.gd")
const Rail=preload("res://rail.gd")
const NIGHT=preload("res://night.tscn")

func _initialize():
	call_deferred("run")

func run():
	var g=NIGHT.instantiate()
	root.add_child(g)
	g.set_process(false)
	g.setup_run(0)
	g.prepare_night()
	assert(Radio.current(g).is_empty())
	g.deploy()
	g.enter(2,Rooms.HALL,Rooms.ANNEX)
	g.t=5
	var hub=Radio.current(g)
	assert(hub.size()==3)
	for i in 3:
		var trip=g.rail.trains(2,g.t,i).filter(func(a):return a.arrival==12)[0]
		assert(hub[i].line==i and hub[i].id==trip.id)
		assert(Rail.NAMES[trip.next] in hub[i].text and "即将进站" in hub[i].text)
		g.enter(2,Rail.PLATFORMS[i],Rooms.HALL)
		var rows=Radio.current(g)
		assert(rows.size()==1 and rows[0]==hub[i])
	g.pause="map"
	assert(Radio.current(g).is_empty())
	g.pause=""
	g.t=11.0
	assert("正在进站" in Radio.current(g)[0].text)
	g.t=12.0
	assert("已到站" in Radio.current(g)[0].text)
	g.t=20.0
	assert(Radio.current(g).is_empty())
	g.t=27.0
	assert("即将关门" in Radio.current(g)[0].text)
	g.t=30.0
	assert(Radio.current(g).is_empty())
	g.enter(2,0,Rooms.HALL)
	print("PASS station and three-line hub, platform filtering, approach, arrival, closing, silence and pause")

	g.t=30.0
	var next=g.rail.service(2,0,1,g.t)
	g.clear_mobs()
	g.choices=[[next.arrival,"test"]]
	g.seat=g.player.position
	g.wait_for(0)
	g.advance(next.arrival-g.t-3)
	assert(g.waiting>g.t and Radio.current(g).is_empty())
	g.advance(4.0)
	assert(g.waiting==0 and Radio.current(g)[0].id==next.id)
	assert("已到站" in Radio.current(g)[0].text)
	g.riding=next
	g.safe_cars.append(next.id)
	g.enter(2,Rooms.CAR,0,1)
	assert(Rail.NAMES[2] in Radio.current(g)[0].text)
	g.t=next.arrival+Rail.DWELL+1
	g.update_world()
	assert("下一站" in Radio.current(g)[0].text)
	g.t=next.arrival+Rail.STEP-3
	g.update_world()
	assert(Rail.NAMES[next.next] in Radio.current(g)[0].text)
	g.advance(3.0)
	assert(g.stop==next.next and g.riding.id==next.id and Radio.current(g).size()==1)
	assert(Rail.NAMES[g.stop] in Radio.current(g)[0].text)
	g.riding={}
	g.area=Rooms.TUNNEL
	assert(Radio.current(g).is_empty())
	print("PASS accelerated wait, exact arrival, car departure and next stop, no stale station messages in tunnels")
	quit()
