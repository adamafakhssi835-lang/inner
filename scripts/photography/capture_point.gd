class_name CapturePoint
extends Area3D
## A controlled photograph capture point (see PhotoVariants for the approach).
## The viewfinder's ray (mask world|capture_point) hits this area while the player
## frames the subject; the point id then resolves to an exposure via PhotoVariants.

## Must match an entry in data/photographs/photo_catalog.json -> capture_points.
@export var point_id: String = ""
## Human readable target name shown in the viewfinder ("the study corner").
@export var display_name: String = ""


func _ready() -> void:
	collision_layer = 8   # layer 4: capture_point
	collision_mask = 0
	monitoring = false
	monitorable = false
	input_ray_pickable = false
	add_to_group("capture_point")


func get_label() -> String:
	if display_name != "":
		return display_name
	return PhotoVariants.get_capture_point_label(point_id)
