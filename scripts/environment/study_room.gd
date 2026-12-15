class_name StudyRoom
extends Node3D
## Builds the Blackwood House study procedurally from primitives, materials and
## the generated textures under assets/textures. Everything here is lightweight
## (boxes, planes, one shadow-casting directional light, two shadowless fill
## omnis) so the room runs at 30+ FPS on integrated graphics at 1280x720.
##
## Gameplay objects (interactables, capture points) are created here and
## discovered by main.gd through groups and the exported references below, so
## the room knows nothing about UI and the main scene knows nothing about geometry.

const ROOM_W := 5.2      # x: -2.6 .. 2.6
const ROOM_D := 6.8      # z: -3.4 .. 3.4
const ROOM_H := 2.9
const HALF_W := 2.6
const HALF_D := 3.4
const WALL_T := 0.16

var spawn_position: Vector3 = Vector3(0, 0.05, 2.75)
var spawn_yaw: float = 0.0
var door: DoorInteractable
var portrait: PortraitInteractable
var exit_area: Area3D
var exit_spawn_position: Vector3 = Vector3(0, 0.05, 4.6)
var player_floor_normal_correction: float = 0.0

var _mats: Dictionary = {}
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.seed = 1974
	_build_materials()
	_build_shell()
	_build_window_and_view()
	_build_door_and_corridor()
	_build_furniture()
	_build_wall_decor()
	_build_desk_items()
	_build_shelf_items()
	_build_loose_finds()
	_build_capture_points()
	_build_lights()
	_build_environment()
	_build_dust()


# =============================================================================
# Materials & primitive helpers
# =============================================================================

func _tex(path: String) -> Texture2D:
	if ResourceLoader.exists(path):
		return load(path) as Texture2D
	return null


func _mat(name: String, tex_path: String, uv_scale: Vector2, tint: Color = Color.WHITE, rough: float = 0.95, unshaded: bool = false) -> StandardMaterial3D:
	if _mats.has(name + "|" + str(uv_scale) + "|" + str(tint) + "|" + str(unshaded)):
		return _mats[name + "|" + str(uv_scale) + "|" + str(tint) + "|" + str(unshaded)]
	var m := StandardMaterial3D.new()
	if tex_path != "":
		m.albedo_texture = _tex(tex_path)
	m.uv1_scale = Vector3(uv_scale.x, uv_scale.y, 1.0)
	m.albedo_color = tint
	m.roughness = rough
	m.metallic = 0.0
	m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED if unshaded else BaseMaterial3D.SPECULAR_SCHLICK_GGX
	if unshaded:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_mats[name + "|" + str(uv_scale) + "|" + str(tint) + "|" + str(unshaded)] = m
	return m


func _flat_mat(name: String, color: Color, rough: float = 0.9, emission: Color = Color.BLACK, emission_energy: float = 0.0, unshaded: bool = false) -> StandardMaterial3D:
	var key := "flat|" + name + "|" + str(emission) + "|" + str(emission_energy)
	if _mats.has(key):
		return _mats[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	m.metallic = 0.0
	m.specular_mode = BaseMaterial3D.SPECULAR_SCHLICK_GGX
	if emission_energy > 0.0:
		m.emission_enabled = true
		m.emission = emission
		m.emission_energy_multiplier = emission_energy
	if unshaded:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mats[key] = m
	return m


func _add_box(parent: Node, node_name: String, size: Vector3, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO, cast_shadow: bool = true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	var mesh := BoxMesh.new()
	mesh.size = size
	mi.mesh = mesh
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast_shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


func _add_cylinder(parent: Node, node_name: String, radius_top: float, radius_bottom: float, height: float, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO, segments: int = 12) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius_top
	mesh.bottom_radius = radius_bottom
	mesh.height = height
	mesh.radial_segments = segments
	mesh.rings = 1
	mi.mesh = mesh
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.material_override = mat
	parent.add_child(mi)
	return mi


func _add_quad(parent: Node, node_name: String, size: Vector2, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	var mesh := QuadMesh.new()
	mesh.size = size
	mi.mesh = mesh
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


## Static collision box on physics layer 1 ("world").
func _add_static_box(parent: Node, node_name: String, size: Vector3, pos: Vector3, rot_deg: Vector3 = Vector3.ZERO, layer: int = 1) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = node_name
	body.collision_layer = layer
	body.collision_mask = 0
	body.position = pos
	body.rotation_degrees = rot_deg
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	cs.shape = shape
	body.add_child(cs)
	parent.add_child(body)
	return body


## Area3D used as an interactable target volume (physics layer 2).
func _attach_area(target: Interactable, size: Vector3, offset: Vector3 = Vector3.ZERO) -> void:
	target.collision_layer = 2
	target.collision_mask = 0
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	cs.shape = shape
	cs.position = offset
	target.add_child(cs)


# =============================================================================
# Shell: floor, ceiling, walls
# =============================================================================

func _build_materials() -> void:
	# Pre-warm the shared materials that are used with fixed UV scales.
	pass


func _build_shell() -> void:
	var shell := Node3D.new()
	shell.name = "Shell"
	add_child(shell)

	# Floor
	var floor_mesh := _add_box(shell, "Floor", Vector3(ROOM_W + 0.4, 0.1, ROOM_D + 0.4), Vector3(0, -0.05, 0), _mat("floor", "res://assets/textures/wood_floor.jpg", Vector2(2.6, 3.4), Color(0.86, 0.84, 0.82)), Vector3.ZERO, false)
	floor_mesh.name = "Floor"
	_add_static_box(shell, "FloorBody", Vector3(ROOM_W + 0.8, 0.2, ROOM_D + 3.0), Vector3(0, -0.1, 1.2))

	# Ceiling
	_add_box(shell, "Ceiling", Vector3(ROOM_W + 0.4, 0.12, ROOM_D + 0.4), Vector3(0, ROOM_H + 0.06, 0), _mat("ceil", "res://assets/textures/plaster_ceiling.jpg", Vector2(2.0, 2.6), Color(0.62, 0.60, 0.56)), Vector3.ZERO, false)

	# Wall materials (wallpaper tiled by world size)
	var wall_tex := "res://assets/textures/wallpaper.jpg"
	var east_mat := _mat("wall_east", wall_tex, Vector2(ROOM_D / 1.9, ROOM_H / 1.9), Color(0.72, 0.70, 0.64))
	var west_mat := _mat("wall_west", wall_tex, Vector2(ROOM_D / 1.9, ROOM_H / 1.9), Color(0.66, 0.65, 0.60))
	var north_mat := _mat("wall_north", wall_tex, Vector2(ROOM_W / 1.9, ROOM_H / 1.9), Color(0.72, 0.70, 0.64))
	var south_mat := _mat("wall_south", wall_tex, Vector2(ROOM_W / 1.9, ROOM_H / 1.9), Color(0.70, 0.68, 0.62))

	# East wall (x = +HALF_W)
	_add_box(shell, "WallEast", Vector3(WALL_T, ROOM_H, ROOM_D + WALL_T * 2.0), Vector3(HALF_W + WALL_T * 0.5, ROOM_H * 0.5, 0), east_mat)
	# West wall (x = -HALF_W)
	_add_box(shell, "WallWest", Vector3(WALL_T, ROOM_H, ROOM_D + WALL_T * 2.0), Vector3(-HALF_W - WALL_T * 0.5, ROOM_H * 0.5, 0), west_mat)
	# South wall in two piers around the door opening (opening x: -0.475 .. 0.475, height 2.06)
	var door_half := 0.475
	var door_h := 2.06
	var s_left_w := HALF_W - door_half
	_add_box(shell, "WallSouthL", Vector3(s_left_w, ROOM_H, WALL_T), Vector3(-(door_half + s_left_w * 0.5), ROOM_H * 0.5, HALF_D + WALL_T * 0.5), south_mat)
	_add_box(shell, "WallSouthR", Vector3(s_left_w, ROOM_H, WALL_T), Vector3(door_half + s_left_w * 0.5, ROOM_H * 0.5, HALF_D + WALL_T * 0.5), south_mat)
	_add_box(shell, "WallSouthTop", Vector3(door_half * 2.0, ROOM_H - door_h, WALL_T), Vector3(0, door_h + (ROOM_H - door_h) * 0.5, HALF_D + WALL_T * 0.5), south_mat)
	# South wall collision (piers + lintel)
	_add_static_box(shell, "SouthColL", Vector3(s_left_w, ROOM_H, WALL_T), Vector3(-(door_half + s_left_w * 0.5), ROOM_H * 0.5, HALF_D + WALL_T * 0.5))
	_add_static_box(shell, "SouthColR", Vector3(s_left_w, ROOM_H, WALL_T), Vector3(door_half + s_left_w * 0.5, ROOM_H * 0.5, HALF_D + WALL_T * 0.5))
	_add_static_box(shell, "SouthColTop", Vector3(door_half * 2.0, ROOM_H - door_h, WALL_T), Vector3(0, door_h + (ROOM_H - door_h) * 0.5, HALF_D + WALL_T * 0.5))
	# East/West/North collision
	_add_static_box(shell, "EastCol", Vector3(WALL_T, ROOM_H, ROOM_D + 0.4), Vector3(HALF_W + WALL_T * 0.5, ROOM_H * 0.5, 0))
	_add_static_box(shell, "WestCol", Vector3(WALL_T, ROOM_H, ROOM_D + 0.4), Vector3(-HALF_W - WALL_T * 0.5, ROOM_H * 0.5, 0))

	# North wall (z = -HALF_D) with a window opening: x -0.65..0.65, y 1.00..2.50
	var win_half := 0.65
	var win_y0 := 1.00
	var win_y1 := 2.50
	var n_side_w := HALF_W - win_half
	_add_box(shell, "WallNorthL", Vector3(n_side_w, ROOM_H, WALL_T), Vector3(-(win_half + n_side_w * 0.5), ROOM_H * 0.5, -HALF_D - WALL_T * 0.5), north_mat)
	_add_box(shell, "WallNorthR", Vector3(n_side_w, ROOM_H, WALL_T), Vector3(win_half + n_side_w * 0.5, ROOM_H * 0.5, -HALF_D - WALL_T * 0.5), north_mat)
	_add_box(shell, "WallNorthBelow", Vector3(win_half * 2.0, win_y0, WALL_T), Vector3(0, win_y0 * 0.5, -HALF_D - WALL_T * 0.5), north_mat)
	_add_box(shell, "WallNorthAbove", Vector3(win_half * 2.0, ROOM_H - win_y1, WALL_T), Vector3(0, win_y1 + (ROOM_H - win_y1) * 0.5, -HALF_D - WALL_T * 0.5), north_mat)
	_add_static_box(shell, "NorthColL", Vector3(n_side_w, ROOM_H, WALL_T), Vector3(-(win_half + n_side_w * 0.5), ROOM_H * 0.5, -HALF_D - WALL_T * 0.5))
	_add_static_box(shell, "NorthColR", Vector3(n_side_w, ROOM_H, WALL_T), Vector3(win_half + n_side_w * 0.5, ROOM_H * 0.5, -HALF_D - WALL_T * 0.5))
	_add_static_box(shell, "NorthColBelow", Vector3(win_half * 2.0, win_y0, WALL_T), Vector3(0, win_y0 * 0.5, -HALF_D - WALL_T * 0.5))
	_add_static_box(shell, "NorthColAbove", Vector3(win_half * 2.0, ROOM_H - win_y1, WALL_T), Vector3(0, win_y1 + (ROOM_H - win_y1) * 0.5, -HALF_D - WALL_T * 0.5))

	# Skirting boards (cheap visual anchor)
	var skirt_mat := _flat_mat("skirting", Color(0.22, 0.18, 0.14), 0.85)
	_add_box(shell, "SkirtEast", Vector3(0.03, 0.14, ROOM_D), Vector3(HALF_W - 0.015, 0.07, 0), skirt_mat, Vector3.ZERO, false)
	_add_box(shell, "SkirtWest", Vector3(0.03, 0.14, ROOM_D), Vector3(-HALF_W + 0.015, 0.07, 0), skirt_mat, Vector3.ZERO, false)
	_add_box(shell, "SkirtNorth", Vector3(ROOM_W, 0.14, 0.03), Vector3(0, 0.07, -HALF_D + 0.015), skirt_mat, Vector3.ZERO, false)

	# Rug
	_add_box(shell, "Rug", Vector3(2.7, 0.012, 2.0), Vector3(0, 0.008, -1.15), _mat("rug", "res://assets/textures/rug.jpg", Vector2(1, 1), Color(0.86, 0.82, 0.78)), Vector3.ZERO, false)


# =============================================================================
# Window + exterior view
# =============================================================================

func _build_window_and_view() -> void:
	var win := Node3D.new()
	win.name = "Window"
	add_child(win)
	var frame_mat := _flat_mat("win_frame", Color(0.16, 0.13, 0.10), 0.8)
	var win_half := 0.65
	var win_y0 := 1.00
	var win_y1 := 2.50
	var win_h := win_y1 - win_y0
	var win_yc := (win_y0 + win_y1) * 0.5
	var z := -HALF_D - 0.06
	# outer frame
	_add_box(win, "FrameL", Vector3(0.08, win_h, 0.14), Vector3(-win_half + 0.04, win_yc, z), frame_mat)
	_add_box(win, "FrameR", Vector3(0.08, win_h, 0.14), Vector3(win_half - 0.04, win_yc, z), frame_mat)
	_add_box(win, "FrameT", Vector3(win_half * 2.0, 0.08, 0.14), Vector3(0, win_y1 - 0.04, z), frame_mat)
	_add_box(win, "FrameB", Vector3(win_half * 2.0, 0.10, 0.14), Vector3(0, win_y0 + 0.05, z), frame_mat)
	# mullions: 3 columns x 3 rows
	for i in [1, 2]:
		var x := -win_half + (win_half * 2.0) * (float(i) / 3.0)
		_add_box(win, "MullionV%d" % i, Vector3(0.035, win_h - 0.2, 0.06), Vector3(x, win_yc, z), frame_mat, Vector3.ZERO, false)
	for i in [1, 2]:
		var y := win_y0 + win_h * (float(i) / 3.0)
		_add_box(win, "MullionH%d" % i, Vector3(win_half * 2.0 - 0.16, 0.035, 0.06), Vector3(0, y, z), frame_mat, Vector3.ZERO, false)
	# window sill (interior)
	_add_box(win, "Sill", Vector3(win_half * 2.0 + 0.3, 0.06, 0.26), Vector3(0, win_y0 - 0.01, -HALF_D + 0.06), frame_mat)
	# Exterior backdrop (unshaded, self-illuminated "overcast dusk" painting)
	var ext_mat := _mat("exterior", "res://assets/textures/exterior_dusk.jpg", Vector2(1, 1), Color(1, 1, 1), 1.0, true)
	_add_quad(win, "ExteriorView", Vector2(7.0, 4.6), Vector3(0, 1.9, -HALF_D - 1.8), ext_mat)
	# Glass sheet: faint translucent quad so the panes read as glass
	var glass := StandardMaterial3D.new()
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.albedo_color = Color(0.72, 0.78, 0.84, 0.10)
	glass.roughness = 0.1
	glass.specular_mode = BaseMaterial3D.SPECULAR_SCHLICK_GGX
	_add_quad(win, "Glass", Vector2(win_half * 2.0 - 0.16, win_h - 0.18), Vector3(0, win_yc, z - 0.02), glass)
	# Curtains (flanking, with a tie-back pinch suggestion)
	var curtain_mat := _mat("curtain", "res://assets/textures/curtain.jpg", Vector2(1.2, 1.0), Color(0.55, 0.52, 0.50))
	_add_box(win, "CurtainL", Vector3(0.52, win_h + 0.42, 0.09), Vector3(-win_half - 0.28, win_yc + 0.16, -HALF_D + 0.16), curtain_mat, Vector3(0, 0, 2.0), false)
	_add_box(win, "CurtainR", Vector3(0.52, win_h + 0.42, 0.09), Vector3(win_half + 0.28, win_yc + 0.16, -HALF_D + 0.16), curtain_mat, Vector3(0, 0, -2.0), false)
	# Curtain rod
	_add_cylinder(win, "Rod", 0.022, 0.022, win_half * 2.0 + 1.5, Vector3(0, win_y1 + 0.38, -HALF_D + 0.15), _flat_mat("brass", Color(0.30, 0.24, 0.15), 0.5), Vector3(0, 0, 90), 8)

	# Window interactable (look out)
	var w_i := FlavorInteractable.new()
	w_i.name = "WindowInteractable"
	w_i.position = Vector3(0, win_yc, -HALF_D + 0.2)
	w_i.action_label = "Look"
	w_i.prompt_text = "Look out of the window"
	w_i.text = "Rain, then the lawn, then the iron gate at the end of the path. It is chained shut. The road beyond is empty in both directions."
	w_i.sound_file = "paper_rattle.wav"
	win.add_child(w_i)
	_attach_area(w_i, Vector3(1.3, 1.3, 0.3))


# =============================================================================
# Door, corridor and exit
# =============================================================================

func _build_door_and_corridor() -> void:
	var door_root := Node3D.new()
	door_root.name = "Door"
	add_child(door_root)
	var door_half := 0.475
	var door_h := 2.06
	var door_mat := _mat("door", "res://assets/textures/wood_dark.jpg", Vector2(0.6, 1.2), Color(0.72, 0.62, 0.56))
	# Frame casing
	var casing_mat := _flat_mat("casing", Color(0.15, 0.115, 0.085), 0.85)
	_add_box(door_root, "CasingL", Vector3(0.09, door_h + 0.06, 0.22), Vector3(-door_half - 0.045, (door_h + 0.06) * 0.5, HALF_D + 0.02), casing_mat)
	_add_box(door_root, "CasingR", Vector3(0.09, door_h + 0.06, 0.22), Vector3(door_half + 0.045, (door_h + 0.06) * 0.5, HALF_D + 0.02), casing_mat)
	_add_box(door_root, "CasingT", Vector3(door_half * 2.0 + 0.18, 0.10, 0.22), Vector3(0, door_h + 0.08, HALF_D + 0.02), casing_mat)

	# Pivot at the hinge (west side of opening); leaf extends along +x
	var pivot := Node3D.new()
	pivot.name = "Pivot"
	pivot.position = Vector3(-door_half + 0.01, 0, HALF_D + 0.02)
	door_root.add_child(pivot)
	var leaf := _add_box(pivot, "Leaf", Vector3(door_half * 2.0 - 0.02, door_h - 0.02, 0.055), Vector3(door_half - 0.01, (door_h - 0.02) * 0.5, 0), door_mat)
	# recessed panels (visual detail)
	var panel_mat := _flat_mat("door_panel", Color(0.115, 0.085, 0.06), 0.85)
	for py in [0.58, 1.48]:
		_add_box(pivot, "PanelTop%s" % str(py), Vector3(0.62, 0.70, 0.02), Vector3(door_half - 0.01, py + 0.1, -0.035), panel_mat, Vector3.ZERO, false)
	# brass knob
	var knob_mat := _flat_mat("knob", Color(0.62, 0.50, 0.26), 0.35)
	var knob_mi := _add_cylinder(pivot, "Knob", 0.035, 0.035, 0.06, Vector3(door_half * 2.0 - 0.12, 1.02, -0.055), knob_mat, Vector3(90, 0, 0), 10)
	knob_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_add_box(pivot, "KnobPlate", Vector3(0.07, 0.17, 0.015), Vector3(door_half * 2.0 - 0.12, 1.02, -0.032), knob_mat, Vector3.ZERO, false)
	# Blocker: stops the player walking through the closed door
	var blocker := StaticBody3D.new()
	blocker.name = "Blocker"
	blocker.collision_layer = 1
	blocker.collision_mask = 0
	blocker.position = Vector3(door_half - 0.01, door_h * 0.5, 0)
	var bcs := CollisionShape3D.new()
	var bshape := BoxShape3D.new()
	bshape.size = Vector3(door_half * 2.0, door_h, 0.25)
	bcs.shape = bshape
	blocker.add_child(bcs)
	pivot.add_child(blocker)

	# Door interactable (covers the doorway)
	door = DoorInteractable.new()
	door.name = "StudyDoor"
	door.position = Vector3(0, 1.05, HALF_D - 0.20)
	door.pivot_path = NodePath("../Pivot")
	door.enabled = true
	door_root.add_child(door)
	_attach_area(door, Vector3(0.95, 2.0, 0.3))

	# Notice pinned on the inside of the door (readable document)
	var notice := ReadableInteractable.new()
	notice.name = "NoticePickup"
	notice.kind = "document"
	notice.data_id = "doc_notice"
	notice.action_label = "Read"
	notice.prompt_text = "Notice pinned inside the door"
	notice.position = Vector3(0.30, 1.46, HALF_D - 0.26)
	door_root.add_child(notice)
	_attach_area(notice, Vector3(0.30, 0.44, 0.22))
	_add_quad(door_root, "NoticePaper", Vector2(0.26, 0.345), Vector3(0.30, 1.46, HALF_D - 0.045), _mat("notice_tex", "res://assets/textures/notice_paper.png", Vector2(1, 1), Color(0.86, 0.84, 0.80)), Vector3(0, 180, 0))

	# --- Corridor stub beyond the door, so "outside the room" exists
	var corr := Node3D.new()
	corr.name = "Corridor"
	add_child(corr)
	var corr_depth := 2.7
	var corr_front := HALF_D + WALL_T      # 3.56: back face of the study's south wall
	var corr_mid := corr_front + corr_depth * 0.5
	var corr_mat := _mat("corridor_wall", "res://assets/textures/wallpaper.jpg", Vector2(1.4, 1.6), Color(0.36, 0.36, 0.38))
	var corr_floor := _mat("corridor_floor", "res://assets/textures/wood_floor.jpg", Vector2(2.0, 1.4), Color(0.5, 0.5, 0.52))
	# floor & ceiling
	_add_box(corr, "CorrFloor", Vector3(ROOM_W + 0.2, 0.1, corr_depth), Vector3(0, -0.05, corr_mid), corr_floor, Vector3.ZERO, false)
	_add_box(corr, "CorrCeil", Vector3(ROOM_W + 0.2, 0.12, corr_depth), Vector3(0, ROOM_H + 0.06, corr_mid), _flat_mat("corr_ceil", Color(0.2, 0.2, 0.21), 0.95), Vector3.ZERO, false)
	# corridor far wall + side walls
	_add_box(corr, "CorrBack", Vector3(ROOM_W + 0.5, ROOM_H, 0.16), Vector3(0, ROOM_H * 0.5, corr_front + corr_depth + 0.08), corr_mat)
	_add_static_box(corr, "CorrBackCol", Vector3(ROOM_W + 0.5, ROOM_H, 0.16), Vector3(0, ROOM_H * 0.5, corr_front + corr_depth + 0.08))
	_add_box(corr, "CorrSideL", Vector3(0.16, ROOM_H, corr_depth), Vector3(-HALF_W - WALL_T * 0.5, ROOM_H * 0.5, corr_mid), corr_mat)
	_add_box(corr, "CorrSideR", Vector3(0.16, ROOM_H, corr_depth), Vector3(HALF_W + WALL_T * 0.5, ROOM_H * 0.5, corr_mid), corr_mat)
	_add_static_box(corr, "CorrSideLCol", Vector3(0.16, ROOM_H, corr_depth), Vector3(-HALF_W - WALL_T * 0.5, ROOM_H * 0.5, corr_mid))
	_add_static_box(corr, "CorrSideRCol", Vector3(0.16, ROOM_H, corr_depth), Vector3(HALF_W + WALL_T * 0.5, ROOM_H * 0.5, corr_mid))
	# a cold sideboard silhouette in the corridor for depth
	_add_box(corr, "CorrCabinet", Vector3(1.1, 0.95, 0.4), Vector3(-1.6, 0.475, corr_front + 1.5), _flat_mat("corr_cab", Color(0.09, 0.08, 0.075), 0.9))
	# a thin rug runner leading away from the study door
	_add_box(corr, "CorrRunner", Vector3(1.1, 0.01, 2.2), Vector3(0, 0.006, corr_mid + 0.1), _mat("rug", "res://assets/textures/rug.jpg", Vector2(0.5, 0.9), Color(0.5, 0.48, 0.46)), Vector3.ZERO, false)
	# exit trigger
	exit_area = Area3D.new()
	exit_area.name = "ExitArea"
	exit_area.collision_layer = 4
	exit_area.collision_mask = 1
	exit_area.monitoring = true
	exit_area.position = Vector3(0, 1.0, corr_front + 1.55)
	var ecs := CollisionShape3D.new()
	var eshape := BoxShape3D.new()
	eshape.size = Vector3(2.4, 2.2, 0.8)
	ecs.shape = eshape
	exit_area.add_child(ecs)
	corr.add_child(exit_area)


# =============================================================================
# Furniture
# =============================================================================

func _build_furniture() -> void:
	var furn := Node3D.new()
	furn.name = "Furniture"
	add_child(furn)
	var wood := _mat("desk_wood", "res://assets/textures/wood_dark.jpg", Vector2(1.6, 0.5), Color(0.66, 0.52, 0.42))
	var wood_dark := _mat("chair_wood", "res://assets/textures/wood_dark.jpg", Vector2(0.5, 0.8), Color(0.52, 0.40, 0.32))
	var shelf_wood := _mat("shelf_wood", "res://assets/textures/wood_dark.jpg", Vector2(1.4, 1.0), Color(0.48, 0.37, 0.30))

	# --- Desk under the north window (top y = 0.78)
	# Desk centred at (0, 0, -2.95): top x [-0.95, 0.95], z [-3.3, -2.6]
	_add_box(furn, "DeskTop", Vector3(1.9, 0.06, 0.7), Vector3(0, 0.75, -2.95), wood)
	_add_box(furn, "DeskPedL", Vector3(0.46, 0.72, 0.62), Vector3(-0.69, 0.36, -2.95), wood)
	_add_box(furn, "DeskPedR", Vector3(0.46, 0.72, 0.62), Vector3(0.69, 0.36, -2.95), wood)
	_add_box(furn, "DeskDrawerFrontL", Vector3(0.38, 0.2, 0.03), Vector3(-0.69, 0.56, -2.63), wood_dark, Vector3.ZERO, false)
	_add_box(furn, "DeskDrawerFrontR", Vector3(0.38, 0.2, 0.03), Vector3(0.69, 0.56, -2.63), wood_dark, Vector3.ZERO, false)
	_add_box(furn, "DeskKneehole", Vector3(0.9, 0.5, 0.06), Vector3(0, 0.5, -3.28), wood_dark, Vector3.ZERO, false)
	var knob_m := _flat_mat("knob", Color(0.62, 0.50, 0.26), 0.35)
	_add_box(furn, "DeskPullL", Vector3(0.1, 0.03, 0.03), Vector3(-0.69, 0.56, -2.60), knob_m, Vector3.ZERO, false)
	_add_box(furn, "DeskPullR", Vector3(0.1, 0.03, 0.03), Vector3(0.69, 0.56, -2.60), knob_m, Vector3.ZERO, false)
	_add_static_box(furn, "DeskBody", Vector3(1.9, 0.8, 0.7), Vector3(0, 0.4, -2.95))

	# Desk interactable (flavour + hint about the camera)
	var desk_i := FlavorInteractable.new()
	desk_i.name = "DeskInteractable"
	desk_i.position = Vector3(0, 0.44, -2.66)
	desk_i.action_label = "Inspect"
	desk_i.prompt_text = "Examine the writing desk"
	desk_i.text = "A heavy writing desk, cold to the touch. The drawers are empty except for one archive print. The dust on the top has been disturbed in the shape of a camera stand."
	desk_i.evidence_id = ""
	desk_i.sound_file = ""
	furn.add_child(desk_i)
	# Two volumes in front of the pedestals (the chair stands in the knee-hole,
	# so a single centre volume would always be occluded by the chair's area).
	_attach_area(desk_i, Vector3(0.46, 0.42, 0.2), Vector3(-0.69, 0.0, 0.0))
	var desk_cs2 := CollisionShape3D.new()
	var desk_shape2 := BoxShape3D.new()
	desk_shape2.size = Vector3(0.46, 0.42, 0.2)
	desk_cs2.shape = desk_shape2
	desk_cs2.position = Vector3(0.69, 0.0, 0.0)
	desk_i.add_child(desk_cs2)

	# Reading lamp (green shade) emitting a warm pool of light on the desk
	var lamp_x := 0.52
	var lamp_z := -3.08
	_add_cylinder(furn, "LampBase", 0.085, 0.11, 0.035, Vector3(lamp_x, 0.80, lamp_z), _flat_mat("lamp_base", Color(0.20, 0.16, 0.10), 0.4))
	_add_cylinder(furn, "LampStem", 0.014, 0.014, 0.34, Vector3(lamp_x, 0.97, lamp_z), _flat_mat("lamp_stem", Color(0.22, 0.18, 0.11), 0.4), Vector3.ZERO, 8)
	_add_cylinder(furn, "LampShade", 0.07, 0.17, 0.15, Vector3(lamp_x, 1.17, lamp_z + 0.03), _flat_mat("lamp_shade", Color(0.07, 0.24, 0.15), 0.55, Color(0.16, 0.44, 0.27), 0.38))
	# --- Old analog camera prop on the desk
	var cam := Node3D.new()
	cam.name = "AnalogCameraProp"
	cam.position = Vector3(0.16, 0.80, -3.10)
	cam.rotation_degrees = Vector3(0, 24, 0)
	furn.add_child(cam)
	_add_box(cam, "Body", Vector3(0.20, 0.12, 0.10), Vector3(0, 0.06, 0), _flat_mat("cam_body", Color(0.07, 0.07, 0.075), 0.55))
	_add_box(cam, "Top", Vector3(0.20, 0.03, 0.10), Vector3(0, 0.135, 0), _flat_mat("cam_chrome", Color(0.52, 0.52, 0.50), 0.35))
	_add_cylinder(cam, "Lens", 0.052, 0.056, 0.075, Vector3(0.0, 0.065, -0.085), _flat_mat("cam_lens", Color(0.03, 0.03, 0.035), 0.15), Vector3(90, 0, 0), 14)
	_add_cylinder(cam, "LensGlass", 0.036, 0.036, 0.006, Vector3(0.0, 0.065, -0.124), _flat_mat("cam_glass", Color(0.10, 0.14, 0.18), 0.05, Color(0.10, 0.16, 0.24), 0.4), Vector3(90, 0, 0), 14)
	_add_box(cam, "ViewFinder", Vector3(0.055, 0.035, 0.03), Vector3(-0.045, 0.168, 0.0), _flat_mat("cam_chrome", Color(0.52, 0.52, 0.50), 0.35))
	_add_cylinder(cam, "Winder", 0.022, 0.022, 0.02, Vector3(0.075, 0.16, 0.0), _flat_mat("cam_chrome", Color(0.52, 0.52, 0.50), 0.35), Vector3(0, 0, 0), 10)
	var cam_i := FlavorInteractable.new()
	cam_i.name = "CameraPropInteractable"
	cam_i.position = Vector3(0.14, 0.90, -2.72)
	cam_i.action_label = "Examine"
	cam_i.prompt_text = "Examine the old camera"
	cam_i.text = "A 35mm rangefinder, older than the house's wiring. There is still film in it. [F] raises a camera in this room — aim at a subject and press [SPACE] or the left mouse button to take an exposure."
	cam_i.sound_file = "ui_click.wav"
	furn.add_child(cam_i)
	_attach_area(cam_i, Vector3(0.3, 0.3, 0.4))

	# --- Chair: faces the desk and window (turned away from the door), matching the 1974 print
	var chair := Node3D.new()
	chair.name = "Chair"
	chair.position = Vector3(0.0, 0.0, -2.28)
	furn.add_child(chair)
	_add_box(chair, "Seat", Vector3(0.50, 0.06, 0.48), Vector3(0, 0.47, 0), wood_dark)
	_add_box(chair, "SeatCushion", Vector3(0.44, 0.045, 0.42), Vector3(0, 0.515, 0.01), _flat_mat("cushion", Color(0.22, 0.13, 0.11), 0.95), Vector3.ZERO, false)
	for lx in [-0.21, 0.21]:
		for lz in [-0.20, 0.20]:
			_add_box(chair, "Leg_%s_%s" % [str(lx), str(lz)], Vector3(0.055, 0.46, 0.055), Vector3(lx, 0.23, lz), wood_dark)
	# back on the door side (+z), so the chair faces the window (-z)
	for bx in [-0.21, 0.21]:
		_add_box(chair, "BackPost_%s" % str(bx), Vector3(0.055, 0.66, 0.055), Vector3(bx, 0.80, 0.215), wood_dark)
	_add_box(chair, "BackTopRail", Vector3(0.48, 0.09, 0.05), Vector3(0, 1.10, 0.215), wood_dark)
	_add_box(chair, "BackMidRail", Vector3(0.42, 0.06, 0.04), Vector3(0, 0.80, 0.215), wood_dark, Vector3.ZERO, false)
	for sx in [-0.13, 0.0, 0.13]:
		_add_box(chair, "Spindle_%s" % str(sx), Vector3(0.035, 0.28, 0.035), Vector3(sx, 0.95, 0.215), wood_dark, Vector3.ZERO, false)
	_add_static_box(furn, "ChairCol", Vector3(0.52, 1.05, 0.5), Vector3(0.0, 0.53, -2.28))
	var chair_i := FlavorInteractable.new()
	chair_i.name = "ChairInteractable"
	chair_i.position = Vector3(0.0, 0.82, -2.28)
	chair_i.action_label = "Inspect"
	chair_i.prompt_text = "Examine the oak chair"
	chair_i.text = "A high-backed oak chair, set square against the desk. It faces the window, with its back to the door. Nobody sitting in it would see you come in."
	chair_i.sound_file = "ui_click.wav"
	furn.add_child(chair_i)
	_attach_area(chair_i, Vector3(0.6, 0.75, 0.42))

	# --- Bookshelf against the west wall
	var shelf := Node3D.new()
	shelf.name = "Bookshelf"
	shelf.position = Vector3(-HALF_W + 0.17, 0, 0.1)
	furn.add_child(shelf)
	var sw := 0.34   # depth (x)
	var sh := 2.25   # height
	var sd := 2.3    # width (z)
	_add_box(shelf, "Back", Vector3(0.03, sh, sd), Vector3(-sw * 0.5 + 0.015, sh * 0.5, 0), shelf_wood)
	_add_box(shelf, "SideA", Vector3(sw, sh, 0.045), Vector3(0, sh * 0.5, -sd * 0.5 + 0.02), shelf_wood)
	_add_box(shelf, "SideB", Vector3(sw, sh, 0.045), Vector3(0, sh * 0.5, sd * 0.5 - 0.02), shelf_wood)
	_add_box(shelf, "TopBoard", Vector3(sw + 0.04, 0.06, sd + 0.04), Vector3(0.01, sh, 0), shelf_wood)
	var shelf_ys := [0.06, 0.50, 0.94, 1.38, 1.82, 2.22]
	for i in shelf_ys.size():
		_add_box(shelf, "Board%d" % i, Vector3(sw, 0.04, sd - 0.06), Vector3(0, shelf_ys[i], 0), shelf_wood)
	_add_static_box(furn, "ShelfCol", Vector3(0.36, sh, sd), Vector3(-HALF_W + 0.18, sh * 0.5, 0.1))
	# Books: rows of slim boxes with muted spines; deterministic pseudo-random sizes/colours
	# Muted, dusty cloth-bound spines (desaturated so they sit in the room's palette).
	var book_cols := [
		Color(0.25, 0.14, 0.12), Color(0.17, 0.21, 0.17), Color(0.14, 0.17, 0.21), Color(0.28, 0.23, 0.15),
		Color(0.21, 0.18, 0.15), Color(0.30, 0.26, 0.21), Color(0.17, 0.13, 0.11), Color(0.23, 0.20, 0.21),
		Color(0.26, 0.24, 0.19), Color(0.14, 0.15, 0.16),
	]
	var book_root := Node3D.new()
	book_root.name = "Books"
	shelf.add_child(book_root)
	for row in range(shelf_ys.size() - 1):
		var base_y: float = shelf_ys[row] + 0.02
		var gap_top: float = shelf_ys[row + 1] - base_y
		var z_cursor := -sd * 0.5 + 0.10
		var z_end := sd * 0.5 - 0.10
		var row_index := 0
		while z_cursor < z_end - 0.05:
			# leave gaps on some rows for the recorder, ledger and coroner's slip
			if row == 1 and z_cursor > -0.62 and z_cursor < -0.12:
				z_cursor = -0.12
				continue
			if row == 2 and z_cursor > 0.10 and z_cursor < 0.58:
				z_cursor = 0.58
				continue
			if row == 3 and z_cursor > 0.44 and z_cursor < 0.82:
				z_cursor = 0.82
				continue
			var bw := 0.035 + _rng.randf() * 0.04
			var bh := gap_top * (0.62 + _rng.randf() * 0.3)
			var bd := 0.20 + _rng.randf() * 0.06
			var tilt := 0.0
			if _rng.randf() < 0.08:
				tilt = -9.0
			var col: Color = book_cols[_rng.randi() % book_cols.size()]
			var bm := _flat_mat("book_%d_%d_%d" % [_rng.randi() % 97, row, row_index % 13], col, 0.92)
			var b := _add_box(book_root, "B_%d_%d" % [row, row_index], Vector3(bd, bh, bw), Vector3(0.02, base_y + bh * 0.5, z_cursor + bw * 0.5), bm, Vector3(0, 0, tilt), row > 1)
			b.name = "B_%d_%d" % [row, row_index]
			z_cursor += bw + 0.004
			row_index += 1

	# --- Wire recorder on the shelf (audio recording)
	var rec := Node3D.new()
	rec.name = "WireRecorder"
	rec.position = Vector3(-HALF_W + 0.17, 0.52, -0.27)
	furn.add_child(rec)
	_add_box(rec, "RecBody", Vector3(0.24, 0.11, 0.26), Vector3(0, 0.055, 0), _flat_mat("rec_body", Color(0.11, 0.105, 0.10), 0.7))
	_add_cylinder(rec, "SpoolL", 0.045, 0.045, 0.02, Vector3(0.055, 0.125, 0.02), _flat_mat("spool", Color(0.34, 0.27, 0.16), 0.6), Vector3(0, 0, 0), 12)
	_add_cylinder(rec, "SpoolR", 0.045, 0.045, 0.02, Vector3(-0.055, 0.125, -0.03), _flat_mat("spool", Color(0.34, 0.27, 0.16), 0.6), Vector3(0, 0, 0), 12)
	_add_cylinder(rec, "Knob", 0.02, 0.02, 0.03, Vector3(0.09, 0.125, -0.1), _flat_mat("knob", Color(0.62, 0.50, 0.26), 0.35), Vector3.ZERO, 10)
	_add_box(rec, "Grille", Vector3(0.14, 0.05, 0.02), Vector3(-0.02, 0.055, 0.135), _flat_mat("rec_grille", Color(0.18, 0.16, 0.14), 0.95), Vector3.ZERO, false)


# =============================================================================
# Wall decor: clock, framed portrait (site of the environmental change)
# =============================================================================

func _build_wall_decor() -> void:
	var decor := Node3D.new()
	decor.name = "WallDecor"
	add_child(decor)

	# --- Antique wall clock on the east wall (stops at 3:17)
	var clock := Node3D.new()
	clock.name = "WallClock"
	clock.position = Vector3(HALF_W - 0.06, 1.95, -0.72)
	clock.rotation_degrees = Vector3(0, -90, 0)  # local +Z points into the room (-X)
	decor.add_child(clock)
	var rim_m := _flat_mat("clock_rim", Color(0.24, 0.15, 0.09), 0.7)
	_add_cylinder(clock, "Rim", 0.24, 0.24, 0.07, Vector3(0, 0, 0.0), rim_m, Vector3(90, 0, 0), 20)
	# face: quad with the generated clock texture (alpha cut-out round dial)
	var face_mat := StandardMaterial3D.new()
	face_mat.albedo_texture = _tex("res://assets/textures/clock_face.png")
	face_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	face_mat.alpha_scissor_threshold = 0.5
	face_mat.roughness = 0.65
	face_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_add_quad(clock, "Face", Vector2(0.46, 0.46), Vector3(0, 0, 0.048), face_mat)
	_add_box(clock, "CaseBottom", Vector3(0.17, 0.24, 0.06), Vector3(0, -0.33, 0.0), rim_m, Vector3.ZERO, false)
	_add_cylinder(clock, "Pendulum", 0.035, 0.035, 0.012, Vector3(0, -0.34, 0.035), _flat_mat("pendulum", Color(0.55, 0.45, 0.22), 0.35), Vector3(90, 0, 0), 12)
	var clock_i := FlavorInteractable.new()
	clock_i.name = "ClockInteractable"
	clock_i.position = Vector3(HALF_W - 0.2, 1.95, -0.72)
	clock_i.action_label = "Inspect"
	clock_i.prompt_text = "Examine the wall clock"
	clock_i.text = "The clock has stopped at 3:17. The glass is filmed with dust but the hands are clean — as if they were set there, and not by age. It makes no sound."
	clock_i.sound_file = "clock_tick.wav"
	decor.add_child(clock_i)
	_attach_area(clock_i, Vector3(0.22, 0.75, 0.7))

	# --- Framed family portrait on the east wall (env change site)
	portrait = PortraitInteractable.new()
	portrait.name = "FramedPortrait"
	portrait.position = Vector3(HALF_W - 0.07, 1.66, 0.42)
	portrait.rotation_degrees = Vector3(0, -90, 0)
	portrait.prompt_text = "Examine the framed portrait"
	portrait.action_label = "Inspect"
	portrait.text = "A family portrait in a heavy gilt frame: Edwin Blackwood seated in the centre, his wife Margaret and daughter Eleanor behind him — and a housekeeper in a grey uniform with a white collar, standing by an open doorway. Four people. They are not looking at the camera. They are looking at the door."
	portrait.alt_text = "Three people in the frame now: Edwin, Margaret, Eleanor. The housekeeper is gone — not painted out, not torn away. The doorway behind them stands open on an empty hall, and the glass over the picture has fogged from the inside."
	portrait.alt_flag = "environment_changed"
	portrait.change_evidence_id = "ev_family_absent"
	decor.add_child(portrait)
	_add_box(portrait, "FrameTop", Vector3(0.86, 0.06, 0.08), Vector3(0, 0.60, 0), _flat_mat("frame_gold", Color(0.32, 0.24, 0.12), 0.45))
	_add_box(portrait, "FrameBottom", Vector3(0.86, 0.06, 0.08), Vector3(0, -0.60, 0), _flat_mat("frame_gold", Color(0.32, 0.24, 0.12), 0.45))
	_add_box(portrait, "FrameLeft", Vector3(0.06, 1.26, 0.08), Vector3(-0.40, 0, 0), _flat_mat("frame_gold", Color(0.32, 0.24, 0.12), 0.45))
	_add_box(portrait, "FrameRight", Vector3(0.06, 1.26, 0.08), Vector3(0.40, 0, 0), _flat_mat("frame_gold", Color(0.32, 0.24, 0.12), 0.45))
	_add_box(portrait, "Mat", Vector3(0.74, 1.14, 0.03), Vector3(0, 0, 0.01), _flat_mat("frame_mat", Color(0.10, 0.09, 0.085), 0.95), Vector3.ZERO, false)
	# Picture quad (the texture is swapped by the environmental change)
	var pic_mat := StandardMaterial3D.new()
	pic_mat.albedo_texture = _tex("res://assets/photographs/photo_family_before.jpg")
	pic_mat.roughness = 0.7
	pic_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_add_quad(portrait, "Picture", Vector2(0.68, 1.08), Vector3(0, 0, 0.03), pic_mat)
	# interaction area in front of the portrait (local +Z points into the room)
	_attach_area(portrait, Vector3(0.95, 1.35, 0.25), Vector3(0, 0, 0.14))

	# --- A second, smaller dead window on the west wall replaced by: coat hooks & a mirror frame
	var mirror := Node3D.new()
	mirror.name = "DarkMirror"
	mirror.position = Vector3(-HALF_W + 0.03, 1.7, 1.55)
	mirror.rotation_degrees = Vector3(0, 90, 0)
	decor.add_child(mirror)
	_add_box(mirror, "MirrorFrame", Vector3(0.52, 0.8, 0.04), Vector3(0, 0, 0), _flat_mat("frame_gold", Color(0.32, 0.24, 0.12), 0.45))
	var mirror_mat := StandardMaterial3D.new()
	mirror_mat.albedo_color = Color(0.09, 0.10, 0.115)
	mirror_mat.roughness = 0.08
	mirror_mat.metallic = 0.6
	_add_quad(mirror, "MirrorGlass", Vector2(0.42, 0.7), Vector3(0, 0, 0.025), mirror_mat)


# =============================================================================
# Desk items (documents + archive print)
# =============================================================================

func _build_desk_items() -> void:
	var items := Node3D.new()
	items.name = "DeskItems"
	add_child(items)
	var paper_white := _flat_mat("paper_white", Color(0.80, 0.77, 0.68), 0.95)
	var paper_grey := _flat_mat("paper_grey", Color(0.70, 0.68, 0.60), 0.95)
	var photo_mat := _photo_material("res://assets/photographs/photo_study_1974.jpg")

	# Scattered documents (non-interactive set dressing)
	_add_box(items, "DocA", Vector3(0.21, 0.008, 0.29), Vector3(-0.12, 0.782, -2.78), paper_white, Vector3(0, 18, 0), false)
	_add_box(items, "DocB", Vector3(0.21, 0.008, 0.29), Vector3(-0.06, 0.79, -2.98), paper_grey, Vector3(0, -12, 0), false)
	_add_box(items, "DocC", Vector3(0.21, 0.008, 0.29), Vector3(-0.18, 0.782, -3.16), paper_white, Vector3(0, 34, 0), false)

	# The archive print (photo_study_1974)
	var archive := Node3D.new()
	archive.name = "ArchivePrint"
	archive.position = Vector3(-0.58, 0.785, -2.86)
	archive.rotation_degrees = Vector3(0, 12, 0)
	items.add_child(archive)
	_add_box(archive, "ArchiveBacking", Vector3(0.30, 0.008, 0.235), Vector3(0, 0, 0), _flat_mat("photo_border", Color(0.72, 0.69, 0.60), 0.95), Vector3.ZERO, false)
	_add_quad(archive, "ArchiveImage", Vector2(0.27, 0.20), Vector3(0, 0.006, 0), photo_mat, Vector3(-90, 0, 0))
	var archive_i := ReadableInteractable.new()
	archive_i.name = "ArchivePrintPickup"
	archive_i.kind = "photo"
	archive_i.data_id = "photo_study_1974"
	archive_i.action_label = "Take"
	archive_i.prompt_text = "Take the archive print"
	archive_i.sound_file = "pickup_paper.wav"
	archive_i.hide_on_take = true
	archive_i.surface_evidence_id = "ev_archive_print"
	archive_i.position = Vector3(0, 0.03, 0)
	archive.add_child(archive_i)
	_attach_area(archive_i, Vector3(0.36, 0.14, 0.36))

	# The unsigned letter (doc_letter)
	var letter := Node3D.new()
	letter.name = "LetterOnDesk"
	letter.position = Vector3(0.48, 0.784, -2.78)
	letter.rotation_degrees = Vector3(0, -20, 0)
	items.add_child(letter)
	_add_box(letter, "LetterPaper", Vector3(0.21, 0.006, 0.29), Vector3(0, 0, 0), paper_white, Vector3.ZERO, false)
	_add_box(letter, "LetterFold", Vector3(0.21, 0.004, 0.02), Vector3(0, 0.005, 0), _flat_mat("paper_fold", Color(0.55, 0.53, 0.47), 0.95), Vector3.ZERO, false)
	var letter_i := ReadableInteractable.new()
	letter_i.name = "LetterPickup"
	letter_i.kind = "document"
	letter_i.data_id = "doc_letter"
	letter_i.action_label = "Read"
	letter_i.prompt_text = "Read the unsigned letter"
	letter_i.sound_file = "pickup_paper.wav"
	letter_i.position = Vector3(0, 0.03, 0)
	letter.add_child(letter_i)
	_attach_area(letter_i, Vector3(0.32, 0.16, 0.42))


func _photo_material(tex_path: String) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = _tex(tex_path)
	m.roughness = 0.75
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	return m


# =============================================================================
# Bookshelf items: ledger, coroner's slip, recorder pickup
# =============================================================================

func _build_shelf_items() -> void:
	var items := Node3D.new()
	items.name = "ShelfItems"
	add_child(items)
	var sx := -HALF_W + 0.17
	# Ledger on the 3rd shelf (row 2), in the gap around local z 0.10..0.58
	var ledger := Node3D.new()
	ledger.name = "Ledger"
	ledger.position = Vector3(sx + 0.02, 0.965, 0.44)
	items.add_child(ledger)
	_add_box(ledger, "Cover", Vector3(0.24, 0.05, 0.32), Vector3(0, 0.025, 0), _flat_mat("ledger_cover", Color(0.26, 0.20, 0.13), 0.85))
	_add_box(ledger, "Pages", Vector3(0.225, 0.035, 0.30), Vector3(0, 0.028, 0), _flat_mat("ledger_pages", Color(0.76, 0.73, 0.64), 0.95), Vector3.ZERO, false)
	var ledger_i := ReadableInteractable.new()
	ledger_i.name = "LedgerPickup"
	ledger_i.kind = "document"
	ledger_i.data_id = "doc_ledger"
	ledger_i.action_label = "Read"
	ledger_i.prompt_text = "Read the surveyor's ledger"
	ledger_i.sound_file = "pickup_paper.wav"
	ledger.add_child(ledger_i)
	_attach_area(ledger_i, Vector3(0.36, 0.36, 0.46), Vector3(0.42, 0.05, 0))

	# Coroner's slip on the 4th shelf (row 3), in the gap around local z 0.44..0.82
	var slip := Node3D.new()
	slip.name = "CoronerSlip"
	slip.position = Vector3(sx + 0.04, 1.405, 0.73)
	slip.rotation_degrees = Vector3(0, 8, 0)
	items.add_child(slip)
	_add_box(slip, "SlipPaper", Vector3(0.15, 0.006, 0.21), Vector3(0, 0.01, 0), _flat_mat("slip_paper", Color(0.74, 0.72, 0.64), 0.95), Vector3.ZERO, false)
	var slip_i := ReadableInteractable.new()
	slip_i.name = "SlipPickup"
	slip_i.kind = "document"
	slip_i.data_id = "doc_missing"
	slip_i.action_label = "Read"
	slip_i.prompt_text = "Read the coroner's slip"
	slip_i.sound_file = "pickup_paper.wav"
	slip.add_child(slip_i)
	_attach_area(slip_i, Vector3(0.36, 0.4, 0.44), Vector3(0.42, 0.04, 0))

	# Recorder pickup (audio recording) on the 2nd shelf (row 1)
	var rec_i := ReadableInteractable.new()
	rec_i.name = "RecorderPickup"
	rec_i.kind = "recording"
	rec_i.data_id = "rec_reel4"
	rec_i.action_label = "Listen"
	rec_i.prompt_text = "Play the wire recording"
	rec_i.position = Vector3(sx + 0.42, 0.68, -0.27)
	rec_i.sound_file = "paper_rattle.wav"
	items.add_child(rec_i)
	_attach_area(rec_i, Vector3(0.36, 0.3, 0.46))

	# Bookshelf flavour interactable (shelf frame)
	var shelf_i := FlavorInteractable.new()
	shelf_i.name = "ShelfInteractable"
	shelf_i.position = Vector3(-HALF_W + 0.42, 1.2, -0.72)
	shelf_i.action_label = "Inspect"
	shelf_i.prompt_text = "Examine the bookshelf"
	shelf_i.text = "Inventory ledgers, bound surveys, a shelf of identical almanacs for years that never happened. One book has been pulled half out and left that way."
	shelf_i.sound_file = "paper_rattle.wav"
	items.add_child(shelf_i)
	_attach_area(shelf_i, Vector3(0.12, 1.0, 0.42))


# =============================================================================
# Loose finds: corridor photo under the window sill, extra flavour
# =============================================================================

func _build_loose_finds() -> void:
	var finds := Node3D.new()
	finds.name = "LooseFinds"
	add_child(finds)
	# Corridor photograph taped beneath the window ledge
	var photo := Node3D.new()
	photo.name = "CorridorPhoto"
	photo.position = Vector3(-0.42, 0.86, -HALF_D + 0.02)
	photo.rotation_degrees = Vector3(-8, 2, 0)
	finds.add_child(photo)
	_add_quad(photo, "PhotoImage", Vector2(0.28, 0.21), Vector3(0, 0, 0), _photo_material("res://assets/photographs/photo_family_before.jpg"))
	_add_box(photo, "TapeTop", Vector3(0.09, 0.035, 0.004), Vector3(0, 0.105, 0.004), _flat_mat("tape", Color(0.74, 0.7, 0.52), 0.9), Vector3.ZERO, false)
	var photo_i := ReadableInteractable.new()
	photo_i.name = "CorridorPhotoPickup"
	photo_i.kind = "photo"
	photo_i.data_id = "photo_family_before"
	photo_i.action_label = "Take"
	photo_i.prompt_text = "Take the photograph taped under the ledge"
	photo_i.sound_file = "pickup_paper.wav"
	photo_i.hide_on_take = true
	photo_i.surface_evidence_id = "ev_hallway_photo"
	photo_i.position = Vector3(0, 0, 0.03)
	photo.add_child(photo_i)
	_attach_area(photo_i, Vector3(0.36, 0.3, 0.14))

	# Mirror flavour (unsettling, no jumpscare)
	var mirror_i := FlavorInteractable.new()
	mirror_i.name = "MirrorInteractable"
	mirror_i.position = Vector3(-HALF_W + 0.16, 1.7, 1.55)
	mirror_i.action_label = "Inspect"
	mirror_i.prompt_text = "Look into the dark mirror"
	mirror_i.text = "The glass is so old it gives nothing back but a grey smear — a doorway, maybe, and the shape of someone standing in it. Then only your own outline."
	mirror_i.sound_file = "ui_click.wav"
	finds.add_child(mirror_i)
	_attach_area(mirror_i, Vector3(0.16, 0.75, 0.5))

	# Door frame hint: a brass plate near the door (tells the player the door matters)
	var plate_i := FlavorInteractable.new()
	plate_i.name = "DoorPlateInteractable"
	plate_i.position = Vector3(0.90, 1.5, HALF_D - 0.06)
	plate_i.action_label = "Inspect"
	plate_i.prompt_text = "Examine the brass plate"
	plate_i.text = "A brass plate is screwed to the wall beside the door, as if the door once had a lock on this side. BRASS FOUNDRY — BLACKWOOD ESTATES. The screws are on the outside."
	plate_i.sound_file = "ui_click.wav"
	finds.add_child(plate_i)
	_attach_area(plate_i, Vector3(0.34, 0.22, 0.14))
	_add_box(finds, "BrassPlate", Vector3(0.26, 0.12, 0.015), Vector3(0.90, 1.5, HALF_D - 0.008), _flat_mat("plate_brass", Color(0.46, 0.37, 0.19), 0.4), Vector3.ZERO, false)


# =============================================================================
# Capture points (controlled photograph capture — see PhotoVariants)
# =============================================================================

func _build_capture_points() -> void:
	var cps := Node3D.new()
	cps.name = "CapturePoints"
	add_child(cps)

	# cp_study: a thick volume in front of the desk/chair, on the sight line from the doorway
	_add_capture_point(cps, "CP_Study", "cp_study", "the study corner",
		Vector3(0, 1.16, -1.55), Vector3(2.5, 1.1, 2.1))
	# cp_window: the window panes themselves
	_add_capture_point(cps, "CP_Window", "cp_window", "the window",
		Vector3(0, 1.8, -HALF_D + 0.28), Vector3(1.15, 1.3, 0.5))
	# cp_portrait: in front of the framed portrait on the east wall
	_add_capture_point(cps, "CP_Portrait", "cp_portrait", "the framed portrait",
		Vector3(HALF_W - 0.32, 1.66, 0.42), Vector3(0.5, 1.2, 0.85))
	# cp_clock: in front of the wall clock
	_add_capture_point(cps, "CP_Clock", "cp_clock", "the wall clock",
		Vector3(HALF_W - 0.32, 1.93, -0.72), Vector3(0.5, 0.6, 0.6))


func _add_capture_point(parent: Node, node_name: String, point_id: String, label: String, pos: Vector3, size: Vector3) -> void:
	var cp := CapturePoint.new()
	cp.name = node_name
	cp.point_id = point_id
	cp.display_name = label
	cp.position = pos
	cp.collision_layer = 8
	cp.collision_mask = 0
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	cs.shape = shape
	cp.add_child(cs)
	parent.add_child(cp)


# =============================================================================
# Lighting
# =============================================================================

func _build_lights() -> void:
	var lights := Node3D.new()
	lights.name = "Lights"
	add_child(lights)
	# Cold overcast daylight coming through the north window, casting soft shadows.
	var sun := DirectionalLight3D.new()
	sun.name = "WindowDaylight"
	sun.rotation_degrees = Vector3(-126, 14, 0)
	sun.light_color = Color(0.72, 0.80, 0.92)
	sun.light_energy = 1.18
	sun.shadow_enabled = true
	sun.shadow_bias = 0.08
	sun.shadow_normal_bias = 1.4
	sun.shadow_blur = 2.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 9.0
	sun.light_angular_distance = 1.6
	sun.shadow_opacity = 0.82
	sun.light_specular = 0.2
	lights.add_child(sun)

	# Warm pool from the green reading lamp (no shadows).
	var lamp := OmniLight3D.new()
	lamp.name = "DeskLampLight"
	lamp.position = Vector3(0.52, 1.12, -2.98)
	lamp.light_color = Color(1.0, 0.78, 0.52)
	lamp.light_energy = 1.35
	lamp.omni_range = 5.2
	lamp.omni_attenuation = 1.4
	lamp.shadow_enabled = false
	lamp.light_specular = 0.3
	lights.add_child(lamp)

	# Dim cold fill from the room centre so nothing is pitch black.
	var fill := OmniLight3D.new()
	fill.name = "RoomFill"
	fill.position = Vector3(0.0, 2.45, 0.9)
	fill.light_color = Color(0.66, 0.70, 0.80)
	fill.light_energy = 0.42
	fill.omni_range = 9.5
	fill.omni_attenuation = 1.1
	fill.shadow_enabled = false
	fill.light_specular = 0.0
	lights.add_child(fill)

	# Corridor: a faint, colder light beyond the door.
	var corr := OmniLight3D.new()
	corr.name = "CorridorLight"
	corr.position = Vector3(0.0, 2.2, HALF_D + 1.6)
	corr.light_color = Color(0.58, 0.68, 0.86)
	corr.light_energy = 0.55
	corr.omni_range = 5.4
	corr.omni_attenuation = 1.3
	corr.shadow_enabled = false
	lights.add_child(corr)


func _build_environment() -> void:
	var we := WorldEnvironment.new()
	we.name = "WorldEnvironment"
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.012, 0.014, 0.02)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.40, 0.43, 0.52)
	env.ambient_light_energy = 0.42
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.05
	env.tonemap_white = 1.15
	env.adjustment_enabled = true
	env.adjustment_saturation = 0.86
	env.adjustment_contrast = 1.04
	env.fog_enabled = true
	env.fog_light_color = Color(0.22, 0.24, 0.28)
	env.fog_density = 0.006
	env.fog_sky_affect = 0.0
	we.environment = env
	add_child(we)


func _build_dust() -> void:
	# Cheap dust motes: one MultiMesh of 40 tiny unshaded quads drifting in the window light.
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var q := QuadMesh.new()
	q.size = Vector2(0.018, 0.018)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_texture = _tex("res://assets/textures/dust_mote.png")
	mat.albedo_color = Color(0.92, 0.88, 0.80, 0.55)
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.billboard_keep_scale = true
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	mat.disable_receive_shadows = true
	q.material = mat
	mm.mesh = q
	mm.instance_count = 46
	for i in mm.instance_count:
		var px := -1.0 + _rng.randf() * 2.0
		var py := 0.7 + _rng.randf() * 1.8
		var pz := -3.1 + _rng.randf() * 2.4
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(px, py, pz)))
	var mmi := MultiMeshInstance3D.new()
	mmi.name = "DustMotes"
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.extra_cull_margin = 8.0
	add_child(mmi)
	var dust_script := preload("res://scripts/environment/dust_motes.gd")
	mmi.set_script(dust_script)
