extends SceneTree
## Run from metro with godot --headless --script res://tests/coat_motion.gd
const COAT=preload("res://actors/trench.tscn")
const PATCH=Vector2i(88,44)
const FRAME=Vector2i(176,144)

func _initialize():
	call_deferred("check")

func check():
	var actor=COAT.instantiate()
	root.add_child(actor)
	var cloth=actor.hem_layers.get_image()
	var sheets=actor.clips.duplicate()
	sheets.merge({"upper":actor.strike_upper,"field":actor.field_pose,
		"field_upper":actor.field_upper,"brake":actor.brake_pose})
	var composed=Image.create(88,44,false,Image.FORMAT_RGBA8)
	var original=Image.create(88,44,false,Image.FORMAT_RGBA8)
	var count=0
	for key in sheets:
		var page=sheets[key].get_image()
		assert(page.get_height()==FRAME.y*8)
		for col in int(page.get_width()/float(FRAME.x)):
			var index=actor.HEM_START[key]+col
			for side in 8:
				var origin=Vector2i((index%11)*3*PATCH.x,(floori(index/11.0)*8+side)*PATCH.y)
				original.fill(Color.TRANSPARENT)
				composed.fill(Color.TRANSPARENT)
				var src=Vector2i(col,side)*FRAME+Vector2i(44,72)
				original.blend_rect(page,Rect2i(src,PATCH),Vector2i.ZERO)
				for plane in 3:
					composed.blend_rect(cloth,Rect2i(origin+Vector2i(plane*PATCH.x,0),PATCH),Vector2i.ZERO)
				assert(original.get_data()==composed.get_data(),"%s, direction %d, cel %d"%[key,side,col])
				count+=1
	assert(count==960)
	print("PASS 960 layer patches reassemble without seams or hidden equipment")
	actor.face(Vector3.RIGHT)
	actor.sync_view(0.0)
	for i in 40:actor.move_feet(0.02,0.21,true)
	var tip=actor.cloth_tip
	assert(actor.last_bend.z < -10)
	actor.sync_view(PI)
	assert(actor.last_bend.z > 10 and actor.cloth_tip==tip)
	actor.sync_view(0.0)
	actor.move_feet(0.02,0)
	assert(actor.action=="brake" and actor.last_bend.z < -8)
	assert(actor.lighting.get_shader_parameter("hem_bend")==actor.reveal.get_shader_parameter("hem_bend"))
	var overshoot=false
	for i in 35:
		actor.move_feet(0.02,0)
		if actor.last_bend.z>0:overshoot=true
	assert(overshoot and actor.action=="idle" and actor.last_bend==Vector4.ZERO)
	for step in [0.17,0.70]:
		actor.stride=step
		actor.move_feet(0.02,0.01,true)
		actor.move_feet(0.02,0)
		assert(actor.action=="brake" and actor.column==(0 if step<0.5 else 5))
		actor.swing(9.0/21,0.1,false)
		assert(actor.action=="attack" and actor.column==9)
		assert(actor.lighting.get_shader_parameter("hem_origin")==actor.reveal.get_shader_parameter("hem_origin"))
	print("PASS camera projection, follow-through, settling and interruptible stops on both feet")
	quit()
