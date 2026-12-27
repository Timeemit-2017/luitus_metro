extends "res://scenes/room.gd"
## Plans contains the editable pivots of each station layout. The meshes under
## Shell, Obstacles, etc. are drawn in the Through arrangement in the editor.
@export_group("Concourse")
@export_enum("随机:-1", "直通:0", "错位:1", "分流:2", "转角:3", "中央围合:4") var floor_plan:int = -1
@export_enum("随机:-1", "下方:0", "右侧:1", "上方:2", "左侧:3") var paid_side:int = -1

# A lightweight copy of the checkpoint frames survives the spawn prepass.
# Each frame's local +Z faces the inside of the station.
class Layout:
	const GATE_HALF_DEPTH = 1.45
	const GATE_HALF_WIDTH = 7.5
	const LANE_WIDTH = 3.0
	var gates_powered := true
	var held_lane_x := INF
	# The pedestal between lanes 1 and 2 separates two exits from three entrances.
	const SPLIT_X = -1.5
	const DIVIDER_WIDTH = 0.46
	const STAIR_BUFFER = 1.5
	var style:String
	var turn:int
	var gate:Transform3D
	var screen:Transform3D
	var outbound:Transform3D
	var entry_scan:Transform3D
	const EXIT_HALF_WIDTH=2.35
	const ENTRY_HALF_WIDTH=1.85
	var extent:Vector2
	# Footprint in gate-local XZ, including the gate threshold at z=0.
	var paid_box:Rect2
	var check_half_width:float
	var floor_signs:Array[Rect2]=[]
	var divider:Array[Transform3D]=[]
	var bend_z:float
	var scanner_split:float

	func set_boundaries(pivots:Dictionary):
		if style=="Island":
			var inverse:Transform3D=pivots[&"Gate"].inverse()
			var left:Vector3=inverse*pivots[&"BackLeft"].origin
			var right:Vector3=inverse*pivots[&"BackRight"].origin
			paid_box=Rect2(left.x,0,right.x-left.x,right.z)
			check_half_width=(inverse*pivots[&"CheckRight"].origin).x
		else:
			var size=extent if turn%2==0 else Vector2(extent.y,extent.x)
			var offset=gate.inverse()*Vector3.ZERO
			paid_box=Rect2(offset.x-size.x,0,2*size.x,size.y+offset.z)
		build_divider()

	# Connect the gate pedestal to the solid partition beside the scanner.
	# In gate coordinates the path is straight, dog-legged or a right angle.
	func build_divider():
		var target=gate.inverse()*screen.origin
		var start=-1.24
		var corner=style=="Corner"
		var straight=not corner and absf(target.x-SPLIT_X)<=1.55
		bend_z=target.z+0.32 if straight else target.z*0.58
		if corner:bend_z=target.z
		scanner_split=SPLIT_X if straight else target.x
		divider.append(fence(SPLIT_X,(start+bend_z)*0.5,DIVIDER_WIDTH,start-bend_z))
		if straight:return
		var end=target.x-0.32 if corner else target.x
		divider.append(fence((SPLIT_X+end)*0.5,bend_z,absf(end-SPLIT_X)+DIVIDER_WIDTH,DIVIDER_WIDTH))
		if not corner:
			var finish=target.z+0.32
			divider.append(fence(end,(bend_z+finish)*0.5,DIVIDER_WIDTH,bend_z-finish))

	func map_rect() -> Rect2:
		var a=gate*Vector3(paid_box.position.x,0,0)
		var b=gate*Vector3(paid_box.end.x,0,paid_box.end.y)
		return Rect2(a.x,a.z,b.x-a.x,b.z-a.z).abs()

	func paid_depth(point:Vector3) -> float:
		return gate.basis.z.dot(point-gate.origin)

	func is_paid(point:Vector3) -> bool:
		var q=gate.inverse()*point
		return q.z>GATE_HALF_DEPTH and paid_box.has_point(Vector2(q.x,q.z))

	# All dimensions are measured along the inward normal of the actual gates.
	# Include the entire interaction circle, the landing and both handrails.
	func stair_correction(stair:Node3D) -> Vector3:
		var local=gate.inverse()*stair.transform
		var landing=local*Vector3(stair.arrival_offset.x,0,stair.arrival_offset.y)
		var radius:float=stair.USE_RADIUS
		var footprint=Rect2(local.origin.x-radius,local.origin.z-radius,radius*2,radius*2)
		footprint=footprint.expand(Vector2(landing.x,landing.z))
		for part in stair.get_children():
			if part is MeshInstance3D:
				var box=(local*part.transform)*part.get_aabb()
				footprint=footprint.merge(Rect2(box.position.x,box.position.z,box.size.x,box.size.z))
		var inside=paid_box.grow(-0.5)
		var dx=clampf(0.0,inside.position.x-footprint.position.x,inside.end.x-footprint.end.x)
		var dz=clampf(0.0,GATE_HALF_DEPTH+STAIR_BUFFER-footprint.position.y,inside.end.y-footprint.end.y)
		return gate.basis*Vector3(dx,0,dz)

	func security_depth(point:Vector3) -> float:
		return screen.basis.z.dot(point-screen.origin)

	# On restoration, keep just the occupied lane open until the passenger
	# clears the pedestals. No timer can close the paddles on a stationary actor.
	func set_gate_power(on:bool,point:Vector3):
		if on==gates_powered and held_lane_x==INF:return
		var q=gate.inverse()*point
		if not on or absf(q.z)>GATE_HALF_DEPTH or absf(q.x)>=GATE_HALF_WIDTH:
			held_lane_x=INF
		elif not gates_powered:
			held_lane_x=snappedf(q.x,LANE_WIDTH)
		elif absf(q.x-held_lane_x)>=LANE_WIDTH*0.5:
			held_lane_x=INF
		gates_powered=on

	func gate_free(local_x:float) -> bool:
		return not gates_powered or absf(local_x-held_lane_x)<LANE_WIDTH*0.5

	# Only the ticket gate paddles at local z=0 block reverse crossings.
	# The scanner and exit are open both ways, separated by the solid divider.
	func passenger_step(before:Vector3,after:Vector3) -> Vector3:
		var lane=gate.inverse()*after
		if absf(lane.x)<GATE_HALF_WIDTH and not gate_free(lane.x):
			var previous=paid_depth(before)
			var entering=lane.x>SPLIT_X
			if (entering and previous>=0 and lane.z<0) or (not entering and previous<=0 and lane.z>0):
				return after-gate.basis.z*(lane.z-previous)
		return after

	func lane_hint(point:Vector3,facing:Vector3) -> String:
		var lane=gate.inverse()*point
		if absf(lane.x)<GATE_HALF_WIDTH and absf(lane.z)<2.3 and not gate_free(lane.x):
			if lane.x>SPLIT_X and lane.z>=0 and facing.dot(gate.basis.z)<0:
				return "进站专用 · 请从黄色闸机出站"
			if lane.x<SPLIT_X and lane.z<=0 and facing.dot(gate.basis.z)>0:
				return "出站专用 · 请从青色安检口进站"
		return ""

	func zone(point:Vector3) -> String:
		if is_paid(point):return "付费区"
		if style=="Island":
			var q=gate.inverse()*point
			if not paid_box.has_point(Vector2(q.x,q.z)) and (q.z>0 or absf(q.x)>check_half_width):return "非付费区"
		if paid_depth(point)>=-GATE_HALF_DEPTH:return "闸机"
		if security_depth(point)<-1.55:return "非付费区"
		var entry=entry_scan.inverse()*point
		if absf(entry.z)<=1.55 and absf(entry.x)<ENTRY_HALF_WIDTH:return "进站安检"
		var exit_local=outbound.inverse()*point
		if absf(exit_local.z)<=1.55 and absf(exit_local.x)<EXIT_HALF_WIDTH:return "出站通道"
		var local=gate.inverse()*point
		var split=SPLIT_X if local.z>bend_z else scanner_split
		return "已安检区" if local.x>split else "出站通道"

	func lane_at(point:Vector3) -> bool:
		var q=gate.inverse()*point
		if absf(q.x)<9.2 and absf(q.z)<5.8:return true
		# Preserve turning space on both sides of the partition in long halls.
		for section in divider:
			var d=gate.basis.inverse()*(point-section.origin)
			if absf(d.x)<section.basis.x.length()*0.5+2.3 and absf(d.z)<section.basis.z.length()*0.5+2.3:return true
		for frame in [outbound,entry_scan]:
			q=frame.inverse()*point
			if absf(q.x)<3.7 and absf(q.z)<6.4:return true
		return false

	# Fill the gaps to the perimeter, including the T junction of the
	# corner hall. Only the inbound opening has a metal detector.
	func barrier(span:String) -> Transform3D:
		var frame=gate if span.begins_with("gate") else screen
		var along_z=absf(frame.basis.x.z)>0.5
		var half=extent.y if along_z else extent.x
		var shift=frame.basis.x.dot(frame.origin)
		var lo=-half-0.53-shift
		var hi=half+0.53-shift
		if style=="Island":
			var front=paid_box.position.x
			var end=paid_box.end.x
			var back=paid_box.end.y
			var check=gate.basis.z.dot(gate.origin-screen.origin)
			match span:
				"island_back":return fence((front+end)*0.5,back,end-front+0.52,0.52)
				"island_left":return fence(front,back*0.5,0.52,back)
				"island_right":return fence(end,back*0.5,0.52,back)
				"check_left":return fence(-check_half_width,-check*0.5,0.52,check)
				"check_right":return fence(check_half_width,-check*0.5,0.52,check)
			lo=front if frame==gate else -check_half_width
			hi=end if frame==gate else check_half_width
		if not span.begins_with("gate") and style=="Corner":
			hi=frame.basis.x.dot(gate.origin-frame.origin)
		var left=frame.basis.x.dot(outbound.origin-frame.origin)
		var right=frame.basis.x.dot(entry_scan.origin-frame.origin)
		match span:
			"gate_west":hi=-7.63
			"gate_east":lo=7.63
			"scan_west":hi=left-EXIT_HALF_WIDTH
			"scan_east":lo=right+4.18
			"scan_center":
				lo=left+EXIT_HALF_WIDTH
				hi=right-1.96
		assert(hi>lo)
		var depth=0.52 if frame==gate else 0.6
		return frame*Transform3D(Basis.from_scale(Vector3(hi-lo,1.65,depth)),Vector3((hi+lo)*0.5,0.825,0))

	func fence(x:float,z:float,w:float,d:float) -> Transform3D:
		return gate*Transform3D(Basis.from_scale(Vector3(w,1.65,d)),Vector3(x,0.825,z))

var originals={}

# Shuffle a deck per run, not per entry. Even a short six-stop network gets
# all five plans and all compass directions. No dependency on visit order.
func deal(seed_value:int,index:int,count:int=4) -> int:
	var deck=range(count)
	var rng=RandomNumberGenerator.new()
	rng.seed=seed_value
	while deck.size()<6:deck.append(rng.randi_range(0,count-1))
	for i in range(deck.size()-1,0,-1):
		var j=rng.randi_range(0,i)
		var k=deck[j]
		deck[j]=deck[i]
		deck[i]=k
	return deck[index]

func arrange(index:int,seed_value:int) -> Layout:
	var state=Layout.new()
	var style=floor_plan if floor_plan>=0 else deal(seed_value+541,index,$Plans.get_child_count())
	var turn=paid_side if paid_side>=0 else deal(seed_value+1259,index)
	if not shuffle_layout:
		style=0
		turn=0
	var rotate=Transform3D(Basis(Vector3.UP,turn*PI*0.5).orthonormalized(),Vector3.ZERO)
	var base=$Plans/Through
	var selected=$Plans.get_child(style)
	state.style=selected.name
	state.turn=turn
	state.extent=Vector2(bounds.y,bounds.x) if turn%2 else bounds
	var pivots={}
	for slot in selected.get_children():pivots[slot.name]=slot.transform
	if shuffle_layout:
		var rng=RandomNumberGenerator.new()
		rng.seed=seed_value+index*7159+273
		for pair in [[&"StairL",&"StairR"],[&"ExitA",&"ExitB"]]:
			for id in pair:
				if rng.randi_range(0,1):pivots[id]=pivots["Alt"+String(id)]
			if rng.randi_range(0,1):
				var temp=pivots[pair[0]]
				pivots[pair[0]]=pivots[pair[1]]
				pivots[pair[1]]=temp
		# Keep the short Through corridor straight. Other layouts have room to turn.
		var gate_shift=rng.randi_range(-2,2) if state.style!="Corner" else rng.randi_range(0,2)
		if state.style=="Island":gate_shift=0
		for id in [&"Gate",&"LeftBooth",&"RightBooth"]:
			pivots[id].origin.x+=gate_shift
		if state.style not in ["Corner","Island"]:
			var shift=rng.randi_range(-1,1)
			if state.style=="Through":shift=maxi(-2,gate_shift-1)
			for id in [&"Screen",&"ExitLane",&"EntryScan"]:
				pivots[id].origin.x+=shift
	state.gate=rotate*pivots[&"Gate"]
	state.screen=rotate*pivots[&"Screen"]
	state.outbound=rotate*pivots[&"ExitLane"]
	state.entry_scan=rotate*pivots[&"EntryScan"]
	state.set_boundaries(pivots)
	for id in [&"Paid",&"Outside"]:
		var anchor:Vector3=rotate*pivots[id].origin
		state.floor_signs.append(Rect2(anchor.x-2.6,anchor.z-0.85,5.2,2.75))
	# Move entire assemblies, including their labels and power lights. Read
	# collision, ground markers and arrival offsets from the resulting nodes.
	for group in [$Shell,$Floor,$Obstacles,$Fixtures,$PowerLights,$Modules,$Markings]:
		for obj in group.get_children():
			if not originals.has(obj):originals[obj]=obj.transform
			obj.transform=originals[obj]
			if group==$Fixtures:obj.visible=true
			if obj.has_meta("divider"):
				var i:int=obj.get_meta("divider")
				obj.visible=i<state.divider.size()
				if obj.visible:obj.transform=state.divider[i]
				continue
			if obj.has_meta("only_plan"):
				obj.visible=state.style==obj.get_meta("only_plan")
				if not obj.visible:continue
			if obj.has_meta("span"):
				obj.transform=state.barrier(obj.get_meta("span"))
				continue
			if not shuffle_layout:continue
			var mount=obj.get_meta("mount","")
			var frame=rotate
			if mount!="":
				frame*=pivots[mount]*base.get_node(NodePath(mount)).transform.inverse()
			obj.transform=frame*originals[obj]
			if group==$Markings and obj is Label3D and obj.position.y<0.1:
				orient_sign(obj,state,rotate*pivots[&"Paid"])
	for sign_node in $Modules/TicketGates/Markings.get_children():
		if sign_node is Label3D and sign_node.position.y<0.1 and sign_node.text not in ["▲","▼"]:
			orient_sign(sign_node,state,rotate*pivots[&"Paid"])
			sign_node.basis=state.gate.basis.inverse()*sign_node.basis
	$Modules/ExitLane/ExitOnly.basis=state.outbound.basis.inverse()*Basis(Vector3.RIGHT,-PI/2)
	$Modules/EntryScan/InOnly.basis=state.entry_scan.basis.inverse()*Basis(Vector3.RIGHT,-PI/2)
	# Enforce the same constraint for shuffled layouts and hand-placed stairs.
	for stair in $Fixtures.get_children():
		if not stair.action_id.begins_with("line"):continue
		var shift=state.stair_correction(stair)
		if shift.is_zero_approx():continue
		stair.position+=shift
		for lamp in $PowerLights.get_children():
			if lamp.get_meta("mount","")==stair.get_meta("mount"):lamp.position+=shift
	return state

# The two printed arrows follow the gate axis. Keep the words legible
# from the default camera, even if the paid hall is at the top or side.
func orient_sign(sign_node:Label3D,state:Layout,paid:Transform3D):
	var words=sign_node.text
	if words in ["▲","▼"]:return
	if words=="自助售票":
		if sign_node.basis.x.x< -0.9:sign_node.rotate_y(PI)
		return
	sign_node.rotation=Vector3(-PI/2,0,0)
	if "出 站" in words:
		sign_node.text=["↑  出 站","←  出 站","↓  出 站","出 站  →"][state.turn]
	elif "进 站" in words:
		sign_node.text=["进 站  ↓","进 站  →","进 站  ↑","←  进 站"][state.turn]
	elif words.begins_with("P A I D"):
		sign_node.position=paid.origin+Vector3(0,0.046,1.27)
	elif "出 口" in words:
		sign_node.text=["出 口  →","↑  出 口","←  出 口","出 口  ↓"][state.turn]
