extends Node
## Autoload: photograph gallery store.
## Holds every PhotoRecord the player has come across, keeps them in a stable
## order, and supports capture ("take an exposure") and special portrait swaps.
##
## A captured exposure is unique per capture point id: re-shooting a point after
## the world changed updates that same slot, which is exactly how
## photo_portrait_4 becomes photo_portrait_3 after the environmental change.

signal photo_added(record: PhotoRecord, is_new: bool)
signal gallery_changed()

var _records: Dictionary = {}     # photo_id -> PhotoRecord
var _order: Array[String] = []    # gallery order
var _slot_by_point: Dictionary = {}  # capture_point_id -> photo_id currently occupying the slot
var _by_point: Dictionary = {}       # capture_point_id -> PhotoRecord


func _ready() -> void:
	pass


## Adds a fixed photograph (archive print etc.) that exists from the start of a
## session as soon as the player picks it up.
func add_fixed_photo(id: String) -> PhotoRecord:
	if _records.has(id):
		return _records[id]
	for raw in PhotoVariants.get_fixed_photos():
		if str(raw.get("id", "")) == id:
			var rec := PhotoRecord.from_dict(raw)
			_add_record(rec)
			return rec
	return null


## Takes an exposure from a capture point. `environment_changed` picks the
## variant (see PhotoVariants). Returns the resulting record, or null.
func capture(point_id: String, environment_changed: bool, time_label: String = "") -> PhotoRecord:
	var exposure := PhotoVariants.resolve_exposure(point_id, environment_changed)
	if exposure.is_empty():
		return null
	var new_id := str(exposure.get("id", ""))
	var old_id: String = str(_slot_by_point.get(point_id, ""))
	if old_id != "" and old_id != new_id:
		# The world state changed the outcome: the old exposure is superseded,
		# the gallery slot keeps its position and gets the new record.
		if _by_point.has(point_id):
			var old_rec: PhotoRecord = _by_point[point_id]
			var replaced := PhotoRecord.from_dict(exposure)
			replaced.discovered = true
			replaced.captured_time = time_label
			var idx := _order.find(old_id)
			if idx >= 0:
				_order[idx] = replaced.id
			# keep any prior evidence linkage of the old photo (old evidence is already registered)
			_records.erase(old_id)
			_records[replaced.id] = replaced
			_by_point[point_id] = replaced
			_slot_by_point[point_id] = replaced.id
			photo_added.emit(replaced, false)
			gallery_changed.emit()
			if replaced.evidence_id != "":
				EvidenceManager.discover(replaced.evidence_id)
			return replaced
	# Normal case: first time this point is captured, or the same exposure again.
	if _records.has(new_id):
		var existing: PhotoRecord = _records[new_id]
		if time_label != "":
			existing.captured_time = time_label
		existing.discovered = true
		photo_added.emit(existing, false)
		gallery_changed.emit()
		return existing
	var rec := PhotoRecord.from_dict(exposure)
	rec.discovered = true
	rec.captured_time = time_label
	_add_record(rec, point_id)
	if rec.evidence_id != "":
		EvidenceManager.discover(rec.evidence_id)
	return rec


func _add_record(rec: PhotoRecord, point_id: String = "") -> void:
	rec.discovered = true
	_records[rec.id] = rec
	if not _order.has(rec.id):
		_order.append(rec.id)
	if point_id != "":
		_slot_by_point[point_id] = rec.id
		_by_point[point_id] = rec
	photo_added.emit(rec, true)
	gallery_changed.emit()


func has_photo(id: String) -> bool:
	return _records.has(id)


func get_photo(id: String) -> PhotoRecord:
	return _records.get(id, null)


func has_point_capture(point_id: String) -> bool:
	return _by_point.has(point_id)


func get_point_capture(point_id: String) -> PhotoRecord:
	return _by_point.get(point_id, null)


## All photographs in gallery order.
func get_all() -> Array[PhotoRecord]:
	var out: Array[PhotoRecord] = []
	for id in _order:
		if _records.has(id):
			out.append(_records[id])
	return out


func count() -> int:
	return _order.size()


## Replaces the current image of a record in place (portrait swap).
func set_record_image(id: String, new_image_path: String, new_name: String = "", new_description: String = "") -> bool:
	if not _records.has(id):
		return false
	var rec: PhotoRecord = _records[id]
	if new_image_path != "":
		rec.image_path = new_image_path
	if new_name != "":
		rec.name = new_name
	if new_description != "":
		rec.description = new_description
	gallery_changed.emit()
	return true


# --- Save / load support -----------------------------------------------------

func export_state() -> Dictionary:
	var recs: Array = []
	for id in _order:
		if _records.has(id):
			recs.append(_records[id].to_dict())
	return {"order": _order.duplicate(), "records": recs, "slots": _slot_by_point.duplicate()}


func import_state(state: Dictionary) -> void:
	_records.clear()
	_order.clear()
	_slot_by_point.clear()
	_by_point.clear()
	for raw in state.get("records", []):
		var rec := PhotoRecord.from_dict(raw)
		rec.discovered = true
		_records[rec.id] = rec
		if rec.capture_point_id != "" and state.get("slots", {}).has(rec.capture_point_id):
			_by_point[rec.capture_point_id] = rec
	for id in state.get("order", []):
		if _records.has(str(id)) and not _order.has(str(id)):
			_order.append(str(id))
	for pid in state.get("slots", {}).keys():
		_slot_by_point[str(pid)] = str(state["slots"][pid])
	gallery_changed.emit()


func reset() -> void:
	_records.clear()
	_order.clear()
	_slot_by_point.clear()
	_by_point.clear()
	gallery_changed.emit()
