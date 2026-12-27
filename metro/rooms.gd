extends RefCounted

const Rail = preload("res://rail.gd")
const CAR = 4
const HALL = 2
const WING = 3
const ANNEX = 7
const SHELTER = 8
const INTERIORS = [HALL,WING,ANNEX,SHELTER]
const EXITS = {"wing":WING,"wing_b":ANNEX}
const NAMES = ["旧监控室","海洋实验室","地下商场","公园温室","急诊药房","港区货场"]
const BRANCH_NAMES = ["排水泵站","地下资料库","星湖避难所","勘探竖井","地下冷库","海水渔场"]
const JOBS = ["交药点","冷藏箱","补给点","冷藏箱","急救药","检修隧道"]
const Fixture = preload("res://scenes/fixture.gd")
const Obstacle = preload("res://scenes/obstacle.gd")
const TUNNEL=5
const SIDE=6
const PLATFORM_SCENE=preload("res://scenes/platform.tscn")
const HALL_SCENE=preload("res://scenes/hall.tscn")
const CAR_SCENE=preload("res://scenes/carriage.tscn")
const TUNNEL_SCENE=preload("res://scenes/tunnel.tscn")
const SIDE_SCENE=preload("res://scenes/service_room.tscn")
const SHELTER_SCENE=preload("res://scenes/wings/shelter.tscn")
const ANNEXES=[
	preload("res://scenes/wings/pumps.tscn"),
	preload("res://scenes/wings/archive.tscn"),
	preload("res://scenes/wings/refuge.tscn"),
	preload("res://scenes/wings/shaft.tscn"),
	preload("res://scenes/wings/freezer.tscn"),
	preload("res://scenes/wings/fishery.tscn")
]
const WINGS=[
	preload("res://scenes/wings/control.tscn"),
	preload("res://scenes/wings/laboratory.tscn"),
	preload("res://scenes/wings/mall.tscn"),
	preload("res://scenes/wings/greenhouse.tscn"),
	preload("res://scenes/wings/pharmacy.tscn"),
	preload("res://scenes/wings/freight_yard.tscn")
]
var network=Rail.new()
const EXTRA_STAIRS=preload("res://scenes/hall_modules/stairs.tscn")
const CABINET=preload("res://scenes/hall_modules/shop.tscn")
const PERSON=preload("res://scenes/hall_modules/contact.tscn")
var room:int
var hall
var station:int
var bounds:Vector2
var walls=[]
var spots=[]
var obstacles=[]
var spawn=Vector3.ZERO
var landings=[]
var rng=RandomNumberGenerator.new()
var cells={}
var spawns=[]
var variant=0
var tracks=[]
var fixture_walls=[]
var furniture=[]
var allow_mirror=true
var scatter=2
var partitions=7
var crates=12

static func scene(index,area):
	match area:
		HALL:return HALL_SCENE
		WING:return WINGS[index]
		ANNEX:return ANNEXES[index]
		SHELTER:return SHELTER_SCENE
		CAR:return CAR_SCENE
		TUNNEL:return TUNNEL_SCENE
		SIDE:return SIDE_SCENE
	return PLATFORM_SCENE

func wall(x,z,w,d,h,kind,path="",rotate=false):
	obstacles.append([x,z,w,d,h,kind,path,rotate])
	walls.append(Rect2(x,z,w*0.5+0.42,d*0.5+0.42))

func build(index,area,from,track,run_seed,view=null):
	var n=view if view!=null else scene(index,area).instantiate()
	station=index
	room=area
	var layout_seed=n.layout_seed if n.layout_seed>0 else run_seed
	hall=n.arrange(index,layout_seed) if area==HALL else null
	bounds=hall.extent if hall else n.bounds
	spawn=Vector3.ZERO
	landings.clear()
	spots.clear()
	tracks.clear()
	cells.clear()
	spawns.clear()
	fixture_walls.clear()
	furniture.clear()
	allow_mirror=n.allow_mirror
	scatter=n.scatter
	partitions=n.partitions
	crates=n.crates
	rng.seed=layout_seed+index*211+area*7919
	variant=rng.randi_range(0,2)
	if hall and 2 in network.lines_at(station):
		var lines=network.lines_at(station)
		var stairs
		if lines.size()<3:
			stairs=n.get_node("Fixtures/Line03" if 0 not in lines else "Fixtures/Line02")
		else:
			stairs=EXTRA_STAIRS.instantiate()
			stairs.name="Line01"
			n.get_node("Fixtures").add_child(stairs)
		stairs.action_id="line2"
		stairs.title="01 线月台"
		stairs.tint=Rail.COLORS[2]
	if room!=TUNNEL:
		read_obstacles(n)
		if hall:
			for part in n.get_node("Modules").get_children():
				read_obstacles(part,n)
		read_fixtures(n,from,track)
	if room in INTERIORS:
		for attempt in 16:
			if attempt%4==3:variant=(variant+1)%3
			reset_obstacles(n.shuffle_layout)
			if n.shuffle_layout:randomize_room()
			if connected():
				make_spawns()
				if spawns.size()>=7:break
		if spawns.size()<7:
			reset_obstacles(false)
			if not connected():push_error(n.name+" 的基础布局挡住了交互点。")
			make_spawns()
		if hall and network.roles[station] in [Rail.Role.MARKET,Rail.Role.RADIO,Rail.Role.TRADE]:
			place_contacts(n)
			make_spawns()
		if hall and network.lines_at(station).size()==3:fit_paid_sign(n)
	else:
		reset_obstacles(false)
	if view==null:n.free()

# The central stair sometimes covers the authored bilingual floor legend.
# Move both labels as a pair, in the same world axes used by orient_sign().
func fit_paid_sign(n):
	var signs=n.get_node("Markings").get_children().filter(func(s):return s.get_meta("mount","")=="Paid")
	if signs.is_empty():return
	var origin=signs[0].position
	var best=INF
	var delta=Vector3.ZERO
	var stairs=spots.filter(func(s):return s.id.begins_with("line"))
	for cell in cells:
		if not cells[cell]:continue
		var p=Vector3(cell.x,origin.y,cell.y)
		var cost=p.distance_squared_to(origin)
		if cost>=best:continue
		var label_rect=Rect2(Vector2(p.x-2.6,p.z-0.83),Vector2(5.2,2.72))
		if not hall.map_rect().grow(-0.65).encloses(label_rect):continue
		if not hall.is_paid(p) or hall.paid_depth(p)<4.3:continue
		if stairs.any(func(s):return label_rect.grow(2.25).has_point(Vector2(s.pos.x,s.pos.z))):continue
		if walls.any(func(w):return label_rect.intersects(Rect2(w.position-w.size,w.size*2))):continue
		delta=p-origin
		best=cost
	for sign_node in signs:
		sign_node.visible=best<INF
		sign_node.position+=delta

func read_fixtures(n,from,track):
	if room in Rail.PLATFORMS:
		for key in ["Upper","Lower"]:
			tracks.append(n.get_node("Tracks/"+key).position)
		for col in n.get_node("Columns").get_children():
			if col.has_meta("blocking_size"):
				blocker(col.position,col.get_meta("blocking_size")*Vector2(col.scale.x,col.scale.z))
		for i in 4:
			spawns.append([n.get_node("Spawns/Enemy"+str(i+1)).position,[1,1,0,2][i]])
		var landing="Start" if from<0 else ("Upper" if track==0 else "Lower")
		spawn=n.get_node("Spawns/"+landing).position
	elif room==CAR:
		spawns.append([n.get_node("Enemy").position,1])
	for f in n.get_node("Fixtures").get_children():
		if not f is Fixture:continue
		var id=f.action_id
		if (f.track>=0 and f.track!=track) or (id.begins_with("line") and not int(id.right(1)) in network.lines_at(station)):
			f.visible=false
			continue
		if f.name=="Line01":
			reset_obstacles(true)
			var box=hall.paid_box
			var best=-INF
			var chosen=Transform3D.IDENTITY
			for x in range(-18,19):
				for z in [3.1,4.5,5.8]:
					f.transform=hall.gate*Transform3D(Basis.IDENTITY,Vector3(box.get_center().x+x,0,box.end.y-z))
					f.position+=hall.stair_correction(f)
					var distance=INF
					for site in spots:distance=minf(distance,site.pos.distance_to(f.position))
					if distance<5.5:continue
					var score=minf(8,distance)-absf(x)*0.08-z*0.1
					var center=f.position-f.basis.z*0.55
					for wall_rect in walls:
						var overlap=(Vector2(center.x,center.z)-wall_rect.position).abs()-wall_rect.size
						if maxf(overlap.x,overlap.y)<2.2:score-=20
					if score>best:
						best=score
						chosen=f.transform
			assert(best>-INF,"no free paid staircase")
			f.transform=chosen
		var pos=n.get_node("Fixtures").transform*f.position
		var title=f.title
		if id=="job" and station==5 and room==WING:title=Rail.CODES[network.primary(station)]+" 线检修隧道"
		if id in EXITS:
			var destination=NAMES[station] if id=="wing" else BRANCH_NAMES[station]
			title=("A 口 · " if id=="wing" else "B 口 · ")+destination
			f.get_node("Sign").text=destination
			f.get_node("SignReverse").text=destination
		if id=="hall" and room in [WING,ANNEX]:
			title=("A 口" if room==WING else "B 口")+" · 返回站厅"
		if f.blocking_size!=Vector2.ZERO:
			var size=f.basis.x.abs()*f.blocking_size.x+f.basis.z.abs()*f.blocking_size.y
			blocker(pos,Vector2(size.x,size.z))
		if f.has_node("UsePoint"):pos+=f.basis*f.get_node("UsePoint").position
		var landing=pos+f.basis*Vector3(f.arrival_offset.x,0,f.arrival_offset.y)
		landing.y=0
		spots.append({"id":id,"title":title,"pos":pos,"color":f.tint,"path":n.get_path_to(f),"landing":landing})
		if room in INTERIORS and f.arrival_offset!=Vector2.ZERO:landings.append(landing)
		if (id=="hall" and (room in INTERIORS or room==SIDE or from==HALL)) or id=="exit0" or (room==HALL and (id=="line"+str(Rail.line_for(from)) or (id in EXITS and from==EXITS[id]))):
			spawn=landing

# Reserve space in the actual generated concourse. Work from the public
# cabinet toward the exits, rejecting placements which would close a route.
func place_contacts(n):
	var shop=n.get_node("Fixtures/Shop")
	var role=network.roles[station]
	var market=role==Rail.Role.MARKET
	var entries=["shop_alt","dealer"] if market else ["contact"]
	for id in entries:
		var f=CABINET.instantiate() if id=="shop_alt" else PERSON.instantiate()
		f.name=id
		f.action_id=id
		f.title={"shop_alt":"补给柜","dealer":Rail.DEALERS[network.dealer],"contact":"守台人" if role==Rail.Role.RADIO else "搬运工"}[id]
		f.tint=Color("ffca72") if market else Color("89e6db")
		n.get_node("Fixtures").add_child(f)
		var cabinet=id=="shop_alt"
		var options=[]
		for cell in cells:
			if not cells[cell]:continue
			var pt=Vector3(cell.x,0,cell.y)
			if hall.zone(pt)!="非付费区":continue
			var center=pt-shop.basis.z*(1.85 if cabinet else 1.65)
			if hall.zone(center)!="非付费区" or absf(center.x)>bounds.x-1.4 or absf(center.z)>bounds.y-1.4:continue
			var near=false
			for site in spots:
				if site.pos.distance_to(pt)<3.3 or site.pos.distance_to(center)<2.6:
					near=true
					break
			if near:continue
			var rel=shop.basis.inverse()*(center-shop.position)
			var cost=rel.length()+absf(rel.z)*(3.0 if cabinet else 0.4)
			options.append([cost,pt,center])
		options.sort_custom(func(a,b):return a[0]<b[0])
		var placed=false
		for option in options:
			var pos=option[1]
			var center=option[2]
			if not clear_path(pos,center) or center.distance_to(constrain(center))>0.01:continue
			var size=shop.basis.x.abs()*f.blocking_size.x+shop.basis.z.abs()*f.blocking_size.y
			var half=Vector2(size.x,size.z)*0.5+Vector2(0.42,0.42)
			var rect=Rect2(Vector2(center.x,center.z)-half,half*2)
			if walls.any(func(w):return rect.intersects(Rect2(w.position-w.size,w.size*2))):continue
			if cabinet or id=="dealer":walls.append(Rect2(Vector2(center.x,center.z),half))
			f.position=center
			if cabinet:f.basis=shop.basis
			else:
				f.get_node("Speaker").modulate=Color("8cebe8") if market else Color("b7b5ff")
			spots.append({"id":id,"title":f.title,"pos":pos,"color":f.tint,"path":n.get_path_to(f),"landing":pos})
			if connected():
				placed=true
				break
			spots.pop_back()
			if cabinet or id=="dealer":walls.pop_back()
		if not placed:
			f.free()
			connected()
			push_error("无法布置 "+id+" / "+str(station))

func blocker(center,size):
	fixture_walls.append(Rect2(center.x,center.z,absf(size.x)*0.5+0.42,absf(size.y)*0.5+0.42))

func read_obstacles(n,parent_room=null):
	var group=n.get_node_or_null("Obstacles")
	if not group:return
	var frame=group.transform if parent_room==null else n.get_parent().transform*n.transform*group.transform
	for obj in group.get_children():
		if not obj is MeshInstance3D or not obj.mesh or not obj.visible:continue
		var box=(frame*obj.transform)*obj.get_aabb()
		var center=box.get_center()
		var authored=obj is Obstacle
		var path=String(obj.name) if parent_room==null else String(parent_room.get_node("Obstacles").get_path_to(obj))
		furniture.append([center.x,center.z,box.size.x,box.size.z,box.size.y,obj.kind if authored else "障碍",path,authored and obj.movable and parent_room==null,obj.layout_offsets if authored else PackedVector2Array()])

func reset_obstacles(shuffle):
	obstacles.clear()
	walls=fixture_walls.duplicate()
	for b in furniture:
		if shuffle and b[7]:continue
		var offset=b[8][variant-1] if shuffle and variant>0 and b[8].size()>=variant else Vector2.ZERO
		wall(b[0]+offset.x,b[1]+offset.y,b[2],b[3],b[4],b[5],b[6])

# Keep the longest dash frame shorter than half a narrow rail footprint.
func move_actor(pos:Vector3,delta:Vector3,passenger:=false) -> Vector3:
	var steps=maxi(1,ceili(delta.length()/0.32))
	var step=delta/steps
	for i in steps:
		var dest=constrain(pos+step)
		pos=hall.passenger_step(pos,dest) if passenger and hall else dest
	return pos

func constrain(v):
	var low = -5.67 if room in Rail.PLATFORMS else -bounds.y
	v.x=clampf(v.x,-bounds.x,bounds.x)
	v.z=clampf(v.z,low,bounds.y)
	for b in walls:
		var offset=Vector2(v.x,v.z)-b.position
		var gap=b.size-offset.abs()
		if gap.x>0 and gap.y>0:
			if gap.x<gap.y:v.x+=gap.x*(1 if offset.x>=0 else -1)
			else:v.z+=gap.y*(1 if offset.y>=0 else -1)
	return v
func fits(x,z,w,d):
	if absf(x)+w/2.0>bounds.x-1 or absf(z)+d/2.0>bounds.y-1:return false
	var box=Rect2(x-w/2.0,z-d/2.0,w,d).grow(0.8)
	if hall:
		for sign_box in hall.floor_signs:
			if box.intersects(sign_box):return false
		for corner in [box.position,box.end,Vector2(box.end.x,box.position.y),Vector2(box.position.x,box.end.y),box.get_center()]:
			if hall.lane_at(Vector3(corner.x,0,corner.y)):return false
		for p in landings:
			if box.grow(1.4).has_point(Vector2(p.x,p.z)):return false
	for s in spots:
		if box.grow(2.0).has_point(Vector2(s.pos.x,s.pos.z)):return false
	for b in walls:
		if box.intersects(Rect2(b.position-b.size,b.size*2)):return false
	return true

func randomize_room():
	var mirror=-1 if allow_mirror and rng.randf()<0.5 else 1
	for b in furniture:
		if not b[7] or rng.randf()<0.18:continue
		var x=b[0]*mirror+rng.randi_range(-scatter,scatter)
		var z=b[1]+rng.randi_range(-scatter,scatter)
		var rotate=variant==1 or (variant==2 and rng.randf()<0.5)
		var w=b[3] if rotate else b[2]
		var d=b[2] if rotate else b[3]
		if fits(x,z,w,d):wall(x,z,w,d,b[4],b[5],b[6],rotate)
	for j in partitions:
		for attempt in 35:
			var along=rng.randf()<0.5
			var length=rng.randi_range(6,14)
			var w=length if along else 1
			var d=1 if along else length
			var x=rng.randi_range(-int(bounds.x),int(bounds.x))
			var z=rng.randi_range(-int(bounds.y),int(bounds.y))
			if fits(x,z,w,d):
				wall(x,z,w,d,1.85,"隔墙")
				break
	for j in crates:
		var x=rng.randi_range(-int(bounds.x),int(bounds.x))
		var z=rng.randi_range(-int(bounds.y),int(bounds.y))
		if fits(x,z,2,2):wall(x,z,2,2,1.3,"箱")

func connected():
	cells={}
	var queue=[Vector2i(roundi(spots[0].pos.x),roundi(spots[0].pos.z))]
	if constrain(spots[0].pos).distance_to(spots[0].pos)>0.01:return false
	cells[queue[0]]=true
	var i=0
	while i<queue.size():
		var cell=queue[i]
		i+=1
		for dir in [Vector2i.UP,Vector2i.DOWN,Vector2i.LEFT,Vector2i.RIGHT]:
			var q=cell+dir
			if cells.has(q):continue
			cells[q]=false
			if abs(q.x)>=bounds.x or abs(q.y)>=bounds.y:continue
			var free=true
			for b in walls:
				var off=(Vector2(q)-b.position).abs()
				if off.x<b.size.x+0.17 and off.y<b.size.y+0.17:
					free=false
					break
			if free:
				queue.append(q)
				cells[q]=true
	for landing in landings:
		if not cells.get(Vector2i(roundi(landing.x),roundi(landing.z)),false):return false
	for p in spots:
		if not cells.get(Vector2i(roundi(p.pos.x),roundi(p.pos.z)),false):return false
	if hall:
		if not hall_routes(true):return false
		if not hall_routes(false):return false
	return true

# A globally connected room might still force a transfer out through a gate.
# Reject that roll. On an island the shop and exits also need an outside route.
func hall_routes(paid:bool) -> bool:
	var zone="付费区" if paid else "非付费区"
	var targets={}
	for s in spots:
		if paid and not s.id.begins_with("line"):continue
		if not paid and s.id not in ["wing","wing_b","shop","shop_alt","dealer","contact"]:continue
		for point in [s.pos,s.landing]:
			if hall.zone(point)!=zone:return false
			targets[Vector2i(roundi(point.x),roundi(point.z))]=true
	if targets.is_empty():return false
	var queue=[targets.keys()[0]]
	var seen={}
	var head=0
	while head<queue.size():
		var p=queue[head]
		head+=1
		targets.erase(p)
		if targets.is_empty():return true
		for dir in [Vector2i.UP,Vector2i.DOWN,Vector2i.LEFT,Vector2i.RIGHT]:
			var q=p+dir
			if seen.has(q) or not cells.get(q,false):continue
			seen[q]=true
			var pos=Vector3(q.x,0,q.y)
			if hall.zone(pos)==zone:queue.append(q)
	return false

func configure_grid(grid:AStarGrid2D):
	grid.region=Rect2i(-Vector2i(bounds),Vector2i(bounds)*2+Vector2i.ONE)
	grid.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	# update() can retain the previous layout if the next room is the same size.
	grid.fill_solid_region(grid.region,true)
	for cell in cells:
		if cells[cell]:grid.set_point_solid(cell,false)

func make_spawns():
	spawns=[]
	var options=[]
	for q in cells:
		if not cells[q]:continue
		var pos=Vector3(q.x,0,q.y)
		if hall and (hall.lane_at(pos) or minf(bounds.x-absf(pos.x),bounds.y-absf(pos.z))<2):continue
		var valid=true
		for s in spots:
			if pos.distance_to(s.pos)<5:valid=false
		for landing in landings:
			if pos.distance_to(landing)<4:valid=false
		if valid:options.append(pos)
	for j in 8:
		if options.is_empty():break
		var pos=options[rng.randi_range(0,options.size()-1)]
		spawns.append([pos,rng.randi_range(0,2)])
		options=options.filter(func(v):return v.distance_to(pos)>4)
# Axis-aligned footprint checks shared by actors and melee hit tests.
func clear_path(a:Vector3,b:Vector3) -> bool:
	var start=Vector2(a.x,a.z)
	var end=Vector2(b.x,b.z)
	for barrier in walls:
		var half=barrier.size-Vector2(0.42,0.42)
		var rect=Rect2(barrier.position-half,half*2)
		if rect.has_point(start) or rect.has_point(end):return false
		var p=rect.position
		var q=rect.end
		for edge in [[p,Vector2(p.x,q.y)],[p,Vector2(q.x,p.y)],[q,Vector2(p.x,q.y)],[q,Vector2(q.x,p.y)]]:
			if Geometry2D.segment_intersects_segment(start,end,edge[0],edge[1])!=null:return false
	return true
