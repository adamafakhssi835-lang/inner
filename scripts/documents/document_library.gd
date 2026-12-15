extends Node
## Autoload: readable documents and audio transcripts.
## Documents are loaded from data/documents/*.json and data/recordings/*.json.

signal document_read(record: DocumentRecord)

const DOC_DIR := "res://data/documents/"
const REC_DIR := "res://data/recordings/"

var _records: Dictionary = {}    # id -> DocumentRecord
var _discovered: Dictionary = {} # id -> true
var _order: Array[String] = []


func _ready() -> void:
	_load_all()


func _load_all() -> void:
	_records.clear()
	_order.clear()
	for f in _list_json(DOC_DIR):
		var rec := _read_record(f, "document")
		if rec != null:
			_reg(rec)
	for f in _list_json(REC_DIR):
		var rec2 := _read_record(f, "recording")
		if rec2 != null:
			_reg(rec2)


func _reg(rec: DocumentRecord) -> void:
	_records[rec.id] = rec
	if not _order.has(rec.id):
		_order.append(rec.id)


func _list_json(dir_path: String) -> Array[String]:
	var out: Array[String] = []
	var d := DirAccess.open(dir_path)
	if d == null:
		return out
	d.list_dir_begin()
	var n := d.get_next()
	while n != "":
		if not d.current_is_dir() and n.ends_with(".json"):
			out.append(dir_path + n)
		n = d.get_next()
	d.list_dir_end()
	out.sort()
	return out


func _read_record(path: String, kind: String) -> DocumentRecord:
	if not FileAccess.file_exists(path):
		return null
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return null
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	if parsed is Dictionary:
		return DocumentRecord.from_dict(parsed as Dictionary, kind)
	return null


func get_record(id: String) -> DocumentRecord:
	return _records.get(id, null)


func exists(id: String) -> bool:
	return _records.has(id)


func is_discovered(id: String) -> bool:
	return _discovered.has(id)


## Marks a document as read. Registers its evidence (as pending, so it shows as
## NEW in the journal). Returns true the first time.
func read(id: String) -> bool:
	if not _records.has(id):
		return false
	var rec: DocumentRecord = _records[id]
	rec.discovered = true
	var first_time: bool = not _discovered.has(id)
	_discovered[id] = true
	if rec.evidence_id != "":
		EvidenceManager.surface(rec.evidence_id)
	if first_time:
		document_read.emit(rec)
	return first_time


func get_discovered(kind: String = "") -> Array[DocumentRecord]:
	var out: Array[DocumentRecord] = []
	for id in _order:
		if _discovered.has(id):
			var r: DocumentRecord = _records[id]
			if kind == "" or r.kind == kind:
				out.append(r)
	return out


func get_discovered_documents() -> Array[DocumentRecord]:
	return get_discovered("document")


func get_discovered_recordings() -> Array[DocumentRecord]:
	return get_discovered("recording")


func export_state() -> Dictionary:
	return {"discovered": _discovered.keys()}


func import_state(state: Dictionary) -> void:
	_discovered.clear()
	for id in state.get("discovered", []):
		if _records.has(str(id)):
			_discovered[str(id)] = true
			(_records[str(id)] as DocumentRecord).discovered = true


func reset() -> void:
	_discovered.clear()
	for id in _order:
		(_records[id] as DocumentRecord).discovered = false
