class_name PhotoVariants
extends RefCounted
## Data table for the photography system.
##
## PHASE 1 APPROACH: the camera does not ray-trace a real scene. Instead the
## room contains controlled capture points (CapturePoint nodes). Looking through
## the viewfinder while a capture point is in frame yields the photograph
## registered for that point, possibly chosen by world state ("variants").
## To replace this with a real camera later, only CapturePoint.gd and the
## signal it emits need to change; the library, gallery and puzzles are agnostic.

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


## Returns the exposure record dictionary that should be produced right now by
## a capture point, or {} if the point cannot be captured. The environment flag
## selects between variants ("how the room is now").
static func resolve_exposure(point_id: String, environment_changed: bool) -> Dictionary:
	var cat := load_catalog()
	for cp in cat.get("capture_points", []):
		if str(cp.get("id", "")) != point_id:
			continue
		for v in cp.get("variants", []):
			var when := str(v.get("when", "always"))
			if when == "always":
				return _find_exposure(cat, str(v.get("photo_id", "")))
			if when == "environment_changed" and environment_changed:
				return _find_exposure(cat, str(v.get("photo_id", "")))
			if when == "environment_unchanged" and not environment_changed:
				return _find_exposure(cat, str(v.get("photo_id", "")))
	return {}


static func _find_exposure(cat: Dictionary, photo_id: String) -> Dictionary:
	for e in cat.get("exposures", []):
		if str(e.get("id", "")) == photo_id:
			return e
	return {}


static func get_capture_point_label(point_id: String) -> String:
	var cat := load_catalog()
	for cp in cat.get("capture_points", []):
		if str(cp.get("id", "")) == point_id:
			return str(cp.get("label", ""))
	return ""


static func get_fixed_photos() -> Array:
	return load_catalog().get("fixed", [])


static func get_exposures() -> Array:
	return load_catalog().get("exposures", [])
