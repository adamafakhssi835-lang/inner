class_name PhotoVariants
extends RefCounted
## Data table for the photography system (data/photographs/photo_catalog.json).
##
## The camera does not ray-trace the screen. The world contains authored capture
## points (CapturePoint nodes on physics layer 4). Framing one through the
## viewfinder while standing in its required viewing position resolves to the
## exposure record registered for that point. Every capture point declares:
##   id, label, required_position [x, z], required_radius, position_hint,
##   optional unlock_flag, and variants -> photo_id in "exposures".
## To replace this with a real rendered capture later, only CapturePoint.gd and
## the signal it emits need to change; the library, gallery and puzzles don't.

const CATALOG_PATH := "res://data/photographs/photo_catalog.json"


static func load_catalog() -> Dictionary:
	if not FileAccess.file_exists(CATALOG_PATH):
		push_error("PhotoVariants: missing %s" % CATALOG_PATH)
		return {}
	var f := FileAccess.open(CATALOG_PATH, FileAccess.READ)
	if f == null:
		return {}
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	if parsed is Dictionary:
		return parsed as Dictionary
	return {}


static func get_capture_point(point_id: String) -> Dictionary:
	for cp in load_catalog().get("capture_points", []):
		if str(cp.get("id", "")) == point_id:
			return cp as Dictionary
	return {}


## Returns the exposure record dictionary that should be produced right now by
## a capture point, or {} if the point cannot be captured.
static func resolve_exposure(point_id: String) -> Dictionary:
	var cat := load_catalog()
	for cp in cat.get("capture_points", []):
		if str(cp.get("id", "")) != point_id:
			continue
		for v in cp.get("variants", []):
			var when := str(v.get("when", "always"))
			if when == "always":
				return _find_exposure(cat, str(v.get("photo_id", "")))
	return {}


static func _find_exposure(cat: Dictionary, photo_id: String) -> Dictionary:
	for e in cat.get("exposures", []):
		if str(e.get("id", "")) == photo_id:
			return e as Dictionary
	return {}


static func get_capture_point_label(point_id: String) -> String:
	var cp := get_capture_point(point_id)
	if cp.is_empty():
		return ""
	return str(cp.get("label", ""))


static func get_position_hint(point_id: String) -> String:
	var cp := get_capture_point(point_id)
	return str(cp.get("position_hint", ""))


## The required viewing position on the floor plane (x, z). Empty vector when
## the point has no position requirement.
static func get_required_position(point_id: String) -> Vector2:
	var cp := get_capture_point(point_id)
	var arr: Array = cp.get("required_position", [])
	if arr.size() >= 2:
		return Vector2(float(arr[0]), float(arr[1]))
	return Vector2.ZERO


static func get_required_radius(point_id: String) -> float:
	var cp := get_capture_point(point_id)
	return float(cp.get("required_radius", 0.0))


## True when a world-space position (x, z) satisfies the capture point's
## viewing-position requirement.
static func is_position_valid(point_id: String, world_xz: Vector2) -> bool:
	var cp := get_capture_point(point_id)
	if cp.is_empty():
		return false
	var arr: Array = cp.get("required_position", [])
	if arr.size() < 2:
		return true
	var req := Vector2(float(arr[0]), float(arr[1]))
	var radius := float(cp.get("required_radius", 1.0))
	return world_xz.distance_to(req) <= radius


## Optional world flag that must be set before this point can be photographed.
static func get_unlock_flag(point_id: String) -> String:
	return str(get_capture_point(point_id).get("unlock_flag", ""))


static func get_fixed_photos() -> Array:
	return load_catalog().get("fixed", [])


static func get_exposures() -> Array:
	return load_catalog().get("exposures", [])
