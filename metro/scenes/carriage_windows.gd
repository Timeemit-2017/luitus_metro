extends Node3D

const Tunnel=preload("res://tunnel.gd")
const Rail=preload("res://rail.gd")
const TUNNEL=preload("res://scenes/tunnel.tscn")
const LINING=preload("res://scenes/window_lining.tscn")

# One wide view behind all the mullions. The opposite wall is cut away
# so a rotating, top-down camera never hides the aisle behind a window.
@onready var outside=$Outside
@onready var lens=$Outside/Camera
@onready var stations=[$Outside/Station,$Outside/Station.duplicate()]
var tube=Tunnel.new()
var segment: Node3D
var side=0
var position_x=INF
var oncoming: Node3D
var rail
# Track 0 boards on the +Z side (Lower wall), track 1 on the -Z side.
@onready var doors=[$Lower/Doors.get_children(),$Upper/Doors.get_children()]

func _ready():
	outside.add_child(stations[1])
	var glass=StandardMaterial3D.new()
	glass.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	glass.albedo_texture=outside.get_texture()
	$Upper/Windows/Panorama.material_override=glass
	$Lower/Windows/Panorama.material_override=glass

func setup_traffic(art,timetable,ride):
	rail=timetable
	tube.network=timetable
	var other=art.trains[1-ride.track]
	# The exterior model can be parked with open doors when boarding.
	for door in other.doors:door[0].position.x=door[1]+door[2]*0.49
	art.identify(other,0,ride.line,2*ride.track-1)
	oncoming=other.node.duplicate()
	outside.add_child(oncoming)
	oncoming.visible=false
	for sign_node in oncoming.find_children("*","Label3D",true,false):
		sign_node.visible=false

func update_traffic(ride,time):
	var track=1-ride.track
	oncoming.visible=false
	if side*tube.rail_z[track]<0:return
	var trip=tube.service_on_track(rail,track,time)
	var x=tube.train_x(track,trip.arrival+Rail.DWELL,time)
	if absf(x-position_x)>lens.size*0.5+Tunnel.TRAIN_HALF_LENGTH:return
	oncoming.position=Vector3(x,0,tube.rail_z[track])
	oncoming.visible=true

func load_segment(stop,ride,seed_value):
	if segment:segment.free()
	tube.begin(stop,ride.line,ride.track)
	segment=TUNNEL.instantiate()
	outside.add_child(segment)
	# Extend the low cutaway walls only in the passenger view.
	for z in [-1,1]:
		var lining=LINING.instantiate()
		lining.position.z=12.88*z
		if z>0:lining.rotate_y(PI)
		segment.get_node("Section").add_child(lining)
	tube.build(segment,seed_value)
	for i in 2:
		stations[i].position.x=tube.half*(2*i-1)
		for label in stations[i].get_children():
			if label is Label3D:label.text=Rail.NAMES[tube.left if i==0 else tube.right]
	position_x=INF

func sync(stop,ride,seed_value,time,camera_z):
	if not segment or tube.home!=stop or tube.line!=ride.line or tube.travel_dir!=1-2*ride.track:
		load_segment(stop,ride,seed_value)
	var departure=ride.arrival+Rail.DWELL
	var x=tube.train_x(ride.track,departure,clampf(time,departure,ride.arrival+Rail.STEP))
	var facing=-1 if camera_z>=0 else 1
	# The scenery can be stationary while the leaves move.
	var gap=Rail.door_fraction(time-ride.arrival)
	for track in 2:
		for door in doors[track]:
			if side!=facing:door.set_side((track==0)!=(facing>0))
			door.slide(gap if track==ride.track else 0.0)
	if side==facing and x==position_x:return
	if side!=facing:
		side=facing
		$Upper/Windows.visible=side<0
		$Lower/Windows.visible=side>0
		for board in stations:
			board.position.z=6.15*side
			board.position.y=0.33
			board.rotation.y=0 if side<0 else PI
	position_x=x
	tube.sync_sections(x)
	update_traffic(ride,time)
	lens.position=Vector3(x,2.75,0)
	lens.look_at(Vector3(x,1.48,11.4*side))
	outside.render_target_update_mode=SubViewport.UPDATE_ONCE
