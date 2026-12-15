class_name PuzzleDefinition
extends Resource
## One photograph-comparison puzzle (data/puzzles/*.json).

@export var id: String = ""
@export var title: String = ""
@export var prompt: String = ""
@export var left_id: String = ""
@export var right_id: String = ""
@export var locked_right: bool = false
@export var right_locked_hint: String = ""
@export var approval_threshold: int = 2
@export var choices: Array = []
@export var solved: bool = false
@export var attempts: int = 0


static func from_dict(d: Dictionary) -> PuzzleDefinition:
	var p := PuzzleDefinition.new()
	p.id = str(d.get("id", ""))
	p.title = str(d.get("title", ""))
	p.prompt = str(d.get("prompt", ""))
	p.left_id = str(d.get("left_id", ""))
	p.right_id = str(d.get("right_id", ""))
	p.locked_right = bool(d.get("locked_right", false))
	p.right_locked_hint = str(d.get("right_locked_hint", ""))
	p.approval_threshold = int(d.get("approval_threshold", 2))
	p.choices = d.get("choices", [])
	p.solved = bool(d.get("solved", false))
	return p


func get_choice(choice_id: String) -> Dictionary:
	for c in choices:
		if str(c.get("id", "")) == choice_id:
			return c
	return {}


func get_correct_choice() -> Dictionary:
	for c in choices:
		if bool(c.get("correct", false)):
			return c
	return {}
