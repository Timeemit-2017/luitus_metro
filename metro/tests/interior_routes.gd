extends SceneTree
const Rooms=preload("res://rooms.gd")
const Rail=preload("res://rail.gd")
var paths=0
var failed=0
func walk(plan,grid,start,goal,passenger=false):
	var a=Vector2i(roundi(start.x),roundi(start.z))
	var b=Vector2i(roundi(goal.x),roundi(goal.z))
	var route=grid.get_id_path(a,b)
	var pos=start
	for id in route:
		var to=Vector3(id.x,0,id.y)
		pos=plan.move_actor(pos,to-pos,passenger)
	paths+=1
	if route.is_empty() or pos.distance_to(goal)>0.8:
		failed+=1
		if failed<7:print("blocked ",plan.station," / ",plan.room, " ",start," to ",goal," ended at ",pos)
# Only the wrong-way ticket gates are closed. Let the route finder use both
# public openings so a gap in the physical divider cannot be masked here.
func passenger_grid(plan,leaving:bool):
	var grid=AStarGrid2D.new()
	plan.configure_grid(grid)
	var hall=plan.hall
	for cell in plan.cells:
		if not plan.cells[cell]:continue
		var local=hall.gate.inverse()*Vector3(cell.x,0,cell.y)
		if absf(local.z)<0.7 and absf(local.x)<hall.GATE_HALF_WIDTH and (local.x>hall.SPLIT_X)==leaving:
			grid.set_point_solid(cell)
	return grid

func cell_at(point:Vector3) -> Vector2i:
	return Vector2i(roundi(point.x),roundi(point.z))

# Close only the openings to the public hall and platforms. The two spaces
# between them must stay disjoint even with all one-way rules disabled.
func check_divider(plan):
	var hall=plan.hall
	var grid=AStarGrid2D.new()
	plan.configure_grid(grid)
	for cell in plan.cells:
		if not plan.cells[cell]:continue
		var pos=Vector3(cell.x,0,cell.y)
		var q=hall.gate.inverse()*pos
		if absf(q.z)<0.7 and absf(q.x)<7.6:grid.set_point_solid(cell)
		for opening in [hall.entry_scan,hall.outbound]:
			q=opening.inverse()*pos
			if absf(q.z)<0.7 and absf(q.x)<2.6:grid.set_point_solid(cell)
	var inside=cell_at(hall.entry_scan*Vector3(0,0,2))
	var outside=cell_at(hall.outbound*Vector3(0,0,2))
	if hall.zone(hall.entry_scan*Vector3(0,0,2))!="已安检区":failed+=1
	if hall.zone(hall.outbound*Vector3(0,0,2))!="出站通道":failed+=1
	for x in [-6,-3,0,3,6]:
		var gate=hall.gate.translated_local(Vector3(x,0,0))
		var target=cell_at(gate*Vector3(0,0,-2))
		var from_scan=not grid.get_id_path(inside,target).is_empty()
		var from_exit=not grid.get_id_path(outside,target).is_empty()
		if from_scan!=(x>=0) or from_exit!=(x<0):
			if failed<7:print("Divider ",hall.style," ",hall.turn," lane ",x," scan ",from_scan," exit ",from_exit)
			failed+=1
		var direction=gate.basis.z*(1 if x>=0 else -1)
		for step in [0.11,1.52,4.0]:
			for offset in [-0.53,0.0,0.53]:
				var point=gate.origin+gate.basis.x*offset
				var forward=plan.move_actor(point-direction*0.045,direction*step,true)
				var reverse=plan.move_actor(point+direction*0.045,-direction*step,true)
				if (forward-point).dot(direction)<=0 or (reverse-point).dot(direction)<0:failed+=1
				hall.set_gate_power(false,point)
				var free=plan.move_actor(point+direction*0.045,-direction*step,true)
				if (free-point).dot(direction)>=0 or hall.lane_hint(point+direction*0.045,-direction)!="":failed+=1
				hall.set_gate_power(true,point+direction*2)

func check_hall(plan):
	var hall=plan.hall
	check_divider(plan)
	var outward=passenger_grid(plan,true)
	var inward=passenger_grid(plan,false)
	for spot in plan.spots:
		var stairs=spot.id.begins_with("line")
		var outside=spot.id in Rooms.EXITS or spot.id in ["shop","shop_alt","contact","dealer"]
		if not stairs and not outside:continue
		var expected="付费区" if stairs else "非付费区"
		if hall.zone(spot.pos)!=expected or hall.zone(spot.landing)!=expected:
			print("Bad fixture zone ",hall.style,spot.id)
			failed+=1
		if not stairs:continue
		for angle in 16:
			var edge=spot.pos+Vector3.RIGHT.rotated(Vector3.UP,angle*TAU/16)*Rooms.Fixture.USE_RADIUS
			if not hall.is_paid(edge):failed+=1
		for dest in plan.spots:
			if dest.id not in Rooms.EXITS and dest.id not in ["shop","shop_alt","contact","dealer"]:continue
			for leaving in [true,false]:
				var grid=outward if leaving else inward
				var start=spot.landing if leaving else dest.landing
				var goal=dest.pos if leaving else spot.pos
				var a=Vector2i(roundi(start.x),roundi(start.z))
				var b=Vector2i(roundi(goal.x),roundi(goal.z))
				var order=[]
				for id in grid.get_id_path(a,b):
					var pos=Vector3(id.x,0,id.y)
					for frame in [hall.gate,hall.outbound,hall.entry_scan]:
						var local=frame.inverse()*pos
						var half=7.45 if frame==hall.gate else 2.35
						if absf(local.z)<0.6 and absf(local.x)<half and frame not in order:order.append(frame)
				var expected_order=[hall.gate,hall.outbound] if leaving else [hall.entry_scan,hall.gate]
				if order!=expected_order:
					if failed<7:print("Bad checkpoint order ",hall.style," ",hall.turn," ",start," ",goal)
					failed+=1
				walk(plan,grid,start,goal,true)
	# Crossing either floor marking and immediately turning back must be free.
	for frame in [hall.outbound,hall.entry_scan]:
		for sign_z in [-1,1]:
			var direction=frame.basis.z*sign_z
			for offset in [-0.55,0.0,0.55]:
				var center=frame.origin+frame.basis.x*offset
				for step in [0.11,1.52,3.0]:
					var start=center-direction*step*0.5
					var end=plan.move_actor(start,direction*step,true)
					var back=plan.move_actor(end,-direction*step,true)
					if end.distance_to(start+direction*step)>0.001 or back.distance_to(start)>0.001 or hall.lane_hint(start,direction)!="":
						if failed<7:print("Blocked open passage ",hall.style," ",hall.turn," ",start," -> ",end," -> ",back)
						failed+=1

func _initialize():
	for i in 6:
		for z in [Rooms.HALL,Rooms.WING,Rooms.ANNEX]:
			var n=Rooms.scene(i,z).instantiate()
			var sample=Rooms.new()
			var grid=AStarGrid2D.new()
			var masks={}
			var hand=n.shuffle_layout
			for run in range(-1,16):
				n.shuffle_layout=hand and run>=0
				sample.build(i,z,sample.network.primary(i) if z==2 else 2,0,run,n)
				masks[sample.variant]=true
				sample.configure_grid(grid)
				if sample.hall:check_hall(sample)
				for entry in sample.landings:
					for dest in sample.spots:walk(sample,grid,entry,dest.pos)
				for enemy in sample.spawns:walk(sample,grid,enemy[0],sample.spawn)
			print(i,"/",z," masks ",masks.keys())
			n.free()
	# Also check all new stairs and public fixtures on generated networks.
	for run in range(12):
		var plan=Rooms.new()
		plan.network.generate(run)
		for i in 6:
			plan.build(i,Rooms.HALL,Rail.PLATFORMS[plan.network.primary(i)],0,run)
			check_hall(plan)
	print("Traversed ",paths," routes, failures ",failed)
	quit(1 if failed else 0)
