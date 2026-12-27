extends SceneTree
# godot --headless --script res://tests/sprite_strike.gd
# A slow contact frame, automatic hit-stop and animation layering, without input.
func _initialize():
	call_deferred("check")

func check():
	var g=load("res://night.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.leave_intro()
	var actor=g.driver
	assert(actor.strike_upper.get_size()==Vector2(21*176,8*144))
	assert(actor.strike_steps.get_size()==Vector2(16*176,16*144))
	for running in [false,true]:
		var cycle=4.1 if running else 3.2
		for direction in 8:
			actor.heading=0.0
			actor.stride=0.0
			actor.sync_view(-direction*TAU/8.0)
			actor.move_feet(0.01,cycle/32,running)
			for step in 16:
				actor.swing(9.0/21,cycle/16,running)
				assert(actor.action=="attack" and actor.texture==actor.strike_upper)
				assert(actor.column==9 and actor.frame==direction*21+9)
				var gait=actor.lighting.get_shader_parameter("gait")
				assert(gait==actor.reveal.get_shader_parameter("gait"))
				assert(gait.x==(step+1)%16 and gait.y==direction+(8 if running else 0))
			# Turning the camera cannot reset either action clock.
			actor.sync_view(-(direction+1)*TAU/8)
			assert(actor.column==9 and actor.gait_frame==(16 if running else 0))
			assert(actor.reveal.get_shader_parameter("gait").y==(direction+1)%8+(8 if running else 0))
			actor.move_feet(0.01,cycle/16,running)
			assert(actor.column==1 and actor.gait_frame==-1)
			var held=actor.stride
			actor.swing(0.7,0,running)
			assert(actor.stride==held and actor.texture==actor.clips.attack)
			assert(actor.reveal.get_shader_parameter("gait").x<0)
	print("PASS 256 gait cels, 8 headings, shader/overlay agreement, return to gait and blocked stride")
	g.clear_mobs()
	g.player.position=Vector3.ZERO
	actor.stride=0
	g.add_enemy(Vector3(2.55,0,0),1,0)
	var foe=g.enemies[0]
	g.start_swing()
	for dt in [0.08,0.08]:
		g.fight(dt,Vector3.RIGHT)
		assert(g.winding and foe.hp==20 and actor.gait_frame>=0)
	g.fight(0.065,Vector3.RIGHT)
	assert(not g.winding and foe.hp==10 and actor.column==9)
	assert(is_equal_approx(actor.stride,g.player.position.x/3.2))
	var held_stride=actor.stride
	var position=g.player.position
	g.fight(0.05,Vector3.RIGHT)
	assert(actor.column==9 and actor.stride==held_stride and position==g.player.position)
	g.fight(0.025,Vector3.RIGHT)
	assert(actor.stride>held_stride and actor.column>9 and foe.hp==10)
	g.try_dash()
	g.fight(0.01,Vector3.ZERO)
	assert(actor.action=="dash" and actor.gait_frame==-1 and not g.winding)
	print("PASS moving strike, 180 ms contact cel, freeze and resume, dash cancellation")
	quit()
