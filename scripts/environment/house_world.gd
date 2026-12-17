class_name HouseWorld
extends Node3D
## Chapter 01 world: Blackwood House, first floor — five connected areas.
##
##   A  ENTRANCE            x -9.0 .. -6.6, z -0.9 .. 2.3   (assignment, blueprint, dictaphone)
##   B  MAIN HALL           x -6.6 ..  2.4, z -0.9 .. 2.3   (1974 print, hidden door, markings)
##   C  PHOTOGRAPHY STUDY   x  2.4 ..  6.4, z -1.4 .. 1.9   (camera, card, note)
##   D  FAMILY ROOM         x -3.0 ..  1.2, z -4.4 .. -0.9  (two portraits, note behind frame)
##   E  ROOM 17             x -6.4 .. -3.0, z -4.4 .. -0.9  (archive box, file, recording, plate camera)
##
## Built procedurally from primitives (WorldKit) so it stays light on modest PCs.
## Each area is built by its own builder in scripts/environment/areas/. Geometry
## is plain boxes; lighting is shadowless omnis; evidence is always visible.
## main.gd reads the exported references below and never touches geometry.

const H := 3.0
const T := 0.16

var kit: WorldKit

# --- Layout rectangles (x0, x1, z0, z1) ---
const AREA_RECTS := {
	"entrance": [-9.0, -6.6, -0.9, 2.3],
	"main_hall": [-6.6, 2.4, -0.9, 2.3],
	"photo_study": [2.4, 6.4, -1.4, 1.9],
	"family_room": [-3.0, 1.2, -4.4, -0.9],
	"room17": [-6.4, -3.0, -4.4, -0.9],
}

var spawn_position: Vector3 = Vector3(-7.9, 0.05, 1.45)
var spawn_yaw: float = -PI / 2.0
## Where the player is put when an area is restored from a save (area id -> [x, z, yaw]).
var area_spawns: Dictionary = {
	"entrance": [-7.9, 1.45, -PI / 2.0],
	"main_hall": [-5.6, 0.8, -PI / 2.0],
	"photo_study": [3.4, 0.7, -PI / 2.0],
	"family_room": [-1.05, -1.6, 0.0],
	"room17": [-4.8, -1.45, 0.0],
}

var hidden_door: WallDoor
var plate_camera: ChapterEndInteractable
var portrait_note: ReadableInteractable
var room17_light: OmniLight3D
var area_triggers: Dictionary = {}     # area id -> Area3D

var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.seed = 1974
	kit = WorldKit.new()
	_build_shell()
	_build_area_triggers()
	_build_environment()
	# area builders (own scripts, see scripts/environment/areas/)
	_run_builder("res://scripts/environment/areas/entrance_builder.gd")
	_run_builder("res://scripts/environment/areas/hall_builder.gd")
	_run_builder("res://scripts/environment/areas/study_builder.gd")
	_run_builder("res://scripts/environment/areas/family_builder.gd")
	_run_builder("res://scripts/environment/areas/room17_builder.gd")
	apply_world_state()


func _run_builder(script_path: String) -> void:
	var scr: Script = load(script_path) as Script
	if scr == null:
		push_error("HouseWorld: missing builder %s" % script_path)
		return
	var inst: Object = scr.new()
	if inst.has_method("build"):
		inst.call("build", self)


# =============================================================================
# Shared helpers used by the area builders
# =============================================================================

func make_readable(parent: Node, node_name: String, kind: String, data_id: String, action: String, prompt: String, pos: Vector3, area_size: Vector3, sound: String = "pickup_paper.wav", surface_evidence: String = "", take_hide: bool = false) -> ReadableInteractable:
	var it := ReadableInteractable.new()
	it.name = node_name
	it.kind = kind
	it.data_id = data_id
	it.action_label = action
	it.prompt_text = prompt
	it.sound_file = sound
	it.surface_evidence_id = surface_evidence
	it.hide_on_take = take_hide
	it.position = pos
	parent.add_child(it)
	kit.attach_area(it, area_size)
	return it


func make_flavor(parent: Node, node_name: String, action: String, prompt: String, text: String, pos: Vector3, area_size: Vector3, extra: Dictionary = {}) -> FlavorInteractable:
	var it := FlavorInteractable.new()
	it.name = node_name
	it.action_label = action
	it.prompt_text = prompt
	it.text = text
	it.sound_file = str(extra.get("sound", "ui_click.wav"))
	it.evidence_id = str(extra.get("evidence_id", ""))
	it.alt_text = str(extra.get("alt_text", ""))
	it.alt_flag = str(extra.get("alt_flag", ""))
	it.alt_evidence_id = str(extra.get("alt_evidence_id", ""))
	it.repeatable = bool(extra.get("repeatable", true))
	it.position = pos
	parent.add_child(it)
	kit.attach_area(it, area_size)
	return it


## Area trigger: an Area3D on layer 3 ("trigger") that reports when the player enters.
func _add_area_trigger(id: String, rect: Array, height: float = 2.4) -> void:
	var x0 := float(rect[0])
	var x1 := float(rect[1])
	var z0 := float(rect[2])
	var z1 := float(rect[3])
	var a := Area3D.new()
	a.name = "AreaTrigger_" + id
	a.collision_layer = 4
	a.collision_mask = 1
	a.monitoring = true
	a.monitorable = false
	a.position = Vector3((x0 + x1) * 0.5, height * 0.5, (z0 + z1) * 0.5)
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(x1 - x0, height, z1 - z0)
	cs.shape = shape
	a.add_child(cs)
	add_child(a)
	area_triggers[id] = a


func _build_area_triggers() -> void:
	for id in AREA_RECTS.keys():
		_add_area_trigger(str(id), AREA_RECTS[id])


# =============================================================================
# Shell: floor, ceiling, environment
# =============================================================================

func _build_shell() -> void:
	var shell := Node3D.new()
	shell.name = "Shell"
	add_child(shell)
	# One floor slab under the whole first floor.
	var floor_mat := kit.mat("floor", "res://assets/textures/wood_floor.jpg", Vector2(7.2, 3.6), Color(0.80, 0.78, 0.76), 0.72, false, 1.0, 0.75)
	var cx := -1.3
	var cz := -1.05
	kit.box(shell, "Floor", Vector3(16.4, 0.1, 7.6), Vector3(cx, -0.05, cz), floor_mat, Vector3.ZERO, false)
	kit.static_box(shell, "FloorBody", Vector3(17.0, 0.3, 8.2), Vector3(cx, -0.15, cz))
	# One ceiling slab.
	var ceil_mat := kit.mat("ceil", "res://assets/textures/plaster_ceiling.jpg", Vector2(5.6, 2.8), Color(0.56, 0.54, 0.50), 0.95, false, 0.6, 0.5)
	kit.box(shell, "Ceiling", Vector3(16.4, 0.12, 7.6), Vector3(cx, H + 0.06, cz), ceil_mat, Vector3.ZERO, false)


func _build_environment() -> void:
	var we := WorldEnvironment.new()
	we.name = "WorldEnvironment"
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.012, 0.014, 0.02)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.42, 0.44, 0.52)
	env.ambient_light_energy = 0.62
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.12
	env.tonemap_white = 1.15
	env.adjustment_enabled = true
	env.adjustment_saturation = 0.86
	env.adjustment_contrast = 1.04
	# Subtle bloom so lamp shades and the bare bulb catch a halo. GLES3 here
	# renders LDR (tonemapped), so the threshold works on tonemapped values:
	# 0.75 catches the emissive fixtures without smearing the walls.
	env.glow_enabled = true
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	env.glow_intensity = 0.45
	env.glow_strength = 1.1
	env.glow_bloom = 0.0
	env.glow_hdr_threshold = 0.75
	env.glow_hdr_scale = 0.25
	env.glow_normalized = true
	# Gentle depth fog: the far end of the hall falls off into darkness.
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_light_color = Color(0.030, 0.028, 0.026)
	env.fog_depth_begin = 5.5
	env.fog_depth_end = 16.0
	env.fog_depth_curve = 1.6
	env.fog_density = 0.20
	we.environment = env
	add_child(we)


# =============================================================================
# World state (called on ready and after a save is loaded)
# =============================================================================

## Re-syncs dynamic world objects from GameState flags.
func apply_world_state() -> void:
	if hidden_door != null and GameState.get_flag("room17_open") and not hidden_door.is_open:
		hidden_door.open_instantly()
	if portrait_note != null:
		var show_note: bool = GameState.get_flag("portrait_inspected") or PhotoLibrary.has_photo("photo_family_before")
		_set_portrait_note_revealed(show_note)
	if plate_camera != null:
		plate_camera.refresh_from_state()
	_sync_taken_readables()


## Props lifted from the house (hide_on_take) stay hidden once their document,
## recording or photograph is already in the journal — including after a load.
func _sync_taken_readables() -> void:
	var stack: Array = [self]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is ReadableInteractable:
			var it := n as ReadableInteractable
			if it.hide_on_take and _readable_is_taken(it):
				it.take_down()
		for c in n.get_children():
			stack.append(c)


func _readable_is_taken(it: ReadableInteractable) -> bool:
	match it.kind:
		"document", "recording":
			return DocumentLibrary.is_discovered(it.data_id)
		"photo":
			return PhotoLibrary.has_photo(it.data_id)
	return false


## Called by main.gd when the player has examined the four-figure portrait:
## the folded note taped behind the frame becomes visible / reachable.
func reveal_portrait_note() -> void:
	_set_portrait_note_revealed(true)


func _set_portrait_note_revealed(show_note: bool) -> void:
	if portrait_note == null:
		return
	var holder := portrait_note.get_parent()
	if holder is Node3D:
		(holder as Node3D).visible = show_note
	portrait_note.visible = show_note
	portrait_note.enabled = show_note
	for c in portrait_note.get_children():
		if c is CollisionShape3D:
			(c as CollisionShape3D).set_deferred("disabled", not show_note)


## The area whose layout rectangle contains the given world position ("" if
## the position is outside every room).
func get_area_at(world_pos: Vector3) -> String:
	for id in AREA_RECTS.keys():
		var r: Array = AREA_RECTS[id]
		if world_pos.x >= float(r[0]) and world_pos.x <= float(r[1]) and world_pos.z >= float(r[2]) and world_pos.z <= float(r[3]):
			return str(id)
	return ""


## Teleport target for an area id from the save system: Vector3 position + yaw.
func get_area_spawn(area_id: String) -> Dictionary:
	if area_spawns.has(area_id):
		var s: Array = area_spawns[area_id]
		return {"position": Vector3(float(s[0]), 0.05, float(s[1])), "yaw": float(s[2])}
	return {"position": spawn_position, "yaw": spawn_yaw}
