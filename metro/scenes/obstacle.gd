extends MeshInstance3D
## The mesh bounds and transform define the footprint used by movement and AI.
## Duplicate this node to add a blocker. Untick movable to lock its transform.
@export var movable := true
@export var kind := "箱"
## Alternate XZ positions relative to the base layout, for fixed partitions.
## The same variant is selected for the entire room. Leave empty to stay put.
@export var layout_offsets := PackedVector2Array()
