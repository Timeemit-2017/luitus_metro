extends Node3D
## Geometry faces the aisle (+Z in local space). Keep the threshold and
## the moving bottom panels visible on the cutaway side of the carriage.
const CLOSED=Color("cd5542")
const MOVING=Color("ffab36")
const OPEN=Color("65f7cf")

@onready var indicator: StandardMaterial3D = $Status.material_override.duplicate()
var opening := 0.0
var cutaway := false

func _ready():
	$Status.material_override=indicator
	$Casing/Signal.material_override=indicator
	indicator.albedo_color=CLOSED

func set_side(near_side: bool):
	cutaway=near_side
	$Casing.visible=not near_side
	for part in $Landing.get_children():
		if part is MeshInstance3D:part.visible=not near_side
	$Left/Upper.visible=not near_side
	$Right/Upper.visible=not near_side

func slide(amount: float):
	if is_equal_approx(amount,opening):return
	opening=amount
	$Left.position.x=-0.79-1.46*amount
	$Right.position.x=-$Left.position.x
	$Landing.visible=amount>0.0
	$Landing/Spill.light_energy=amount*2.65
	indicator.albedo_color=OPEN if amount>=0.999 else (MOVING if amount>0.0 else CLOSED)
