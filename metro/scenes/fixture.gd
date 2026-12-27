extends Node3D
## Move the parent so its visuals, interaction and entrance move together.
const USE_RADIUS = 2.45

@export var action_id: String
@export var title: String
@export var tint := Color("49e7c9")
## Size of an optional solid footprint. Stairs and floor markers stay walkable.
@export var blocking_size := Vector2.ZERO
## Spawn offset for stairs and doors, in the local XZ plane.
@export var arrival_offset := Vector2.ZERO
## Hide the inactive platform side in the carriage and unused lines in halls.
@export_enum("通用:-1", "上轨:0", "下轨:1") var track: int = -1

