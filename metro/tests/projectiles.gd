extends SceneTree
## Headless simulation checks. Append -- --shots=<directory> with a real
## renderer at 1440x810 for the platform depth and projected-area checks.
const NIGHT=preload("res://night.tscn")
var g
var view
var camera:Camera3D

func _initialize():
	call_deferred("run")

func press(key):
	var e=InputEventKey.new()
	e.keycode=key
	e.pressed=true
	g._unhandled_input(e)

func aim_at(point:Vector3):
	g.aim_cursor=camera.unproject_position(point+Vector3.UP*g.battle.SHOT_HEIGHT)

func check_fire():
	g.player.position=Vector3(0,0,3.2)
	press(KEY_2)
	for i in 8:
		g.yaw=TAU*i/8
		g.zoom=13.0 if i%2==0 else 35.5
		g.update_camera(1.0)
		g.battle.bullets.clear()
		g.battle.advance(1.0)
		aim_at(g.player.position+Vector3.RIGHT*4.0)
		g.battle.input("basic")
		view.sync()
		assert(view.heads.visible_instance_count==1 and view.tails.visible_instance_count==0)
		var shot=g.battle.bullets[0]
		assert(shot.muzzle.is_equal_approx(g.driver.muzzle_position()))
		if DisplayServer.get_name()!="headless":
			assert(view.heads.get_instance_transform(0).origin.is_equal_approx(shot.muzzle))
		g.fight(0.016,Vector3.LEFT)
		view.sync()
		assert(view.tails.visible_instance_count==1 and is_equal_approx(shot.travel,0.4))
		if DisplayServer.get_name()!="headless":
			var trail=view.tails.get_instance_transform(0)
			var head=view.heads.get_instance_transform(0).origin
			assert(head.is_equal_approx(g.battle.tracer_point(shot)))
			assert((trail.origin+trail.basis.y*0.5).is_equal_approx(head))
			assert((trail.origin-trail.basis.y*0.5).distance_to(g.driver.muzzle_position())<0.1)
	var before=g.battle.bullets.duplicate(true)
	press(KEY_TAB)
	g._process(0.2)
	view.sync()
	assert(g.battle.bullets==before and view.heads.visible_instance_count==1)
	press(KEY_TAB)
	g.enter(0,0,-1)
	g.clear_mobs()
	assert(view.heads.visible_instance_count==0 and view.tails.visible_instance_count==0)
	print("PASS world muzzle and movement in eight views, pause and room reset")

# Place a known flight sample, independent of the time spent rendering a frame.
func sample(at:Vector3,school:String,travel:=2.0)->Dictionary:
	var hostile=school=="enemy"
	var dir=Vector3.LEFT if hostile else Vector3.RIGHT
	var b=g.battle.launch(at-dir*travel,dir,hostile,"test")
	if not hostile:b.effect={"school":school}
	b.pos=at
	b.travel=travel
	return b

func check_segments():
	var close=sample(Vector3.ZERO,"physical",0.5)
	close.aim_distance=0.25
	close.muzzle.y+=0.35
	var delayed=sample(Vector3.ZERO,"magic")
	delayed.delay=0.1
	view.sync()
	assert(view.heads.visible_instance_count==1 and view.tails.visible_instance_count==2)
	if DisplayServer.get_name()!="headless":
		var a=view.tails.get_instance_transform(0)
		var b=view.tails.get_instance_transform(1)
		assert((a.origin-a.basis.y*0.5).is_equal_approx(close.muzzle))
		assert((a.origin+a.basis.y*0.5).is_equal_approx(b.origin-b.basis.y*0.5))
		assert(b.basis.y.is_equal_approx(Vector3.RIGHT*0.25))
	delayed.delay=0
	for i in 20:sample(Vector3(i,0,1),"enemy")
	view.sync()
	assert(view.heads.visible_instance_count==22 and view.tails.visible_instance_count==23)
	g.battle.bullets.clear()
	view.sync()
	assert(view.heads.visible_instance_count==0 and view.tails.visible_instance_count==0)
	print("PASS close aim bend, delayed fire, enemy rounds and batch resizing")

func start_burst(slots:Array,sockets:={},weapon:="gun"):
	g.clear_mobs()
	g.battle.advance(2.0)
	g.dash=0
	g.player.position=Vector3(0,0,3.2)
	g.yaw=0
	g.zoom=24
	g.update_camera(1)
	var p=g.battle.local_actor
	p.points=2
	p.gun_frame=weapon
	p.kits[weapon]={"slots":slots,"sockets":sockets}
	press(KEY_2)
	aim_at(g.player.position+Vector3.RIGHT*7)
	assert(g.battle.input("basic"))
	# Keep references even when earlier shots leave the room or hit cover.
	return g.battle.bullets.duplicate()

func check_moving_burst():
	var shots=start_burst(["thrice","ready","thrice","ready","ready"],{1:"true",3:"true",4:"true"})
	assert(shots.size()==7 and is_equal_approx(g.battle.local_actor.cd.basic,1.27))
	var first_dir=shots[0].dir
	var first_tip=shots[0].muzzle
	for i in 7:
		var b=shots[i]
		if i>0:
			# Hold the cursor still for the first sidestep, then sweep the aim.
			if i>1:aim_at(g.player.position+Vector3.RIGHT.rotated(Vector3.UP,0.35*(i-1))*7)
			g.fight(0.05,Vector3.FORWARD)
			assert(b.delay>0 and b.travel==0)
			g.fight(0.045 if i==1 else 0.04,Vector3.FORWARD)
			assert(is_equal_approx(b.travel,0.005*b.speed))
			assert(b.base.distance_to(shots[i-1].base)>0.4)
			assert(not b.dir.is_equal_approx(shots[i-1].dir))
		assert(b.delay==0 and b.effect.key=="true" and g.battle.local_actor.points==2)
		assert(b.base.is_equal_approx(g.player.position) and b.muzzle.is_equal_approx(g.driver.muzzle_position()))
		var origin=b.pos-b.dir*b.travel
		assert(origin.distance_to(Vector3(b.muzzle.x,b.base.y,b.muzzle.z))<0.001)
		assert((origin+b.dir*b.aim_distance).distance_to(g.gun_target())<0.001)
		assert(is_equal_approx((b.pos+b.dir*b.left).distance_to(b.base),15.0))
		assert(shots[0].dir==first_dir and shots[0].muzzle==first_tip)
		view.sync()
		if DisplayServer.get_name()!="headless":
			var last=view.heads.visible_instance_count-1
			assert(view.heads.get_instance_transform(last).origin.is_equal_approx(g.battle.tracer_point(b)))
			if i>0:
				var tail=view.tails.get_instance_transform(view.tails.visible_instance_count-1)
				assert((tail.origin-tail.basis.y*0.5).distance_to(b.muzzle)<0.001)
	print("PASS seven moving true shots, fixed and moving reticle, 15 m range and unchanged airborne rounds")

func check_burst_edges():
	var shots=start_burst(["","guide","","fan","round",""],{},"switch")
	assert(shots.size()==4)
	g.player.position.x+=1
	aim_at(g.player.position+Vector3.FORWARD*4)
	g.battle.fly(0.1)
	var center=shots[1]
	assert(center.muzzle.is_equal_approx(g.driver.muzzle_position()) and center.base==g.player.position)
	assert(center.dir.dot(shots[0].dir)<0.5)
	for i in [2,3]:
		var side=shots[i]
		assert(side.muzzle==center.muzzle and side.delay==0 and side.travel==center.travel)
		assert(is_equal_approx(side.dir.angle_to(center.dir),deg_to_rad(15)))
	assert(is_equal_approx(shots[2].dir.angle_to(shots[3].dir),deg_to_rad(30)))
	# Only the new barrel is behind the wall. The first bullet is free to fly.
	shots=start_burst(["twice","guide","","",""])
	g.player.position.z-=2
	aim_at(g.player.position+Vector3.RIGHT*6)
	g.plan.walls.append(Rect2(0.72,g.player.position.z,0.50,1.2))
	g.battle.fly(0.1)
	g.plan.walls.pop_back()
	assert(g.battle.bullets==[shots[0]])
	shots=start_burst(["thrice","guide","","",""])
	g.facing=Vector3.RIGHT
	g.try_dash()
	g.fight(0.05,Vector3.ZERO)
	g.fight(0.05,Vector3.ZERO)
	assert(g.driver.action=="dash" and shots[1].base==g.player.position)
	g.dash=0
	press(KEY_1)
	g.fight(0.05,Vector3.ZERO)
	g.fight(0.04,Vector3.LEFT)
	assert(g.driver.action!="field" and shots[2].base==g.player.position and shots[2].effect.key=="guide")
	g.clear_mobs()
	print("PASS delayed switch fan, new barrel collision, dash and weapon swap during a burst")

func frame(path:="")->Image:
	# Sample after the normal process pass has synced world geometry.
	await process_frame
	await RenderingServer.frame_post_draw
	var image=root.get_texture().get_image()
	if path!="":assert(image.save_png(path)==OK)
	return image

func changed_pixels(bg:Image,shot:Image,center:Vector3,radius:int)->int:
	var p=Vector2i(camera.unproject_position(center+Vector3.UP*g.battle.SHOT_HEIGHT))
	var count=0
	for x in range(p.x-radius,p.x+radius+1):
		for y in range(p.y-radius,p.y+radius+1):
			var delta=bg.get_pixel(x,y)-shot.get_pixel(x,y)
			if absf(delta.r)+absf(delta.g)+absf(delta.b)>0.35:count+=1
	return count

func render(folder:String):
	assert(DisplayServer.get_name()!="headless")
	g.hud.hide()
	g.yaw=0
	g.zoom=15.0
	var column=g.art.stage.get_node("Columns/Column6").global_position
	g.player.position=column+Vector3(-3,0,-2)
	g.update_camera(1.0)
	var rear=column+Vector3.FORWARD*2
	var front=column+Vector3.BACK*2
	var bg=await frame()
	var bullet=sample(rear,"magic")
	sample(front,"enemy")
	var blocked=await frame(folder.path_join("column.png"))
	assert(changed_pixels(bg,blocked,rear,4)==0)
	assert(changed_pixels(bg,blocked,rear+Vector3.LEFT*0.35,2)==0)
	assert(changed_pixels(bg,blocked,rear+Vector3.LEFT,2)>8)
	assert(changed_pixels(bg,blocked,front,4)>50)
	assert(changed_pixels(bg,blocked,front+Vector3.RIGHT*0.45,2)>8)
	bullet.travel+=1.0
	bullet.pos.x+=1.0
	var after=await frame(folder.path_join("emerge.png"))
	assert(changed_pixels(bg,after,rear+Vector3.RIGHT,4)>50)
	assert(changed_pixels(bg,after,rear,2)==0)
	g.battle.bullets.clear()
	g.player.position=Vector3(-3,0,0)
	g.zoom=24.0
	g.update_camera(1.0)
	bg=await frame()
	var far_point=Vector3(0,0,-4.5)
	var near_point=Vector3(0,0,4.5)
	sample(far_point,"physical",0.0)
	sample(near_point,"physical",0.0)
	var scale_test=await frame(folder.path_join("perspective.png"))
	var far_area=changed_pixels(bg,scale_test,far_point,13)
	var near_area=changed_pixels(bg,scale_test,near_point,13)
	assert(far_area>30 and near_area>1.25*far_area)
	g.battle.bullets.clear()
	g.zoom=13.0
	g.yaw=PI/4
	g.update_camera(1.0)
	aim_at(g.player.position+Vector3.RIGHT*4)
	g.battle.fire_gun(1,[{"school":"true","fan":true}])
	g.fight(0.032,Vector3.RIGHT)
	g.update_camera(1.0)
	await frame(folder.path_join("moving.png"))
	print("PASS render: occluded head and streak, front and emerging shots, near/far pixels ",near_area,"/",far_area)

func run():
	g=NIGHT.instantiate()
	root.add_child(g)
	g.set_process(false)
	g.setup_run(41,true)
	press(KEY_T)
	g.enter(0,0,-1)
	g.clear_mobs()
	view=g.projectiles
	camera=g.art.camera
	check_fire()
	check_segments()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):await render(arg.trim_prefix("--shots="))
	check_moving_burst()
	check_burst_edges()
	g.free()
	quit()
