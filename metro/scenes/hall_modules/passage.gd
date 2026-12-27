@tool
extends "res://scenes/fixture.gd"
## Stairs share their geometry across lines. Both exits share the same signs.
func _ready():
	var trim=StandardMaterial3D.new()
	trim.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	trim.albedo_color=tint
	for child in get_children():
		if child.has_meta("accent"):
			if child is Label3D:child.modulate=tint
			elif child is MeshInstance3D:child.material_override=trim
		if child.name in [&"Letter",&"LetterReverse"]:
			child.text="B" if action_id=="wing_b" else "A"
		if Engine.is_editor_hint() and child.name in [&"Sign",&"SignReverse"]:
			child.text=title
