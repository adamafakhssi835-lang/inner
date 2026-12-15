class_name PortraitInteractable
extends FlavorInteractable
## The framed family portrait on the study wall — the site of the environmental
## change. When GameState's "environment_changed" flag is set, the picture swaps
## from the four-figure portrait to the three-figure one.

@export var picture_path: NodePath = ^"Picture"
@export var before_texture_path: String = "res://assets/photographs/photo_family_before.jpg"
@export var after_texture_path: String = "res://assets/photographs/photo_family_after.jpg"
## Evidence surfaced automatically when the change becomes visible to the player.
@export var change_evidence_id: String = "ev_family_absent"

var _picture: MeshInstance3D
var _changed: bool = false


func _ready() -> void:
	super._ready()
	# NOTE: the room builder adds this node to the tree before it attaches the
	# picture quad, so the reference is resolved lazily (see _resolve_picture).
	_resolve_picture()
	GameState.environment_changed.connect(apply_environment_change)
	if GameState.get_flag("environment_changed"):
		apply_environment_change()


func _resolve_picture() -> void:
	if _picture == null or not is_instance_valid(_picture):
		_picture = get_node_or_null(picture_path) as MeshInstance3D


## Current picture texture path (used by tests / debugging).
func get_picture_texture_path() -> String:
	_resolve_picture()
	if _picture == null:
		return ""
	var mat := _picture.material_override as StandardMaterial3D
	if mat == null or mat.albedo_texture == null:
		return ""
	return mat.albedo_texture.resource_path


func apply_environment_change(silent: bool = false) -> void:
	if _changed:
		return
	_changed = true
	_resolve_picture()
	if _picture != null:
		var mat := _picture.material_override as StandardMaterial3D
		if mat != null:
			var tex := load(after_texture_path) as Texture2D
			if tex != null:
				var dup := mat.duplicate() as StandardMaterial3D
				dup.albedo_texture = tex
				_picture.material_override = dup
				if not silent:
					# brief shimmer so the eye is drawn to the wall
					var tween := create_tween()
					tween.tween_property(_picture, "scale", Vector3(1.035, 1.035, 1.0), 0.18)
					tween.tween_property(_picture, "scale", Vector3.ONE, 0.5).set_trans(Tween.TRANS_SINE)


## Used when a fresh investigation starts on an already-built scene.
func reset_to_before() -> void:
	_changed = false
	_resolve_picture()
	if _picture != null:
		var mat := _picture.material_override as StandardMaterial3D
		if mat != null:
			var tex := load(before_texture_path) as Texture2D
			if tex != null:
				var dup := mat.duplicate() as StandardMaterial3D
				dup.albedo_texture = tex
				_picture.material_override = dup
		_picture.scale = Vector3.ONE


func _on_interact(by: Node) -> void:
	super._on_interact(by)
	if _changed and not EvidenceManager.is_discovered(change_evidence_id) and not EvidenceManager.is_pending(change_evidence_id):
		# The changed portrait is itself an observation: file it as pending evidence.
		EvidenceManager.surface(change_evidence_id)
