extends Node3D

const Rooms=preload("res://rooms.gd")
const Rail = preload("res://rail.gd")
const AMBER = "ffb645"
const ICE = "a6fff6"
const BLACK = "101c2a"
var ink = {}
const font = preload("res://fonts/fusion-pixel-12px-proportional-zh_hans.ttf")
var stage:Node3D
var trains = []
var doors = []
var lamps = []
var signs = []
var glow_tex:GradientTexture2D
var camera:Camera3D
var markers = {}
var gate_lanes=[]
var line_meshes = []
var track_centres=[]
const COUPLER=preload("res://look/Coupler.tscn")
const DRIVER=preload("res://actors/driver.tscn")
const SIGNAL=preload("res://actors/signal.tscn")
const MONSTERS=[preload("res://actors/echo.tscn"),SIGNAL,preload("res://actors/seed.tscn")]
const RIME=preload("res://actors/rime.tscn")
var look=preload("res://look/lighting.gd").new()

func root(parent:Node,pos:=Vector3.ZERO) -> Node3D:
	var n = Node3D.new()
	parent.add_child(n)
	n.position = pos
	return n

func paint(code:String,lit:=false):
	var key = code+str(lit)
	if not ink.has(key):
		var m = StandardMaterial3D.new()
		m.albedo_color = Color(code)
		m.roughness = 0.59
		if lit:
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		ink[key] = m
	return ink[key]

func block(p,x,y,z,w,h,d,c,lit:=false):
	var n = MeshInstance3D.new()
	n.mesh = BoxMesh.new()
	n.position = Vector3(x,y,z)
	n.scale = Vector3(w,h,d)
	n.material_override = paint(c,lit)
	p.add_child(n)
	return n

func pipe(p,x,y,z,r,h,c,lit:=false):
	var n = MeshInstance3D.new()
	var mesh = CylinderMesh.new()
	mesh.radial_segments = 12
	mesh.rings = 1
	mesh.top_radius = r
	mesh.bottom_radius = r
	mesh.height = h
	n.mesh = mesh
	n.position = Vector3(x,y,z)
	n.material_override = paint(c,lit)
	p.add_child(n)
	return n

func batch(p):
	var groups = {}
	for child in p.get_children():
		if child is MeshInstance3D and child.mesh is BoxMesh and not child in line_meshes:
			var mat = child.material_override
			if not groups.has(mat): groups[mat] = []
			groups[mat].append(child)
	for mat in groups:
		var items = groups[mat]
		if items.size()<3: continue
		var node = MultiMeshInstance3D.new()
		var mm = MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = BoxMesh.new()
		mm.instance_count = items.size()
		for i in items.size():
			mm.set_instance_transform(i,items[i].transform)
			items[i].free()
		node.multimesh = mm
		node.material_override = mat
		p.add_child(node)

func words(p,txt,x,y,z,size,c,ground:=false):
	var l = Label3D.new()
	l.font = font
	l.text = txt
	l.font_size = 80
	l.outline_size = 0
	l.pixel_size = size/80.0
	l.position = Vector3(x,y,z)
	l.modulate = Color(c)
	l.double_sided = false
	if ground: l.rotation.x = -PI/2
	p.add_child(l)
	return l

func pool(p,x,y,z,r,d,c,alpha=0.6):
	var a = MeshInstance3D.new()
	var m = StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_texture = glow_tex
	m.albedo_color = Color(Color(c),alpha)
	# Respect the radial texture's alpha. Additive blending can expose the
	# entire quad over a wet platform when transparent draw order changes.
	m.blend_mode = BaseMaterial3D.BLEND_MODE_MIX
	a.mesh = PlaneMesh.new()
	a.scale = Vector3(r,1,d)
	a.material_override = m
	a.position = Vector3(x,y,z)
	a.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.add_child(a)
	return a

func light(p,x,y,z,color,power,r):
	var l = OmniLight3D.new()
	l.light_color = Color(color)
	l.light_energy = power
	l.position = Vector3(x,y,z)
	l.omni_range = r
	l.omni_attenuation = 1.4
	p.add_child(l)
	return l

func setup():
	glow_tex = GradientTexture2D.new()
	glow_tex.width = 128
	glow_tex.height = 128
	glow_tex.fill = GradientTexture2D.FILL_RADIAL
	glow_tex.fill_from = Vector2(0.5,0.5)
	glow_tex.fill_to = Vector2(1,0.5)
	glow_tex.gradient = Gradient.new()
	glow_tex.gradient.colors = PackedColorArray([Color.WHITE,Color(1,1,1,0.34),Color(1,1,1,0)])
	glow_tex.gradient.offsets = PackedFloat32Array([0,0.46,1])
	camera = Camera3D.new()
	add_child(camera)
	# camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.projection = Camera3D.PROJECTION_PERSPECTIVE
	camera.keep_aspect = Camera3D.KEEP_WIDTH
	camera.size = 35.5
	camera.fov = rad_to_deg(2.0*atan(35.5/80.0))
	camera.position = Vector3(3,26,29)
	camera.look_at(Vector3(0,0,-0.55))
	var env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("080c15")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("87abbf")
	env.ambient_light_energy = 0.158
	camera.environment = env
	var sun = DirectionalLight3D.new()
	sun.light_color = Color("8cc8de")
	sun.light_energy = 0.22
	sun.rotation_degrees = Vector3(-26,-143,0)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 75
	add_child(sun)
	build_train()
	build_train()
	add_child(look)
	look.setup(self)

func build_train():
	var train = root(self)
	doors = []
	line_meshes = []
	signs = []
	trains.append({"node":train,"doors":doors,"bands":line_meshes,"signs":signs})
	for i in range(-2,3):
		var x = i*8.0
		var details=COUPLER.instantiate()
		train.add_child(details)
		details.position.x=x
		block(train,x,1.19,0,7.86,2.6,3.18,"a3b7bb")
		block(train,x,2.56,0,7.8,0.18,3.08,"758997")
		block(train,x,1.57,1.595,7.82,1.28,0.06,BLACK)
		block(train,x,-0.29,0,7.51,0.54,2.68,"17252f")
		line_meshes.append(block(train,x,0.66,1.6,7.82,0.33,0.065,ICE,true))
		block(train,x,2.74,0,4.08,0.23,1.86,"6e8798")
		for dx in [-1.33,1.33]:
			for j in range(6):
				block(train,x+dx,2.868,-0.6+j*0.24,1.06,0.025,0.11,"2a4156")
		for z in [-1.29,1.29]:
			block(train,x,2.67,z,7.56,0.07,0.06,"e7faff",true)
		for side in [-1,1]:
			var wx = x+side*2.4
			block(train,wx,1.59,1.637,2.27,1.03,0.05,"ffca82",true)
			block(train,wx,1.59,1.683,0.08,1.03,0.05,BLACK)
			block(train,wx,1.21,1.68,2.25,0.26,0.045,"d78961")
			block(train,x+side*3.51,1.4,1.69,0.09,0.77,0.06,AMBER,true)
			var leaf = root(train,Vector3(x+side*0.49,0,0.11))
			block(leaf,0,1.19,1.74,0.95,2.36,0.074,"8795a2")
			block(leaf,0,1.62,1.81,0.72,1.07,0.07,"152735")
			block(leaf,0,0.68,1.81,0.88,0.26,0.07,BLACK)
			doors.append([leaf,x,side])
		block(train,x,1.2,1.69,1.98,2.44,0.06,"182333",true)
		block(train,x,1.38,1.73,1.83,1.76,0.02,"3b4c57",true)
		block(train,x,1.63,1.75,1.81,0.44,0.018,"e8b582",true)
		block(train,x,1.38,1.77,0.055,1.76,0.014,"b3c5bb",true)
		block(train,x,0.18,1.74,1.93,0.2,0.1,AMBER,true)
		block(train,x,2.39,1.73,1.96,0.07,0.07,ICE,true)
		pool(train,x,0.08,2.7,4,2.52,"ffcb7b",0.35)
		signs.append(words(train,"03",x,2.88,0,0.9,"102535",true))
	for x in [-19.98,19.98]:
		light(train,x,1,1,"ffedbe",4,6)
	if trains.size()==2:
		for i in range(-2,3):
			for side in [-1,1]:
				var x=i*8+side*2.4
				block(train,x,1.6,-1.62,2.3,1.0,0.08,"ffe1aa",true)
				block(train,x,1.6,-1.68,0.08,1.0,0.06,BLACK)
		train.rotation.y=PI
		for sign_node in signs:sign_node.rotate_y(PI)
	batch(train)
	train.visible = false

func move_train(service,t):
	var model = trains[service.track]
	var train = model.node
	var age = t-service.arrival
	train.visible = age >= -3.8 and age < Rail.DWELL+3.8
	if not train.visible:return
	var dir = 1 if service.track==0 else -1
	train.position = track_centres[service.track]+Vector3.RIGHT*dir*2.95*(pow(maxf(0,age-Rail.DWELL),2)-pow(maxf(0,-age),2))
	var opened = Rail.door_fraction(age)
	for move in model.doors:
		move[0].position.x = move[1]+move[2]*(0.49+opened*0.91)
	identify(model,service.id,service.line,dir)

func identify(model,id,line,dir):
	for mesh in model.bands:
		mesh.material_override = paint(Rail.COLORS[line].to_html(false),true)
	for sign_node in model.signs:
		sign_node.text = str(id)+"  "+("→" if dir==1 else "←")

func hero(outfit: PackedScene = DRIVER):
	var p=root(self)
	pool(p,0,0.066,0,2.18,1.58,"02040a",1)
	p.add_child(outfit.instantiate())
	light(p,0.5,3.12,1.3,"ffc282",1.85,4.75).light_cull_mask &= ~4
	ring(p,"ffc465",0.77,0.033)
	return p

func ring(p,c,r,width):
	var n = MeshInstance3D.new()
	n.mesh = TorusMesh.new()
	n.mesh.inner_radius = r-width
	n.mesh.outer_radius = r
	n.material_override = paint(c,true)
	p.add_child(n)
	n.position.y = 0.095
	return n

static func monster_scene(species:String,kind:int) -> PackedScene:
	return RIME if species=="rime" else MONSTERS[kind]

func junk(species:String,kind:int):
	var p=root(self)
	var tint="8aeaff" if species=="rime" else ["c39bf7","ff4729","5edfff"][kind]
	if kind==1:pool(p,0,0.064,0,2.76,2.19,"030208",1.0)
	var sprite=monster_scene(species,kind).instantiate()
	sprite.name="Signal"
	p.add_child(sprite)
	ring(p,tint,0.95,0.039)
	pool(p,0,0.071,0,3.1,3.1,tint,0.24)
	light(p,0,1.41,0.92,tint,1.55,2.45).light_cull_mask &= ~8
	return p

func hide_trains():
	for m in trains:m.node.visible=false

func build_room(plan,n):
	hide_trains()
	if stage:stage.free()
	stage=n
	if n.get_parent():n.reparent(self,false)
	else:add_child(n)
	markers.clear()
	gate_lanes.clear()
	if plan.room==Rooms.HALL:
		gate_lanes=n.get_node("Modules/TicketGates/Lanes").get_children()
		for lane in gate_lanes:
			lane.set_meta("entry",lane.position.x>plan.hall.SPLIT_X)
	lamps.clear()
	if plan.room==5:return
	for site in plan.spots:markers[site.id]=n.get_node(site.path)
	if plan.room!=4:lamps=n.get_node("PowerLights").get_children()
	if plan.room in Rail.PLATFORMS:
		track_centres=plan.tracks
		set_station_signs(plan.station,Rail.line_for(plan.room))
	elif plan.room in Rooms.INTERIORS or plan.room==Rooms.SIDE:
		apply_layout(plan)

# The same gate state drives movement, signs and the two paddles of each lane.
func update_gates(hall,player_position,enemies):
	for lane in gate_lanes:
		var was_open=lane.visible and lane.get_child(0).scale.x<1.0
		# Lane contains only the retractable paddles. Pedestals stay solid.
		lane.visible=not hall.gate_free(lane.position.x)
		if not lane.visible:continue
		var distance=lane.global_position.distance_to(player_position)
		var depth=lane.global_basis.z.dot(player_position-lane.global_position)
		var past_gate=depth if lane.get_meta("entry") else -depth
		if past_gate>0.0:
			# Once opened, let the passenger clear the paddles before closing.
			var lateral=absf(lane.global_basis.x.dot(player_position-lane.global_position))
			distance=INF if lateral>=hall.LANE_WIDTH*0.5 or not was_open else 1.5+past_gate*1.8
		for enemy in enemies:
			distance=minf(distance,lane.global_position.distance_to(enemy.body.position))
		var opening=lerpf(0.06,1.0,smoothstep(1.5,3.6,distance))
		for paddle in lane.get_children():paddle.scale.x=opening

func set_station_signs(index,line):
	for child in stage.find_children("*","Label3D",true,false):
		match child.get_meta("dynamic",""):
			"station":child.text=Rail.NAMES[index]
			"english":child.text=Rail.EN[index]
			"floor":child.text="L U I T E S     /     "+Rail.EN[index]
			"line":child.text=Rail.CODES[line]
	if line==0:return
	for child in stage.find_children("*","",true,false):
		if child.has_meta("line_color"):
			child.material_override=child.material_override.duplicate()
			# Tint the route decals without replacing their authored opacity.
			var opacity=child.material_override.albedo_color.a
			child.material_override.albedo_color=Color(Rail.COLORS[line],opacity)
		elif child is OmniLight3D:child.light_color=Rail.COLORS[line]

func apply_layout(plan):
	var objects=stage.get_node("Obstacles")
	for child in objects.get_children():
		if child is MeshInstance3D:child.visible=false
	for b in plan.obstacles:
		if b[6]!="":
			var item=objects.get_node(NodePath(b[6]))
			if item.get_parent()!=objects:continue # Fixed to an assembled module.
			item.visible=true
			var box=(objects.transform*item.transform)*item.get_aabb()
			if b[7]:item.rotate_y(PI*0.5)
			var center=(objects.transform*item.transform*item.get_aabb()).get_center()
			item.position+=objects.basis.inverse()*(Vector3(b[0],box.get_center().y,b[1])-center)
		else:
			var c="1e394c" if b[5]=="隔墙" else "526778"
			block(stage,b[0],b[4]*0.5,b[1],b[2],b[4],b[3],c)
			block(stage,b[0],b[4],b[1],b[2],0.06,b[3],"243543" if b[5]=="隔墙" else "7895a5")
			if b[5]!="隔墙":words(stage,b[5],b[0],b[4]*1.0+0.05,b[1],0.47,"e2f1fc",true)

func sit(player,seat,in_car):
	var body=player.get_child(1)
	body.heading=0.0
	body.pose("sit",0.0)
	# Place the flat sprite just past the seat lip so the boots stay visible.
	body.position.y=0.0
	player.position=seat+Vector3(0,0,-0.11 if in_car else 0.50)
