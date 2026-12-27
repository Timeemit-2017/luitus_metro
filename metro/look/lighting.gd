extends Node3D

# The main and reflected cameras share the 3D world. Only solids standing
# above the floor and the two actor layers go into the reflection pass.
const SURFACE=preload("res://look/surface.gdshader")
const MOTES=preload("res://look/dust.gdshader")
const SHAFT=preload("res://look/shaft.gdshader")
const Rooms=preload("res://rooms.gd")
var mirror=SubViewport.new()
var reflected_cam=Camera3D.new()
var finishes={}
var art
const FITTINGS=preload("res://look/fittings.gd")
const CONDUIT=preload("res://look/Conduit.tscn")
const LINING=preload("res://scenes/window_lining.tscn")
const RAIL_BED=preload("res://look/RailBed.tscn")
const THRESHOLD=preload("res://look/Threshold.tscn")
var tunnel_walls=[]

func setup(owner_art):
	art=owner_art
	mirror.name="PuddleReflections"
	resize_reflection()
	get_viewport().size_changed.connect(resize_reflection)
	mirror.world_3d=get_viewport().world_3d
	mirror.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	add_child(mirror)
	reflected_cam.keep_aspect=Camera3D.KEEP_WIDTH
	# The two sprite layers cast into the mirror while ignoring their own fill lights.
	reflected_cam.cull_mask=2|4|8
	reflected_cam.environment=Environment.new()
	reflected_cam.environment.background_mode=Environment.BG_COLOR
	reflected_cam.environment.background_color=Color("030509")
	reflected_cam.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	reflected_cam.environment.ambient_light_color=Color("76c1d9")
	reflected_cam.environment.ambient_light_energy=0.19
	mirror.add_child(reflected_cam)
	for train in art.trains:
		skin(train.node,0,"Train")
		for i in [-2,0,2]:
			art.light(train.node,i*8.0,1.55,2.0,"ff9c4a",6.5,5.5)

func resize_reflection():
	var bounds=get_viewport().get_visible_rect().size
	mirror.size=Vector2i(512,maxi(2,roundi(512.0*bounds.y/maxf(1.0,bounds.x))))

func sync(cam):
	var below=Vector3(1,-1,1)
	reflected_cam.position=cam.position*below
	reflected_cam.look_at(reflected_cam.position-cam.basis.z*below,Vector3.UP)
	reflected_cam.fov=cam.fov
	for wall in tunnel_walls:
		wall.visible=absf(cam.position.z)<11.8 or wall.position.z*cam.position.z<=0

func material(base,finish,wet=0.0):
	var key=[base,finish,wet]
	if not finishes.has(key):
		var mat=ShaderMaterial.new()
		mat.shader=SURFACE
		mat.set_shader_parameter("paint",base)
		mat.set_shader_parameter("finish",finish)
		mat.set_shader_parameter("wetness",wet)
		if wet>0:mat.set_shader_parameter("reflection",mirror.get_texture())
		finishes[key]=mat
	return finishes[key]

func skin(node,room,group=""):
	if node is SubViewport:return
	if node.name in [&"Floor",&"Walls",&"Tracks",&"StationWall",&"Walkways",&"Obstacles",&"UpperRail",&"LowerRail",&"Doors",&"Columns",&"Fixtures",&"Seats"]:
		group=String(node.name)
	if node is GeometryInstance3D and not (node is Label3D):
		var m=node.material_override
		if m is StandardMaterial3D and m.transparency==BaseMaterial3D.TRANSPARENCY_DISABLED:
			var box=node is MultiMeshInstance3D or (node is MeshInstance3D and node.mesh is BoxMesh)
			var floor_tile=group=="Floor" or (group=="Walkways" and node.name in [&"Part_02",&"Part_06"])
			var below=group in ["Tracks","UpperRail","LowerRail","Walkways"]
			if box and not below and not floor_tile:node.layers=3
			if box and m.shading_mode!=BaseMaterial3D.SHADING_MODE_UNSHADED:
				var base=m.albedo_color
				if floor_tile and (node is MeshInstance3D or room in Rooms.Rail.PLATFORMS):
					var car=room==Rooms.CAR
					var wet=0.22 if car else (0.95 if room in Rooms.Rail.PLATFORMS or room==Rooms.TUNNEL else 0.6)
					node.material_override=material(Color("45484b") if car else (base if room in [Rooms.HALL,Rooms.WING,Rooms.ANNEX] else Color("475157")),3 if car else 2,wet)
				elif group=="Walls" or group=="StationWall":
					node.material_override=material(Color("344247"),1)
				elif below and node is MeshInstance3D and node.scale.z>3:
					node.material_override=material(Color("27272d"),4)
				else:
					if group=="Train":base=base.lerp(Color("655952"),0.3)
					if group=="Obstacles":base=base.lerp(Color("414648"),0.46)
					if group=="Seats":base=base.lerp(Color("28433e"),0.63)
					node.material_override=material(base,0)
	for child in node.get_children():skin(child,room,group)

func dust(parent,from,to,radius,tint):
	# Identical layout per light on every visit. Do not perturb the gameplay RNG.
	var rng=RandomNumberGenerator.new()
	rng.seed=hash(from)
	var patch=MultiMeshInstance3D.new()
	var motes=MultiMesh.new()
	var flake=QuadMesh.new()
	flake.size=Vector2(0.054,0.059)
	motes.transform_format=MultiMesh.TRANSFORM_3D
	motes.mesh=flake
	motes.instance_count=64
	for i in motes.instance_count:
		var u=rng.randf_range(0.06,0.91)
		var pos=from.lerp(to,u)+Vector3.RIGHT.rotated(Vector3.UP,rng.randf()*TAU)*radius*rng.randf()*u
		motes.set_instance_transform(i,Transform3D(Basis.IDENTITY,pos))
	patch.multimesh=motes
	var m=ShaderMaterial.new()
	m.shader=MOTES
	m.set_shader_parameter("tint",Color(tint))
	patch.material_override=m
	patch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(patch)

func cone(parent,from,to,tint,spread,power,cast=false,mist=0.0):
	var lamp=SpotLight3D.new()
	parent.add_child(lamp)
	lamp.position=from
	lamp.look_at(parent.to_global(to),Vector3.FORWARD if absf((to-from).normalized().y)>0.99 else Vector3.UP)
	lamp.light_color=Color(tint)
	lamp.light_energy=power
	lamp.spot_range=from.distance_to(to)*1.65
	lamp.spot_angle=spread
	lamp.spot_angle_attenuation=1.15
	lamp.spot_attenuation=1.1
	lamp.shadow_enabled=cast
	lamp.shadow_bias=0.13
	lamp.shadow_normal_bias=1.4
	if mist>0:
		var ray=MeshInstance3D.new()
		var mesh=CylinderMesh.new()
		mesh.top_radius=0.16
		mesh.bottom_radius=1.0
		mesh.height=1.0
		mesh.cap_bottom=false
		mesh.cap_top=false
		mesh.radial_segments=32
		mesh.rings=1
		ray.mesh=mesh
		var m=ShaderMaterial.new()
		m.shader=SHAFT
		m.set_shader_parameter("tint",Color(tint))
		m.set_shader_parameter("density",mist)
		ray.material_override=m
		ray.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		lamp.add_child(ray)
		var distance=from.distance_to(to)
		var radius=distance*tan(deg_to_rad(spread*0.64))
		ray.position.z=-distance*0.5
		ray.rotation.x=PI*0.5
		ray.scale=Vector3(radius,distance,radius)
		dust(parent,from,to,radius,tint)
	return lamp

func dress(plan,stage):
	tunnel_walls.clear()
	var room=plan.room
	skin(stage,room)
	var kit=FITTINGS.new()
	for s in plan.spots:
		var point=art.markers[s.id]
		if s.id in ["job","supply","pack","gear","switch","note","stash","archive"]:
			kit.terminal(point)
		if room in [Rooms.SHELTER,Rooms.SIDE] and s.id=="hall":
			point.add_child(THRESHOLD.instantiate())
	if room in Rooms.Rail.PLATFORMS:
		for strip in stage.get_node("BoardingStrips").get_children():
			if strip is MeshInstance3D and strip.scale.z>0.3:
				var mat=StandardMaterial3D.new()
				mat.albedo_color=Color("d99331")
				mat.emission_enabled=true
				mat.emission=Color("743911")
				strip.material_override=mat
		for col in stage.get_node("Columns").get_children():
			for n in col.get_children():
				if n is OmniLight3D:
					n.light_color=Color("ffa959")
					n.light_energy=1.6
					n.omni_range=4.9
		for lamp in art.lamps:
			lamp.light_color=Color("ffae5c") if lamp.position.z< -5 else Color("64d5d1")
			lamp.light_energy=4.4
		for x in [-18,-9,0,9,18]:
			var warm=x in [-9,9]
			cone(stage,Vector3(x-3,7.5,-4.4),Vector3(x,0,1.8),"ff994a" if warm else "6ed0cd",36,29,abs(x)<10,0.126)
		for x in [-14,-4,6,16]:
			art.light(stage,x,1.1,8.15,"ffa34b",2.7,4.5)
	elif room==Rooms.CAR:
		for lamp in stage.get_node("PowerLights").get_children():
			lamp.light_color=Color("ffa662")
			lamp.light_energy=6.1
		for x in [-9,0,9]:
			for z in [-4,4]:
				art.light(stage,x,2.9,z,"ffc47c",2.2,5.8)
		for x in [-13,-6,1,8,15]:
			cone(stage,Vector3(x,4.8,-3.1),Vector3(x+1,0,0.3),"a0d9ca",39,12,abs(x)<9)
	elif room==Rooms.TUNNEL:
		for tile in stage.get_children():
			if tile.has_node("Walkways"):
				for n in tile.get_children():
					if n is OmniLight3D:
						n.light_color=Color("65dfde")
						n.light_energy=5.8
				for z in [-1,1]:
					var wall=LINING.instantiate()
					tile.add_child(wall)
					wall.position.z=12.88*z
					if z>0:wall.rotate_y(PI)
					var pipes=CONDUIT.instantiate()
					wall.add_child(pipes)
					pipes.position.z=0.16
					tunnel_walls.append(wall)
					skin(wall,room,"StationWall")
					tile.get_node("UpperRail" if z<0 else "LowerRail").add_child(RAIL_BED.instantiate())
					cone(tile,Vector3(-3,5.1,11*z),Vector3(0,0,8*z),"ff9346",44,25,false,0.11)
					art.light(tile,-6,3.45,11.45*z,"ff9141",4.5,6.9)
					art.light(tile,6,3.45,11.45*z,"6acfc8",4.6,6.9)
		for entry in stage.get_children():
			if entry.has_node("Label_06"):
				art.light(entry,0,2.4,1.35,"4dffd0",4.8,5.8)
	else:
		kit.populate(stage,plan)
		var hue=stage.get_meta("key_color",Color("ffbc74" if room==Rooms.SHELTER else "6fd9d1"))
		var fill=stage.get_meta("fill_color",Color("ffa469"))
		var step_x=plan.bounds.x*0.61
		var step_z=plan.bounds.y*0.58
		for x in [-step_x,0.0,step_x]:
			for z in [-step_z,0.0,step_z]:
				var tint=hue if (z==0 or (x==0 and z<0)) else fill
				if plan.hall:
					tint=fill if plan.hall.is_paid(Vector3(x,0,z)) else hue
				cone(stage,Vector3(x-3,7.75,z-4),Vector3(x,0,z),tint,45,31,x==0,0.082)
		if not stage.has_meta("key_color"):
			for lamp in art.lamps:
				lamp.light_color=hue
				lamp.light_energy=2.4
		for s in plan.spots:
			var m=art.markers[s.id]
			art.light(m,0,1.55,0.55,s.color.to_html(false),2.6,4.3)
