class_name EvidenceItem
extends Resource
## Structured evidence record. Instances are built at runtime by EvidenceManager
## from data/evidence/evidence_catalog.json so designers edit data, not code.

@export var id: String = ""
@export var title: String = ""
@export var description: String = ""
## "photograph" | "document" | "audio" | "observation" | "deduction" | "contradiction"
@export var type: String = "observation"
## What produced this evidence: "photograph" | "document" | "recording" | "deduction" | "system"
@export var source_kind: String = "system"
@export var source_id: String = ""
@export var related_ids: PackedStringArray = PackedStringArray()
## "hidden" | "pending" | "discovered"
@export var journal_state: String = "hidden"


func build_from_dict(d: Dictionary) -> EvidenceItem:
	id = str(d.get("id", ""))
	title = str(d.get("title", ""))
	description = str(d.get("description", ""))
	type = str(d.get("type", "observation"))
	source_kind = str(d.get("source_kind", "system"))
	source_id = str(d.get("source_id", ""))
	related_ids = PackedStringArray(d.get("related_ids", []))
	journal_state = str(d.get("journal_state", "hidden"))
	return self
