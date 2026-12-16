class_name EvidenceItem
extends Resource
## Structured evidence record. Instances are built at runtime by EvidenceManager
## from data/evidence/evidence_catalog.json so designers edit data, not code.

## Reliability states an evidence item can carry. `manipulated` is never assigned
## automatically by the game — it is only ever set explicitly by the player.
const RELIABILITIES: Array[String] = ["verified", "contradicted", "unresolved", "manipulated"]

@export var id: String = ""
## Human-facing evidence code, e.g. "E004" / "C001" / "D001".
@export var code: String = ""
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
## "verified" | "contradicted" | "unresolved" | "manipulated"
@export var reliability: String = "unresolved"
## Reliability the catalog declares (used to decide whether the player changed it).
@export var default_reliability: String = "unresolved"


func build_from_dict(d: Dictionary) -> EvidenceItem:
	id = str(d.get("id", ""))
	code = str(d.get("code", ""))
	title = str(d.get("title", ""))
	description = str(d.get("description", ""))
	type = str(d.get("type", "observation"))
	source_kind = str(d.get("source_kind", "system"))
	source_id = str(d.get("source_id", ""))
	related_ids = PackedStringArray(d.get("related_ids", []))
	journal_state = str(d.get("journal_state", "hidden"))
	var rel := str(d.get("reliability", "unresolved"))
	if not RELIABILITIES.has(rel):
		rel = "unresolved"
	reliability = rel
	default_reliability = rel
	return self


static func reliability_label(rel: String) -> String:
	match rel:
		"verified": return "VERIFIED"
		"contradicted": return "CONTRADICTED"
		"manipulated": return "MANIPULATED"
		_: return "UNRESOLVED"
