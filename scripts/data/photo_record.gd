class_name PhotoRecord
extends Resource
## A single photograph in the gallery: an archive print, the framed portrait or
## an exposure the player captured. Captured photographs are always created from
## the exposure variant table (scripts/photography/photo_variants.gd).

@export var id: String = ""
@export var name: String = ""
@export var description: String = ""
@export var location: String = ""
@export var evidence_id: String = ""
@export var image_path: String = ""
## Optional alternate image (e.g. the same scene after an environmental change).
@export var alternate_image_path: String = ""
## "archive" | "capture" | "portrait"
@export var source: String = "archive"
## Capture point that produces this photograph (empty for non-capturable).
@export var capture_point_id: String = ""
@export var discovered: bool = false
@export var captured_at: String = ""
## If true the alternate image replaces image_path once GameState.environment_changed is set.
@export var swap_on_change: bool = false
## Moment (seconds since session start) shown on captured exposures.
@export var captured_time: String = ""


static func from_dict(d: Dictionary) -> PhotoRecord:
	var r := PhotoRecord.new()
	r.id = str(d.get("id", ""))
	r.name = str(d.get("name", ""))
	r.description = str(d.get("description", ""))
	r.location = str(d.get("location", ""))
	r.evidence_id = str(d.get("evidence_id", ""))
	r.image_path = str(d.get("image_path", ""))
	r.alternate_image_path = str(d.get("alternate_image_path", ""))
	r.source = str(d.get("source", "archive"))
	r.capture_point_id = str(d.get("capture_point_id", ""))
	r.discovered = bool(d.get("discovered", false))
	r.captured_at = str(d.get("captured_at", ""))
	r.swap_on_change = bool(d.get("swap_on_change", false))
	r.captured_time = str(d.get("captured_time", ""))
	return r


## Resolves which image to display right now (handles the environmental change).
func resolve_image_path(environment_changed: bool) -> String:
	if swap_on_change and environment_changed and alternate_image_path != "":
		return alternate_image_path
	return image_path


func to_dict() -> Dictionary:
	return {
		"id": id, "name": name, "description": description, "location": location,
		"evidence_id": evidence_id, "image_path": image_path,
		"alternate_image_path": alternate_image_path, "source": source,
		"capture_point_id": capture_point_id, "discovered": discovered,
		"captured_at": captured_at, "swap_on_change": swap_on_change,
		"captured_time": captured_time,
	}
