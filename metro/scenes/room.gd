extends Node3D
## The saved nodes are the authored base layout. Running a scene alone (F6)
## starts the game at this room; the regular entry point remains night.tscn.

@export_group("Playtest")
@export_enum("月台:0", "站厅:2", "A 口专区:3", "车厢:4", "区间隧道:5", "检修室:6", "B 口专区:7", "隧道避难所:8") var area: int = 0
@export_enum("望海台", "研究中心", "星湖里", "白石公园", "市立医院", "旧港口") var station: int = 0
@export_enum("03 线", "02 线", "01 线") var line: int = 0
@export_group("Layout")
## Half width and depth of the playable floor on X and Z.
@export var bounds := Vector2(20, 13)
## Affects halls and station wings. Turn off to test the exact authored layout.
@export var shuffle_layout := false
## 0 uses the run seed. Set a positive value to reproduce the layout in F5/F6.
@export var layout_seed := 0
@export_range(0, 5) var scatter := 2
@export_range(0, 20) var partitions := 7
@export_range(0, 32) var crates := 12
## Only reflect randomized furniture, never move hand-placed interaction points.
@export var allow_mirror := true

func _ready():
	if get_parent() == get_tree().root:
		get_tree().set_meta("playtest_room", [area, station, line])
		get_tree().call_deferred("change_scene_to_file", "res://night.tscn")
