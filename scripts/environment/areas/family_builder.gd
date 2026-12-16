extends RefCounted
## AREA D — THE FAMILY ROOM (x -3.0 .. 1.2, z -4.4 .. -0.9).
## Story objects:
##   E005  FAMILY PORTRAIT — FOUR FIGURES   (left-hand frame, north wall)
##   E006  FAMILY PORTRAIT — THREE FIGURES  (right-hand frame, north wall)
##   E007  NOTE BEHIND THE PORTRAIT         (revealed once the left frame is examined)
##   puzzle_portraits: comparing the two portraits surfaces the contradiction C2
## The room records the contradiction; it never resolves it.

const X0 := -3.0
const X1 := 1.2
const Z0 := -4.4
const Z1 := -0.9
const H := 3.0
const T := 0.16
# Doorway in the south wall (shared with the hall)
const DOOR_X0 := -1.90
const DOOR_X1 := -0.90
const DOOR_H := 2.12


func build(w: HouseWorld) -> void:
	var kit: WorldKit = w.kit
	var root := Node3D.new()
	root.name = "Area_FamilyRoom"
	w.add_child(root)

	_build_walls(w, kit, root)
	_build_portraits(w, kit, root)
	_build_furniture(w, kit, root)
	_build_lights(w, kit, root)


func _build_walls(w: HouseWorld, kit: WorldKit, root: Node3D) -> void:
	# South wall (z = Z1), shared with the hall: doorway.
	kit.wall_x(root, "FamSouth", Z1 + T * 0.5, X0 - T, X1 + T, H, T, Color(0.66, 0.65, 0.60),
		[{"a": DOOR_X0, "b": DOOR_X1, "y0": 0.0, "y1": DOOR_H}], true)
	# North wall (z = Z0): the portrait wall.
	kit.wall_x(root, "FamNorth", Z0 - T * 0.5, X0 - T, X1 + T, H, T, Color(0.64, 0.63, 0.58))
	# West wall (x = X0): shared with Room 17, solid.
	kit.wall_z(root, "FamWest", X0 - T * 0.5, Z0 - T, Z1, H, T, Color(0.60, 0.60, 0.56))
	# East wall (x = X1): exterior, one sash window.
	kit.wall_z(root, "FamEast", X1 + T * 0.5, Z0 - T, Z1 + T, H, T, Color(0.64, 0.63, 0.59),
		[{"a": -3.20, "b": -2.10, "y0": 1.00, "y1": 2.45}])

	# Casing on the hall side of the doorway is in the hall builder; add inside trim here.
	var casing := kit.flat("casing", Color(0.15, 0.115, 0.085), 0.85)
	kit.box(root, "FamCasingInL", Vector3(0.09, DOOR_H + 0.06, 0.16), Vector3(DOOR_X0 - 0.045, (DOOR_H + 0.06) * 0.5, Z1 - T), casing)
	kit.box(root, "FamCasingInR", Vector3(0.09, DOOR_H + 0.06, 0.16), Vector3(DOOR_X1 + 0.045, (DOOR_H + 0.06) * 0.5, Z1 - T), casing)
	kit.box(root, "FamCasingInT", Vector3(DOOR_X1 - DOOR_X0 + 0.18, 0.10, 0.16), Vector3((DOOR_X0 + DOOR_X1) * 0.5, DOOR_H + 0.08, Z1 - T), casing)

	# Skirting + picture rail (the portraits hang at the rail line).
	var skirt := kit.flat("skirting", Color(0.22, 0.18, 0.14), 0.85)
	kit.box(root, "SkirtN", Vector3(X1 - X0, 0.14, 0.028), Vector3((X0 + X1) * 0.5, 0.07, Z0 + 0.014), skirt, Vector3.ZERO, false)
	kit.box(root, "SkirtW", Vector3(0.028, 0.14, Z1 - Z0), Vector3(X0 + 0.014, 0.07, (Z0 + Z1) * 0.5), skirt, Vector3.ZERO, false)
	kit.box(root, "SkirtE", Vector3(0.028, 0.14, Z1 - Z0), Vector3(X1 - 0.014, 0.07, (Z0 + Z1) * 0.5), skirt, Vector3.ZERO, false)

	# Rug in the middle of the room.
	var rug := kit.mat("rug", "res://assets/textures/rug.jpg", Vector2(1.4, 1.1), Color(0.74, 0.70, 0.66))
	kit.box(root, "FamilyRug", Vector3(2.4, 0.012, 1.8), Vector3(-0.9, 0.008, -2.7), rug, Vector3.ZERO, false)

	# East window: frame, mullions, exterior, glass, sill.
	var win := Node3D.new()
	win.name = "FamWindow"
	root.add_child(win)
	var frame_mat := kit.flat("win_frame", Color(0.16, 0.13, 0.10), 0.8)
	var wz0 := -3.20
	var wz1 := -2.10
	var wy0 := 1.00
	var wy1 := 2.45
	var wzc := (wz0 + wz1) * 0.5
	var wyc := (wy0 + wy1) * 0.5
	kit.box(win, "FrameA", Vector3(0.13, wy1 - wy0, 0.07), Vector3(X1 - 0.02, wyc, wz0 + 0.035), frame_mat)
	kit.box(win, "FrameB", Vector3(0.13, wy1 - wy0, 0.07), Vector3(X1 - 0.02, wyc, wz1 - 0.035), frame_mat)
	kit.box(win, "FrameT", Vector3(0.13, 0.07, wz1 - wz0), Vector3(X1 - 0.02, wy1 - 0.035, wzc), frame_mat)
	kit.box(win, "FrameBtm", Vector3(0.24, 0.08, wz1 - wz0 + 0.2), Vector3(X1, wy0 - 0.02, wzc), frame_mat)
	kit.box(win, "MullionV", Vector3(0.05, wy1 - wy0 - 0.1, 0.035), Vector3(X1 - 0.02, wyc, wzc), frame_mat, Vector3.ZERO, false)
	kit.box(win, "MullionH", Vector3(0.05, 0.035, wz1 - wz0 - 0.1), Vector3(X1 - 0.02, wyc, wzc), frame_mat, Vector3.ZERO, false)
	var ext_mat := kit.mat("exterior", "res://assets/textures/exterior_dusk.jpg", Vector2(1, 1), Color(1, 1, 1), 1.0, true)
	kit.quad(win, "Exterior", Vector2(5.0, 3.4), Vector3(X1 + 1.15, wyc + 0.05, wzc), ext_mat, Vector3(0, -90, 0))
	var glass := StandardMaterial3D.new()
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.albedo_color = Color(0.72, 0.78, 0.84, 0.10)
	glass.roughness = 0.1
	kit.quad(win, "Glass", Vector2(wz1 - wz0 - 0.12, wy1 - wy0 - 0.14), Vector3(X1 - 0.03, wyc, wzc), glass, Vector3(0, -90, 0))
	var curtain := kit.mat("curtain", "res://assets/textures/curtain.jpg", Vector2(1.0, 1.0), Color(0.50, 0.46, 0.44))
	kit.box(win, "CurtainA", Vector3(0.08, wy1 - wy0 + 0.4, 0.46), Vector3(X1 - 0.15, wyc + 0.14, wz0 - 0.22), curtain, Vector3(0, 0, -2.0), false)
	kit.box(win, "CurtainB", Vector3(0.08, wy1 - wy0 + 0.4, 0.46), Vector3(X1 - 0.15, wyc + 0.14, wz1 + 0.22), curtain, Vector3(0, 0, 2.0), false)


func _build_portraits(w: HouseWorld, kit: WorldKit, root: Node3D) -> void:
	# Two large framed portraits on the north wall, side by side, at eye height.
	var frame_col := kit.flat("frame_dark", Color(0.13, 0.10, 0.08), 0.8)
	var frame_gold := kit.flat("frame_gilt", Color(0.34, 0.27, 0.14), 0.6)
	# --- Left: FOUR FIGURES (E005) ------------------------------------------
	var before := Node3D.new()
	before.name = "PortraitFour"
	before.position = Vector3(-1.72, 1.62, Z0 + 0.05)
	root.add_child(before)
	kit.box(before, "Frame", Vector3(0.98, 1.26, 0.05), Vector3(0, 0, 0), frame_col)
	kit.box(before, "GiltLine", Vector3(1.02, 1.30, 0.02), Vector3(0, 0, -0.012), frame_gold, Vector3.ZERO, false)
	kit.box(before, "Mount", Vector3(0.86, 1.14, 0.02), Vector3(0, 0, 0.028), kit.flat("mount_cream", Color(0.72, 0.68, 0.58), 0.95), Vector3.ZERO, false)
	kit.quad(before, "Picture", Vector2(0.74, 0.94), Vector3(0, 0, 0.041), kit.photo_mat("res://assets/photographs/photo_family_before.jpg", 1.0))
	# The folded note tucked behind the frame's lower corner — hidden until examined.
	var note := Node3D.new()
	note.name = "PortraitNote"
	note.position = Vector3(0.44, -0.52, 0.075)
	note.rotation_degrees = Vector3(0, 0, -14)
	before.add_child(note)
	kit.box(note, "FoldedPaper", Vector3(0.13, 0.085, 0.006), Vector3(0, 0, 0), kit.flat("note_paper", Color(0.74, 0.72, 0.62), 0.95), Vector3.ZERO, false)
	kit.box(note, "Tape", Vector3(0.04, 0.02, 0.008), Vector3(-0.05, 0.045, 0.002), kit.flat("tape", Color(0.74, 0.70, 0.52), 0.9), Vector3.ZERO, false)
	var note_i := ReadableInteractable.new()
	note_i.name = "PortraitNotePickup"
	note_i.kind = "document"
	note_i.data_id = "doc_portrait_note"
	note_i.action_label = "Read"
	note_i.prompt_text = "Take the folded note from behind the frame"
	note_i.sound_file = "pickup_paper.wav"
	note_i.position = Vector3(0, 0, 0.03)
	note_i.visible = false
	note_i.enabled = false
	note.add_child(note_i)
	kit.attach_area(note_i, Vector3(0.34, 0.26, 0.2))
	for c in note_i.get_children():
		if c is CollisionShape3D:
			(c as CollisionShape3D).disabled = true
	note.visible = false
	w.portrait_note = note_i

	# The portrait frame is one big interactable (flavour).
	var before_i := FlavorInteractable.new()
	before_i.name = "PortraitFourInteractable"
	before_i.position = Vector3(0, 0, 0.12)
	before_i.action_label = "Inspect"
	before_i.prompt_text = "Examine the left-hand family portrait"
	before_i.text = "Edwin Blackwood seated in the centre. At his right, his wife Margaret; at his left, their daughter Evelyn. And at the far right, standing in the open doorway in a grey uniform with a white collar, a housekeeper. Four people sat for this portrait."
	before_i.evidence_id = "ev_portrait_four"
	before_i.photo_id = "photo_family_before"
	before_i.on_inspect_flag = "portrait_inspected"
	before_i.sound_file = "ui_click.wav"
	before.add_child(before_i)
	# The portrait's target box covers the picture itself, leaving the lower-right
	# corner (where the folded note is tucked) free to be targeted separately.
	kit.attach_area(before_i, Vector3(0.92, 1.02, 0.16), Vector3(0, 0.20, 0))

	# --- Right: THREE FIGURES (E006) ----------------------------------------
	var after := Node3D.new()
	after.name = "PortraitThree"
	after.position = Vector3(-0.12, 1.62, Z0 + 0.05)
	root.add_child(after)
	kit.box(after, "Frame", Vector3(0.98, 1.26, 0.05), Vector3(0, 0, 0), frame_col)
	kit.box(after, "GiltLine", Vector3(1.02, 1.30, 0.02), Vector3(0, 0, -0.012), frame_gold, Vector3.ZERO, false)
	kit.box(after, "Mount", Vector3(0.86, 1.14, 0.02), Vector3(0, 0, 0.028), kit.flat("mount_cream", Color(0.72, 0.68, 0.58), 0.95), Vector3.ZERO, false)
	kit.quad(after, "Picture", Vector2(0.74, 0.94), Vector3(0, 0, 0.041), kit.photo_mat("res://assets/photographs/photo_family_after.jpg", 1.0))
	var after_i := FlavorInteractable.new()
	after_i.name = "PortraitThreeInteractable"
	after_i.position = Vector3(0, 0, 0.12)
	after_i.action_label = "Inspect"
	after_i.prompt_text = "Examine the right-hand family portrait"
	after_i.text = "The same man, the same two women, the same bookcase and curtains — and the doorway at the right, empty. The housekeeper is not in this frame. No one has been painted out of it; there is simply no one standing there."
	after_i.evidence_id = "ev_portrait_three"
	after_i.photo_id = "photo_family_after"
	after_i.sound_file = "ui_click.wav"
	after.add_child(after_i)
	kit.attach_area(after_i, Vector3(0.92, 1.2, 0.16))


func _build_furniture(w: HouseWorld, kit: WorldKit, root: Node3D) -> void:
	# Heavy sideboard under the portraits.
	var side := Node3D.new()
	side.name = "Sideboard"
	root.add_child(side)
	var wood := kit.mat("side_wood", "res://assets/textures/wood_dark.jpg", Vector2(1.6, 0.5), Color(0.58, 0.46, 0.36))
	kit.box(side, "Top", Vector3(2.2, 0.06, 0.5), Vector3(-0.92, 0.86, Z0 + 0.30), wood)
	kit.box(side, "Body", Vector3(2.1, 0.72, 0.44), Vector3(-0.92, 0.47, Z0 + 0.30), wood)
	kit.box(side, "DoorL", Vector3(0.62, 0.58, 0.03), Vector3(-1.48, 0.48, Z0 + 0.535), kit.flat("side_panel", Color(0.14, 0.11, 0.08), 0.85), Vector3.ZERO, false)
	kit.box(side, "DoorR", Vector3(0.62, 0.58, 0.03), Vector3(-0.36, 0.48, Z0 + 0.535), kit.flat("side_panel", Color(0.14, 0.11, 0.08), 0.85), Vector3.ZERO, false)
	kit.cyl(side, "PullL", 0.016, 0.016, 0.04, Vector3(-1.22, 0.48, Z0 + 0.56), kit.flat("brass", Color(0.55, 0.45, 0.24), 0.4), Vector3(90, 0, 0), 8, false)
	kit.cyl(side, "PullR", 0.016, 0.016, 0.04, Vector3(-0.62, 0.48, Z0 + 0.56), kit.flat("brass", Color(0.55, 0.45, 0.24), 0.4), Vector3(90, 0, 0), 8, false)
	kit.static_box(side, "SideboardCol", Vector3(2.22, 0.9, 0.52), Vector3(-0.92, 0.45, Z0 + 0.30))

	# Mantle clock + two candlesticks + a framed miniature on the sideboard.
	kit.cyl(side, "CandleL", 0.018, 0.022, 0.16, Vector3(-1.78, 0.97, Z0 + 0.30), kit.flat("candle", Color(0.78, 0.74, 0.60), 0.9), Vector3.ZERO, 8, false)
	kit.cyl(side, "CandleR", 0.018, 0.022, 0.12, Vector3(-0.08, 0.95, Z0 + 0.30), kit.flat("candle", Color(0.78, 0.74, 0.60), 0.9), Vector3.ZERO, 8, false)
	kit.box(side, "ClockBody", Vector3(0.20, 0.26, 0.10), Vector3(-0.92, 1.02, Z0 + 0.30), kit.mat("clock_wood", "res://assets/textures/wood_dark.jpg", Vector2(0.3, 0.4), Color(0.42, 0.30, 0.20)))
	kit.cyl(side, "ClockFace", 0.075, 0.075, 0.012, Vector3(-0.92, 1.04, Z0 + 0.354), kit.photo_mat("res://assets/textures/clock_face.png", 0.9), Vector3(90, 0, 0), 16, false)

	# Armchair by the window, angled into the room.
	var chair := Node3D.new()
	chair.name = "Armchair"
	chair.position = Vector3(0.42, 0.0, -2.55)
	chair.rotation_degrees = Vector3(0, -52, 0)
	root.add_child(chair)
	var cloth := kit.flat("chair_cloth", Color(0.24, 0.19, 0.16), 0.95)
	var leg_wood := kit.mat("leg_wood", "res://assets/textures/wood_dark.jpg", Vector2(0.3, 0.3), Color(0.36, 0.28, 0.22))
	kit.box(chair, "Seat", Vector3(0.62, 0.16, 0.60), Vector3(0, 0.42, 0), cloth)
	kit.box(chair, "Back", Vector3(0.62, 0.62, 0.14), Vector3(0, 0.78, -0.26), cloth)
	kit.box(chair, "ArmL", Vector3(0.12, 0.30, 0.58), Vector3(-0.31, 0.60, 0), cloth)
	kit.box(chair, "ArmR", Vector3(0.12, 0.30, 0.58), Vector3(0.31, 0.60, 0), cloth)
	for lx in [-0.26, 0.26]:
		for lz in [-0.24, 0.24]:
			kit.box(chair, "Leg_%d_%d" % [int(lx * 100), int(lz * 100)], Vector3(0.05, 0.34, 0.05), Vector3(lx, 0.17, lz), leg_wood, Vector3.ZERO, false)
	kit.static_box(chair, "ArmchairCol", Vector3(0.68, 1.0, 0.68), Vector3(0, 0.5, 0), Vector3(0, -52, 0))
	w.make_flavor(chair, "ArmchairInteractable", "Inspect", "Examine the armchair",
		"An armchair drawn up to face the portraits, as if someone sat here to look at them. The seat is worn in the shape of a small person. One cushion still holds the hollow of a hand.",
		Vector3(0.08, 0.70, 0.47), Vector3(0.42, 0.90, 0.42), {"sound": "ui_click.wav"})

	# Small round side table with a family register (flavour + lore).
	var st := Node3D.new()
	st.name = "FamilySideTable"
	st.position = Vector3(-2.35, 0.0, -3.35)
	root.add_child(st)
	var st_wood := kit.mat("st_wood", "res://assets/textures/wood_dark.jpg", Vector2(0.6, 0.3), Color(0.50, 0.40, 0.32))
	kit.cyl(st, "Top", 0.30, 0.30, 0.04, Vector3(0, 0.70, 0), st_wood, Vector3.ZERO, 14)
	kit.cyl(st, "Stem", 0.035, 0.05, 0.66, Vector3(0, 0.35, 0), st_wood, Vector3.ZERO, 8)
	kit.cyl(st, "Foot", 0.20, 0.22, 0.04, Vector3(0, 0.02, 0), st_wood, Vector3.ZERO, 12, false)
	kit.box(st, "Register", Vector3(0.24, 0.04, 0.32), Vector3(0.02, 0.74, 0), kit.flat("register_cover", Color(0.26, 0.18, 0.12), 0.85), Vector3(0, 16, 0))
	kit.static_box(st, "SideTableCol", Vector3(0.56, 0.74, 0.56), Vector3(0, 0.37, 0))
	w.make_flavor(st, "RegisterInteractable", "Inspect", "Examine the household register",
		"The household book lies open on the table. Edwin Blackwood, Margaret Blackwood, Eleanor Evelyn Blackwood. One further line has been ruled out, and the name ruled out with it — only the ink remains, and it is not a name you could read aloud. The page is otherwise empty: no servants are listed.",
		Vector3(0, 0.86, 0.16), Vector3(0.5, 0.34, 0.4), {"sound": "paper_rattle.wav"})

	# Floor lamp in the corner (soft light over the portraits).
	var fl := Node3D.new()
	fl.name = "FloorLamp"
	fl.position = Vector3(-2.62, 0.0, -1.35)
	root.add_child(fl)
	kit.cyl(fl, "Base", 0.16, 0.18, 0.03, Vector3(0, 0.015, 0), kit.flat("iron", Color(0.18, 0.18, 0.19), 0.5), Vector3.ZERO, 12, false)
	kit.cyl(fl, "Pole", 0.015, 0.015, 1.45, Vector3(0, 0.73, 0), kit.flat("brass_dim", Color(0.36, 0.30, 0.18), 0.5), Vector3.ZERO, 8, false)
	kit.cyl(fl, "Shade", 0.12, 0.20, 0.24, Vector3(0, 1.56, 0), kit.flat("lamp_shade", Color(0.56, 0.44, 0.28), 0.85, Color(1.0, 0.72, 0.42), 0.85), Vector3.ZERO, 12, false)
	kit.static_box(fl, "FloorLampCol", Vector3(0.3, 1.6, 0.3), Vector3(0, 0.8, 0))


func _build_lights(w: HouseWorld, kit: WorldKit, root: Node3D) -> void:
	# Warm wash on the portrait wall so both frames read clearly.
	kit.omni(root, "FamPortraitWallLight", Vector3(-0.92, 2.30, -3.55), Color(1.0, 0.82, 0.60), 1.05, 6.0, 1.3)
	# Floor lamp pool.
	kit.omni(root, "FamLampLight", Vector3(-2.45, 1.70, -1.55), Color(1.0, 0.78, 0.54), 0.80, 4.8, 1.4)
	# Cold window light from the east.
	kit.omni(root, "FamWindowLight", Vector3(0.45, 1.85, -2.65), Color(0.64, 0.74, 0.90), 0.58, 5.2, 1.3)
	# Ceiling fill.
	kit.omni(root, "FamFill", Vector3(-1.0, 2.6, -2.3), Color(0.62, 0.64, 0.72), 0.34, 6.0, 1.2)
