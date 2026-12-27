extends Node3D
## World-space geometry only. The battle owns all positions, lifetimes and hits.
const Battlefield=preload("res://combat/battlefield.gd")
const TRACER=preload("res://combat/tracer.gdshader")
const HEAD_RADIUS=0.13
const PLAYER_TRAIL=1.25
const ENEMY_TRAIL=0.70
var battle:Battlefield
var schools:Dictionary
var hostile_color:Color
var heads:MultiMesh
var tails:MultiMesh

func _init(source:Battlefield,colors:Dictionary,enemy:Color):
	name="Projectiles"
	battle=source
	schools=colors
	hostile_color=enemy
	var ball=SphereMesh.new()
	ball.radius=HEAD_RADIUS
	ball.height=2.0*HEAD_RADIUS
	ball.radial_segments=20
	ball.rings=10
	heads=batch("Heads",ball,true)
	var streak=CylinderMesh.new()
	streak.height=1.0
	streak.top_radius=0.055
	streak.bottom_radius=0.022
	streak.radial_segments=10
	streak.rings=0
	tails=batch("Trails",streak,false)

func batch(label:String,mesh:Mesh,head:bool) -> MultiMesh:
	var data=MultiMesh.new()
	data.transform_format=MultiMesh.TRANSFORM_3D
	data.use_colors=true
	data.mesh=mesh
	var material=ShaderMaterial.new()
	material.shader=TRACER
	material.set_shader_parameter("head",head)
	var node=MultiMeshInstance3D.new()
	node.name=label
	node.multimesh=data
	node.material_override=material
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return data

func clear():
	heads.visible_instance_count=0
	tails.visible_instance_count=0

func _process(_dt:float):
	sync()

func sync():
	var count=battle.bullets.size()
	if count==0:
		if heads.visible_instance_count!=0: clear()
		return
	# Reserve one head and at most two straight sections per projectile.
	if count>heads.instance_count:
		heads.instance_count=maxi(8,nearest_po2(count))
		tails.instance_count=heads.instance_count*2
	var shots=0
	var segments=0
	var bounds=AABB()
	for b in battle.bullets:
		if b.delay>0: continue
		var tint:Color=hostile_color if b.hostile else schools[b.effect.school]
		var tip=Battlefield.tracer_point(b)
		bounds=AABB(tip,Vector3.ZERO) if shots==0 else bounds.expand(tip)
		heads.set_instance_transform(shots,Transform3D(Basis.IDENTITY,tip))
		heads.set_instance_color(shots,tint)
		shots+=1
		if b.travel<=0: continue
		var length=ENEMY_TRAIL if b.hostile else PLAYER_TRAIL
		var tail=Battlefield.tracer_point(b,length)
		# A click can land before the current stride. Blend out the small muzzle
		# offset before the tail leaves the barrel. Never re-aim a flying shot.
		if b.get("from_barrel",false) and b.travel<length and battle.world.driver.action=="field":
			var live:Vector3=battle.world.driver.muzzle_position()
			if live.distance_squared_to(b.muzzle)<0.36:
				tail=live.lerp(tail,smoothstep(length*0.60,length,b.travel))
		bounds=bounds.expand(tail)
		# A close aim point can be inside this streak. Follow the change of
		# height exactly instead of drawing a chord through nearby geometry.
		if b.travel-length<b.aim_distance and b.aim_distance<b.travel and not is_equal_approx(tail.y,tip.y):
			var bend=Battlefield.tracer_point(b,b.travel-b.aim_distance)
			bounds=bounds.expand(bend)
			segments=segment(segments,tail,bend,tint)
			tail=bend
		segments=segment(segments,tail,tip,tint)
	# On GL Compatibility the automatic bounds can still be empty during
	# first-frame culling. Supply the current flight envelope immediately.
	if shots>0:
		heads.custom_aabb=bounds.grow(HEAD_RADIUS)
		tails.custom_aabb=heads.custom_aabb
	heads.visible_instance_count=shots
	tails.visible_instance_count=segments

func segment(index:int,start:Vector3,end:Vector3,tint:Color) -> int:
	var axis=end-start
	if axis.length_squared()<0.000001: return index
	var up=axis.normalized()
	var right=up.cross(Vector3.UP if absf(up.y)<0.999 else Vector3.RIGHT).normalized()
	var basis=Basis(right,axis,right.cross(up))
	tails.set_instance_transform(index,Transform3D(basis,(start+end)*0.5))
	tails.set_instance_color(index,tint)
	return index+1
