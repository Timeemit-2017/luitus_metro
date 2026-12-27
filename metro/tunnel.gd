extends RefCounted

const Rail=preload("res://rail.gd")
const CHUNK=48.0
const SHELTER_DISTANCE=92.0
var network=Rail.new()
var line=0
var left=0
var right=1
var home=0
var travel_dir=1
const TRAIN_HALF_LENGTH=20.35
var half=576.0
var spawn=Vector3.ZERO
var returning=Vector3.ZERO
var room_id=""
var searched={}
var doors=[]
var sections=[]
var warning=""
var rail_z=[-3.0,3.0]
var last_hit=[-1e9,-1e9]
var leap=0.0

func begin(station,route,track):
	line=route
	var path=network.routes[line]
	var ix=path.find(station)
	home=station
	left=path[posmod(ix-track,path.size())]
	right=path[posmod(ix-track+1,path.size())]
	travel_dir=1 if track==0 else -1
	last_hit=[-1e9,-1e9]
	returning=Vector3.ZERO
	room_id=""

func has_shelter():
	return line==network.rescue_line and left==network.rescue and right==network.shelter_neighbor()

func door_template(parent,name):
	var node=parent.get_node(name)
	node.visible=false
	return node

# Window cameras and trains on the walkable tracks use the same timetable.
func train_x(track,departure,time):
	var progress=(time-departure)/(Rail.STEP-Rail.DWELL)
	return (1 if track==0 else -1)*(2.0*progress-1.0)*half

# A train already en route has dropped off the station departure board.
func service_on_track(rail,track,time):
	var origin=left if track==0 else right
	var trip=rail.service(origin,line,track,time)
	if trip.arrival>time:
		trip=rail.service(origin,line,track,trip.arrival-Rail.PERIOD+1)
	return trip

func build(scene,seed_value):
	half=scene.bounds.x
	rail_z=[scene.get_node("Section/UpperRail").position.z,scene.get_node("Section/LowerRail").position.z]
	sections.clear()
	doors.clear()
	var chunk=scene.get_node("Section")
	sections.append(chunk)
	for i in 4:
		var tile=chunk.duplicate()
		scene.add_child(tile)
		sections.append(tile)
	var supply=door_template(scene,"SideDoor")
	var shelter=door_template(scene,"ShelterDoor")
	var stairs=door_template(scene,"Access")
	var rng=RandomNumberGenerator.new()
	rng.seed=(scene.layout_seed if scene.layout_seed>0 else seed_value)+line*1009+left*73
	# Canonical position is independent of which station the player entered from.
	if has_shelter():
		put(scene,shelter,"shelter","隧道避难所",Vector3(-half+SHELTER_DISTANCE,0,shelter.position.z))
	var x=-half+rng.randf_range(145,245)
	while x<half-65:
		var side=-1 if rng.randf()<0.5 else 1
		var id="%d/%d/%d"%[line,left,roundi(x)]
		put(scene,supply,id,"检修室",Vector3(x,0,side*absf(supply.position.z)))
		x+=rng.randf_range(190,385)
	for end in [-1,1]:
		for side in [-1,1]:
			var station=left if end<0 else right
			put(scene,stairs,"west" if end<0 else "east","爬上"+Rail.NAMES[station],Vector3((half-2)*end,0,absf(stairs.position.z)*side))
	spawn=Vector3(-travel_dir*(half-7),0,-travel_dir*8.3) if returning==Vector3.ZERO else returning
	leap=0.38 if returning==Vector3.ZERO else 0.0
	sync_sections(spawn.x)

func put(scene,prototype,id,title,pos):
	var unit=prototype.duplicate()
	scene.add_child(unit)
	unit.position=pos
	var access=id=="west" or id=="east"
	if (access and id=="west") or (not access and pos.z>0):unit.rotate_y(PI)
	var point=pos if access else pos-Vector3(0,0,signf(pos.z)*1.65)
	doors.append({"node":unit,"pos":point,"id":id,"title":title})

func sync_sections(x):
	var base=roundi(x/CHUNK)
	for i in sections.size():
		var tile=sections[i]
		tile.position.x=(base+i-2)*CHUNK
		tile.visible=absf(tile.position.x)<half+1
	for door in doors:door.node.visible=absf(door.pos.x-x)<50

func near(p):
	for d in doors:
		if d.pos.distance_to(p)<2.55:return d
	return {}

func ends(p):
	return "%s  %d m    ·    %s  %d m"%[Rail.NAMES[left],ceili(half+p.x),Rail.NAMES[right],ceili(half-p.x)]

func update(g,dt):
	var p=g.player.position
	sync_sections(p.x)
	leap=maxf(0.0,leap-dt)
	g.player.position.y=sin(PI*leap/0.38)*0.95+leap*2.0
	warning=""
	var duration=Rail.STEP-Rail.DWELL
	var pass_time=TRAIN_HALF_LENGTH*duration/(2.0*half)
	var warnings=[]
	for track in 2:
		var dir=1 if track==0 else -1
		var train=g.art.trains[track]
		var s=service_on_track(g.rail,track,g.t)
		var depart=s.arrival+Rail.DWELL
		var time_at_player=depart+duration*(half+dir*p.x)/(2*half)
		# Count down to the nose. With shorter distances the tail takes longer to clear.
		var eta=time_at_player-pass_time-g.t
		if eta> -2.0*pass_time and eta<9:
			warnings.append("%d 次 %s"%[s.id,"通过中" if eta<=0 else "%d s"%ceili(eta)])
		var x=train_x(track,depart,g.t)
		train.node.visible=absf(x-p.x)<65 and absf(x)<=half+TRAIN_HALF_LENGTH
		if train.node.visible:
			train.node.position=Vector3(x,0,rail_z[track])
			g.art.identify(train,s.id,line,dir)
			for door in train.doors:door[0].position.x=door[1]+door[2]*0.49
		if absf(x-p.x)<TRAIN_HALF_LENGTH and absf(p.z-rail_z[track])<2.18 and last_hit[track]!=depart:
			last_hit[track]=depart
			var rescued=g.take_damage("train/%d"%s.id,20)
			g.invuln=1.6
			g.dash=0
			g.player.position.z=-8.3 if track==0 else 8.3
			if not rescued:g.notify("被列车撞伤  -20 生命")
			if g.hp==0:g.finish(false)
	if warnings:warning="   /   ".join(warnings)+"   ·   请退到黄线外侧"
