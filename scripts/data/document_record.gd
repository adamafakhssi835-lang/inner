class_name DocumentRecord
extends Resource
## A readable document (letter, notice, ledger, slip) or a transcript of audio.

@export var id: String = ""
@export var title: String = ""
@export var doc_type: String = "letter"
@export var subtitle: String = ""
@export var evidence_id: String = ""
@export var paper: String = "cream"
@export var body: PackedStringArray = PackedStringArray()
@export var signature: String = ""
@export var handwritten: String = ""
@export var discovered: bool = false
## "document" or "recording"
@export var kind: String = "document"
@export var lines: PackedStringArray = PackedStringArray()


static func from_dict(d: Dictionary, p_kind: String = "document") -> DocumentRecord:
	var r := DocumentRecord.new()
	r.kind = p_kind
	r.id = str(d.get("id", ""))
	r.title = str(d.get("title", ""))
	r.doc_type = str(d.get("doc_type", "letter"))
	r.subtitle = str(d.get("subtitle", ""))
	r.evidence_id = str(d.get("evidence_id", ""))
	r.paper = str(d.get("paper", "cream"))
	r.body = PackedStringArray(d.get("body", []))
	r.signature = str(d.get("signature", ""))
	r.handwritten = str(d.get("handwritten", ""))
	r.lines = PackedStringArray(d.get("lines", []))
	r.discovered = bool(d.get("discovered", false))
	return r


func get_all_text() -> String:
	var parts: Array[String] = []
	if kind == "recording":
		for l in lines:
			parts.append(l)
	else:
		for l in body:
			parts.append(l)
		if signature != "":
			parts.append("")
			parts.append(signature)
		if handwritten != "":
			parts.append("")
			parts.append("[in another hand] " + handwritten)
	return "\n".join(parts)
