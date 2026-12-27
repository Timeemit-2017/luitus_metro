# Deterministic, silent shots of the running game. Run from metro with
# --script ../art_src/reel.gd --fixed-fps 30 --disable-vsync
extends SceneTree
const FPS=30
const DT=1.0/FPS
const END=348
var stage
var step=-4
var folder=ProjectSettings.globalize_path("res://../build/reel")
var raw: FileAccess

func _initialize():
	DirAccess.make_dir_recursive_absolute(folder)
	raw=FileAccess.open(folder+"/reel.rgb",FileAccess.WRITE)
	stage=load("res://night.tscn").instantiate()
	root.add_child(stage)

func begin():
	stage.set_process(false)
	stage.set_process_unhandled_input(false)
	stage.hud.visible=false
	stage.t=13
	stage.leave_intro()
	stage.player.get_child(3).visible=false
	stage.art.markers.hall.visible=false
	stage.clear_mobs()
	stage.player.position=Vector3(0,0,-1.70)
	stage.facing=Vector3.BACK

func shift(pressed):
	var key=InputEventKey.new()
	key.physical_keycode=KEY_SHIFT
	key.pressed=pressed
	Input.parse_input_event(key)
	Input.flush_buffered_events()

func _process(_dt):
	if step>0:
		var capture=root.get_texture().get_image()
		capture.convert(Image.FORMAT_RGB8)
		if step==1:print(capture.get_size())
		raw.store_buffer(capture.get_data())
		if step-1 in [0,27,54,68,81,89,104,124,152,178,184,202,206,233,243,259,266,276,278,282,290,311,316,332,343]:
			capture.save_png(folder+"/v%04d.png"%(step-1))
	if step>=END:return true
	if step==-4:begin()
	if step<0:
		step+=1
		return false
	var direction=Vector3.ZERO
	var target=stage.player.position
	var width=9.4
	if step<144:
		stage.yaw=-0.68+TAU*smoothstep(5.0,140.0,float(step))
		width=8.8+1.8*sin(PI*step/144.0)
	elif step<222:
		if step==144:
			stage.player.position=Vector3(-12.5,0,3.5)
			stage.yaw=0.10
		if step==174:shift(true)
		if step==204:stage.try_dash()
		if step==214:shift(false)
		if step<215:direction=Vector3.RIGHT
		width=11.0
		target=stage.player.position+Vector3.RIGHT*0.86
	else:
		if step==222:
			stage.player.position=Vector3(-2.8,0,-2.7)
			stage.yaw=0.02
			stage.add_enemy(Vector3(3,0,-2.7),1,0)
			stage.invuln=0.0
		if step>=234 and step<=240:direction=Vector3.RIGHT
		if step in [273,305]:stage.start_swing()
		if step>=266 and step<=271:direction=Vector3.LEFT
		if step==272:direction=Vector3.RIGHT
		width=10.8
		target=Vector3(0,0,-2.7)
	stage.dash-=DT
	stage.cool-=DT
	stage.invuln-=DT
	stage.t+=DT
	stage.fight(DT,direction)
	stage.update_world()
	stage.art.markers.hall.visible=false
	if step in [144,178,205,239,264,273,280,310,322,346]:
		print(step," ",stage.player.position," ",stage.driver.action," ",stage.enemies.size()," alive")
	var center=target+Vector3.UP*1.05
	var cam=stage.art.camera
	var inclination=stage.TILT if step<144 else 0.39
	cam.position=center+Vector3(0,sin(inclination),cos(inclination)).rotated(Vector3.UP,stage.yaw)*40
	cam.fov=rad_to_deg(2.0*atan(width/80.0))
	cam.look_at(center)
	stage.art.look.sync(cam)
	stage.sync_actors()
	step+=1
	return false

