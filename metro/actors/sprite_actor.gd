extends Sprite3D
## One sheet per action, rows turn in 45-degree steps from facing the viewer.
## The pivot stays at the feet across every clip and every viewing direction.

@export var clips: Dictionary[String, Texture2D]
@export var strike_upper: Texture2D
@export var strike_steps: Texture2D
@export var field_upper: Texture2D
@export var field_pose: Texture2D
## Barrel tip in each field cel, in pixels from its top left, in atlas order.
@export var muzzle_pixels: PackedVector2Array
var gait_y := 0
var travel_angle := 0.0
var view_angle := 0.0
@export var reveal_behind_walls := false
@export var waxed_coat := false
@export var hem_layers: Texture2D
@export var brake_pose: Texture2D
const BRAKE_FRAME := 0.028
var brake_age := 0.0
var brake_offset := 0
# These offsets follow the Aseprite export order. Gait values are the
# vertical positions of the pelvis in art_src/trench/draw.py.
const HEM_START := {"idle":0,"walk":12,"run":28,"dash":44,"attack":52,
	"sit":73,"field":81,"upper":85,"field_upper":106,"brake":110}
const WALK_DROP := [2,3,2,0,-1,-1,0,1]
const RUN_DROP := [1,4,5,3,0,-3,-5,-4]
var cloth_mid := Vector2.ZERO
var cloth_tip := Vector2.ZERO
var mid_velocity := Vector2.ZERO
var tip_velocity := Vector2.ZERO
var last_bend := Vector4.ZERO
var last_origin := Vector2(-1,-1)
const STEP := TAU / 8.0
const MARGIN := 0.0436 # 2.5 degrees of hysteresis at octant boundaries.
const WIDTH := 176

var heading := 0.0
var sector := -1
var action := ""
var column := 0
var stride := 0.0
var gait_frame := -1
var breath := 0.0
var reveal: ShaderMaterial
var lighting := ShaderMaterial.new()

func _ready() -> void:
	lighting.shader = preload("res://actors/lighting.gdshader")
	lighting.set_shader_parameter("signal_armor",clips.has("strike"))
	lighting.set_shader_parameter("waxed_coat",waxed_coat)
	if hem_layers: lighting.set_shader_parameter("hem_layers",hem_layers)
	if strike_steps: lighting.set_shader_parameter("steps",strike_steps)
	material_override = lighting
	if reveal_behind_walls:
		reveal = ShaderMaterial.new()
		reveal.shader = preload("res://look/behind_walls.gdshader")
		if hem_layers: reveal.set_shader_parameter("hem_layers",hem_layers)
		if strike_steps: reveal.set_shader_parameter("steps",strike_steps)
		material_overlay = reveal
	pose("idle",0.0)

func pose(clip: String, phase: float, feet := -1) -> void:
	if clip != action or (feet>=0) != (gait_frame>=0):
		action = clip
		lighting.set_shader_parameter("impact",0.0)
		frame = 0
		if clip=="field": texture=field_upper if feet>=0 else field_pose
		elif clip=="brake":texture=brake_pose
		else: texture=strike_upper if feet>=0 else clips[clip]
		lighting.set_shader_parameter("atlas",texture)
		hframes = texture.get_width() / WIDTH
		if reveal: reveal.set_shader_parameter("silhouette", texture)
	if gait_frame!=feet:
		gait_frame=feet
		sync_gait()
	var previous_column := column
	column = clampi(floori(phase*hframes), 0, hframes-1)
	if action in ["hurt","fall"] and (column<2 or previous_column<2):
		lighting.set_shader_parameter("impact",clampf(1.0-0.50*column,0.0,1.0))
	frame = maxi(0,sector)*hframes + column
	if hem_layers:
		if clip=="dash":
			advance_coat(get_process_delta_time(),heading,19.0)
		elif clip=="sit" or (clip=="idle" and phase==0.0):
			reset_coat()
		sync_coat()

func sync_view(camera_angle: float) -> void:
	rotation.y = camera_angle
	view_angle = camera_angle
	var relative := heading - camera_angle
	if sector < 0 or absf(angle_difference(STEP*sector,relative)) > STEP*0.5+MARGIN:
		sector = posmod(roundi(relative/STEP),8)
		frame = sector*hframes + column
	if gait_frame>=0:sync_gait()
	if hem_layers:sync_coat()

func reset_coat() -> void:
	cloth_mid=Vector2.ZERO
	cloth_tip=Vector2.ZERO
	mid_velocity=Vector2.ZERO
	tip_velocity=Vector2.ZERO

func advance_coat(dt: float, bearing: float, speed: float) -> void:
	# Two damped joints in world space. Only the poses advance this clock,
	# so a pause or a hit-stop holds the cloth as well as the character.
	var pull := -Vector2(sin(bearing),cos(bearing))*minf(speed*1.35,17.0)
	var remaining := clampf(dt,0.0,0.12)
	while remaining>0.00001:
		var h := minf(remaining,1.0/120.0)
		mid_velocity += ((pull-cloth_mid)*900.0-mid_velocity*46.0)*h
		cloth_mid += mid_velocity*h
		tip_velocity += ((cloth_mid-cloth_tip)*324.0-tip_velocity*19.0)*h
		cloth_tip += tip_velocity*h
		remaining-=h

func sync_coat() -> void:
	# Camera rotation projects existing momentum instead of starting a turn.
	var right := Vector2(cos(view_angle),-sin(view_angle))
	var z := Vector2(-right.y,right.x)
	var bend := Vector4(cloth_mid.dot(right)*0.55, -cloth_mid.length()*0.11,
		clampf(cloth_tip.dot(right),-17,17),cloth_tip.dot(z)*0.14-cloth_tip.length()*0.38)
	bend=bend.snapped(Vector4.ONE*0.25)
	if bend!=last_bend:
		last_bend=bend
		lighting.set_shader_parameter("hem_bend",bend)
		if reveal:reveal.set_shader_parameter("hem_bend",bend)
	if bend==Vector4.ZERO:return
	var key := action
	if gait_frame>=0:key="field_upper" if action=="field" else "upper"
	var index := int(HEM_START[key])+column
	var origin := Vector2((index%11)*264,(floori(index/11.0)*8+maxi(0,sector))*44)
	if origin!=last_origin:
		last_origin=origin
		lighting.set_shader_parameter("hem_origin",origin)
		if reveal:reveal.set_shader_parameter("hem_origin",origin)

func face(direction: Vector3) -> void:
	if direction.length_squared()>0.00001:
		heading = atan2(direction.x,direction.z)

func sync_gait() -> void:
	# Match the pelvis height in the baked walk/run cel, in whole source pixels.
	var gait=Vector3(-1,0,0)
	if gait_frame>=0:
		var step_index=gait_frame%16
		var running=gait_frame>=16
		var lift=absf(sin(TAU*step_index/16.0))
		var legs_sector := maxi(sector,0)
		if action=="field": legs_sector=posmod(roundi((travel_angle-view_angle)/STEP),8)
		var drop := roundi(4-6*lift if running else 3*lift)
		if hem_layers:drop=(RUN_DROP if running else WALK_DROP)[step_index%8]
		gait=Vector3(step_index,legs_sector+(8 if running else 0),drop)
	gait_y=roundi(gait.z)
	lighting.set_shader_parameter("gait",gait)
	if reveal: reveal.set_shader_parameter("gait",gait)

func advance_stride(distance: float, running: bool, foe := false) -> void:
	# Ground contact follows actual travel. A wall or hit-stop freezes both feet.
	var cycle:float=2.1*get_parent().scale.x if foe else (4.1 if running else 3.2)
	stride=fposmod(stride+distance/cycle,1.0)

func swing(phase: float, distance: float, running: bool) -> void:
	if hem_layers:
		var dt := maxf(0.001,get_process_delta_time())
		advance_coat(dt,heading,distance/dt)
	if distance<0.0001:
		pose("attack",phase)
		return
	advance_stride(distance,running)
	pose("attack",phase,floori(stride*16)+(16 if running else 0))

func hold_gun(distance: float, running: bool, recoil: float, travel := Vector3.ZERO) -> void:
	var feet := -1
	if distance>0.0001:
		travel_angle = atan2(travel.x,travel.z) if travel!=Vector3.ZERO else heading
		advance_stride(distance,running)
		feet = floori(stride*16)+(16 if running else 0)
	if hem_layers:
		var dt := maxf(0.001,get_process_delta_time())
		advance_coat(dt,travel_angle,distance/dt)
	var cel := clampi(1+floori((0.24-recoil)/0.06),1,3) if recoil>0.06 else 0
	pose("field",cel/4.0,feet)

func muzzle_position() -> Vector3:
	assert(action=="field" and frame<muzzle_pixels.size())
	return _muzzle_at(frame,gait_y)

# An already queued shot can go off during a dash or after a weapon swap.
# Sample the firing cel without replacing the action that's on screen.
func firing_muzzle(direction:Vector3) -> Vector3:
	var angle := atan2(direction.x,direction.z)-view_angle
	var row := posmod(roundi(angle/STEP),vframes)
	var columns := field_pose.get_width()/WIDTH
	return _muzzle_at(row*columns+1,0)

func _muzzle_at(index:int, lift:int) -> Vector3:
	var tip := muzzle_pixels[index]+Vector2(0.5,0.5+lift)
	var center := Vector2(WIDTH,field_pose.get_height()/float(vframes))*0.5
	var local := ((tip-center)*Vector2(1,-1)+offset)*pixel_size
	return to_global(Vector3(local.x,local.y,0))

func move_feet(dt: float, distance: float, running := false, foe := false) -> void:
	if hem_layers:advance_coat(dt,heading,distance/maxf(dt,0.001))
	if distance < 0.0001:
		# The body has already stopped. Only the recovering leg and weight
		# settle. Any movement, shot, strike or dash replaces this pose.
		if brake_pose and action in ["walk","run","brake"]:
			if action!="brake":
				brake_offset=0 if (column+4)%16<8 else 5
				brake_age=0.0 if action=="run" else BRAKE_FRAME*2
			var cel := floori(brake_age/BRAKE_FRAME)
			brake_age+=dt
			if cel<5:
				pose("brake",(brake_offset+cel+0.5)/10.0)
				return
		breath = fposmod(breath+dt*(0.84 if foe else 0.62),1.0)
		pose("idle",breath)
	else:
		advance_stride(distance,running,foe)
		pose("run" if running else "walk",stride)
