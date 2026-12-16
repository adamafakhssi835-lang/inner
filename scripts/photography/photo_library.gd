extends Node
## Autoload: photograph gallery store.
## Holds every PhotoRecord the player has come across (archive prints found in
## the house + exposures captured from capture points), in a stable order.
##
## A captured exposure is unique per capture point id: re-shooting the same
## point updates the same gallery slot instead of duplicating it, and its
## evidence is registered exactly once (EvidenceManager.discover is idempotent).

signal photo_added(record: PhotoRecord, is_new: bool)
signal gallery_changed()

var _records: Dictionary = {}     # photo_id -> PhotoRecord
var _order: Array[String] = []    # gallery order
var _slot_by_point: Dictionary = {}  # capture_point_id -> photo_id currently occupying the slot
var _by_point: Dictionary = {}       # capture_point_id -> PhotoRecord


func _ready() -> void:
	pass


## Adds a fixed photograph (archive print etc.) that enters the gallery when the
## player picks it up or photographs the wall it hangs on. Idempotent.
func add_fixed_photo(id: String) -> PhotoRecord:
	if _records.has(id):
		return _records[id]
	for raw in PhotoVariants.get_fixed_photos():
		if str(raw.get("id", "")) == id:
			var rec := PhotoRecord.from_dict(raw)
			_add_record(rec)
			return rec
	return null


## True when the capture point may be photographed right now (optional unlock flag).
func is_point_unlocked(point_id: String) -> bool:
	var flag := PhotoVariants.get_unlock_flag(point_id)
	if flag == "":
		return true
	return GameState.get_flag(flag)


## True when the given floor position satisfies the capture point's viewing requirement.
func is_position_valid(point_id: String, world_xz: Vector2) -> bool:
	return PhotoVariants.is_position_valid(point_id, world_xz)


## Takes an exposure from a capture point. Returns the resulting record, or null.
func capture(point_id: String, time_label: String = "") -> PhotoRecord:
	var exposure := PhotoVariants.resolve_exposure(point_id)
	if exposure.is_empty():
		return null
	var new_id := str(exposure.get("id", ""))
	var old_id: String = str(_slot_by_point.get(point_id, ""))
	if old_id != "" and old_id != new_id:
		# The point now resolves to a different exposure: keep the gallery slot.
		if _by_point.has(point_id):
			var replaced := PhotoRecord.from_dict(exposure)
			replaced.discovered = true
			replaced.captured_time = time_label
			var idx := _order.find(old_id)
			if idx >= 0:
				_order[idx] = replaced.id
			_records.erase(old_id)
			_records[replaced.id] = replaced
			_by_point[point_id] = replaced
			_slot_by_point[point_id] = replaced.id
			photo_added.emit(replaced, false)
			gallery_changed.emit()
			return replaced
	# First time this point is captured, or the same exposure again.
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


## Number of exposures the player has taken themselves.
func capture_count() -> int:
	return _by_point.size()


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
