extends Node
## Autoload: central evidence registry.
## Owns every EvidenceItem, knows what has been discovered, and is the single
## source of truth the journal and puzzles read from. UI never stores evidence.

signal evidence_changed()
signal evidence_discovered(item: EvidenceItem, is_new: bool)

const CATALOG_PATH := "res://data/evidence/evidence_catalog.json"

var _items: Dictionary = {}          # id -> EvidenceItem
var _order: Array[String] = []       # catalog order for stable UI listing
var _pending: Dictionary = {}        # id -> true, awaiting player inspection
var _discovered: Dictionary = {}     # id -> true
var _reliability: Dictionary = {}    # id -> "verified" | "contradicted" | "unresolved" | "manipulated"


func _ready() -> void:
	reload_catalog()


func reload_catalog() -> void:
	_items.clear()
	_order.clear()
	_reliability.clear()
	var data := _read_json(CATALOG_PATH)
	for raw in data.get("items", []):
		var item := EvidenceItem.new().build_from_dict(raw)
		if item.id == "":
			continue
		_items[item.id] = item
		_order.append(item.id)
	_refresh_states()


func _read_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		push_error("EvidenceManager: missing catalog %s" % path)
		return {}
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {}
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	if parsed is Dictionary:
		return parsed as Dictionary
	return {}


func exists(id: String) -> bool:
	return _items.has(id)


func get_item(id: String) -> EvidenceItem:
	return _items.get(id, null)


## Every item in catalog order.
func get_all_items() -> Array[EvidenceItem]:
	var out: Array[EvidenceItem] = []
	for id in _order:
		out.append(_items[id])
	return out


## Items the player has explicitly inspected.
func get_discovered_items() -> Array[EvidenceItem]:
	var out: Array[EvidenceItem] = []
	for id in _order:
		if _discovered.has(id):
			out.append(_items[id])
	return out


## Items that surfaced during play but still need the player to look at them.
func get_pending_items() -> Array[EvidenceItem]:
	var out: Array[EvidenceItem] = []
	for id in _order:
		if _pending.has(id) and not _discovered.has(id):
			out.append(_items[id])
	return out


func get_by_type(type_name: String) -> Array[EvidenceItem]:
	var out: Array[EvidenceItem] = []
	for id in _order:
		if _discovered.has(id) and _items[id].type == type_name:
			out.append(_items[id])
	return out


func is_discovered(id: String) -> bool:
	return _discovered.has(id)


func is_pending(id: String) -> bool:
	return _pending.has(id) and not _discovered.has(id)


func pending_count() -> int:
	var n := 0
	for id in _pending.keys():
		if not _discovered.has(id):
			n += 1
	return n


## Surfaces an evidence item to the journal. It appears as "NEW" (pending)
## until the player opens it, which keeps discovery player-driven.
## Returns true if this call changed anything.
func surface(id: String, silent: bool = false) -> bool:
	if id == "" or not _items.has(id):
		return false
	if _discovered.has(id) or _pending.has(id):
		return false
	_pending[id] = true
	_refresh_states()
	evidence_changed.emit()
	if not silent:
		evidence_discovered.emit(_items[id], true)
	return true


## Marks an item as read/inspected by the player.
func mark_read(id: String) -> bool:
	if id == "" or not _items.has(id):
		return false
	if _discovered.has(id):
		return false
	_discovered[id] = true
	_pending.erase(id)
	_refresh_states()
	evidence_changed.emit()
	evidence_discovered.emit(_items[id], false)
	return true


## Convenience: surface + mark read in one go (used for direct pickups).
func discover(id: String, silent: bool = false) -> bool:
	if id == "" or not _items.has(id):
		return false
	if _discovered.has(id):
		return false
	var was_pending: bool = _pending.has(id)
	_pending.erase(id)
	_discovered[id] = true
	_refresh_states()
	evidence_changed.emit()
	if not silent or was_pending:
		evidence_discovered.emit(_items[id], not was_pending)
	return true


## --- Reliability -----------------------------------------------------------
## Reliability is a per-item judgement shown in the journal. The catalog sets a
## default for every item; the player may change it to contradicted/unresolved.
## "manipulated" is never assigned automatically — only set_reliability() with
## an explicit call (from the journal's manual control) can mark an item so.

func get_reliability(id: String) -> String:
	if _reliability.has(id):
		return str(_reliability[id])
	var it: EvidenceItem = _items.get(id, null)
	return it.reliability if it != null else "unresolved"


func set_reliability(id: String, rel: String, silent: bool = false) -> bool:
	if not _items.has(id):
		return false
	if not EvidenceItem.RELIABILITIES.has(rel):
		return false
	if get_reliability(id) == rel:
		return false
	_reliability[id] = rel
	(_items[id] as EvidenceItem).reliability = rel
	if not silent:
		evidence_changed.emit()
	return true


## "manipulated" can only be chosen deliberately by the player; helper for UI.
func can_mark_manipulated(id: String) -> bool:
	return _items.has(id)


func get_all_reliability() -> Dictionary:
	return _reliability.duplicate()


func reliability_label(id: String) -> String:
	return EvidenceItem.reliability_label(get_reliability(id))


func _refresh_states() -> void:
	for id in _order:
		var it: EvidenceItem = _items[id]
		if _discovered.has(id):
			it.journal_state = "discovered"
		elif _pending.has(id):
			it.journal_state = "pending"
		else:
			it.journal_state = "hidden"


# --- Save / load support -----------------------------------------------------

func export_state() -> Dictionary:
	return {"discovered": _discovered.keys(), "pending": _pending.keys(), "reliability": _reliability.duplicate()}


func import_state(state: Dictionary) -> void:
	_discovered.clear()
	_pending.clear()
	_reliability.clear()
	for id in _order:
		(_items[id] as EvidenceItem).reliability = (_items[id] as EvidenceItem).default_reliability
	for id in state.get("discovered", []):
		if _items.has(str(id)):
			_discovered[str(id)] = true
	for id in state.get("pending", []):
		if _items.has(str(id)) and not _discovered.has(str(id)):
			_pending[str(id)] = true
	var rels: Dictionary = state.get("reliability", {})
	for id in rels.keys():
		if _items.has(str(id)) and EvidenceItem.RELIABILITIES.has(str(rels[id])):
			_reliability[str(id)] = str(rels[id])
			(_items[str(id)] as EvidenceItem).reliability = str(rels[id])
	_refresh_states()
	evidence_changed.emit()


func reset() -> void:
	_discovered.clear()
	_pending.clear()
	_reliability.clear()
	for id in _order:
		(_items[id] as EvidenceItem).reliability = (_items[id] as EvidenceItem).default_reliability
	_refresh_states()
	evidence_changed.emit()
