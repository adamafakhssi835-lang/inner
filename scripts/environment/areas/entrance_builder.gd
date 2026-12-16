extends RefCounted
## AREA A — THE ENTRANCE (x -9.0 .. -6.6, z -0.9 .. 2.3).
## The player's starting room. Holds the Chapter 01 assignment documents:
##   E001  THE ASSIGNMENT      (letter on the entrance table)
##   E002  SURVEY BLUEPRINT    (propped above the table)
##   A1    THE CONTRACTOR'S MESSAGE (dictaphone cylinder on the table)
## The front door is locked; the way on is through the open arch into the main hall.

const X0 := -9.0
const X1 := -6.6
const Z0 := -0.9
const Z1 := 2.3
const H := 3.0
const T := 0.16


func build(w: HouseWorld) -> void:
	var kit: WorldKit = w.kit
	var root := Node3D.new()
	root.name = "Area_Entrance"
	w.add_child(root)

	_build_shell(w, kit, root)
	_build_front_door(w, kit, root)
	_build_table(w, kit, root)
	_build_dressing(w, kit, root)
	_build_lights(w, kit, root)


func _build_shell(w: HouseWorld, kit: WorldKit, root: Node3D) -> void:
	# South wall (z = Z1) with a narrow sash window at x -8.35..-7.45, y 1.05..2.45.
	kit.wall_x(root, "EntSouth", Z1 + T * 0.5, X0 - T, X1, H, T, Color(0.66, 0.65, 0.60),
		[{"a": -8.35, "b": -7.45, "y0": 1.05, "y1": 2.45}])
	# North wall (z = Z0), solid, with a coat rail hook board later.
	kit.wall_x(root, "EntNorth", Z0 - T * 0.5, X0 - T, X1, H, T, Color(0.60, 0.59, 0.55))
	# West wall (x = X0), solid — front door leaf sits against it.
	kit.wall_z(root, "EntWest", X0 - T * 0.5, Z0 - T, Z1 + T, H, T, Color(0.62, 0.61, 0.57))
	# East wall (x = X1) shared with the main hall: open archway z 0.35..1.65, height 2.45.
	kit.wall_z(root, "EntEast", X1 + T * 0.5, Z0, Z1, H, T, Color(0.64, 0.63, 0.59),
		[{"a": 0.35, "b": 1.65, "y0": 0.0, "y1": 2.45}])

	# Arch casing (dark wood trim around the opening).
	var trim := kit.flat("trim_dark", Color(0.15, 0.115, 0.085), 0.85)
	kit.box(root, "ArchPostL", Vector3(0.10, 2.50, 0.10), Vector3(X1, 1.25, 0.31), trim)
	kit.box(root, "ArchPostR", Vector3(0.10, 2.50, 0.10), Vector3(X1, 1.25, 1.69), trim)
	kit.box(root, "ArchLintel", Vector3(0.10, 0.10, 1.48), Vector3(X1, 2.48, 1.0), trim)

	# Skirting boards.
	var skirt := kit.flat("skirting", Color(0.22, 0.18, 0.14), 0.85)
	kit.box(root, "SkirtN", Vector3(X1 - X0, 0.14, 0.025), Vector3((X0 + X1) * 0.5, 0.07, Z0 + 0.012), skirt, Vector3.ZERO, false)
	kit.box(root, "SkirtW", Vector3(0.025, 0.14, Z1 - Z0), Vector3(X0 + 0.012, 0.07, (Z0 + Z1) * 0.5), skirt, Vector3.ZERO, false)

	# Rug at the entrance.
	var rug := kit.mat("rug", "res://assets/textures/rug.jpg", Vector2(1, 1), Color(0.78, 0.74, 0.70))
	kit.box(root, "EntryRug", Vector3(1.3, 0.012, 1.1), Vector3(-7.75, 0.008, 0.9), rug, Vector3.ZERO, false)

	# South window: frame, mullions, cold exterior, glass.
	var win := Node3D.new()
	win.name = "EntWindow"
	root.add_child(win)
	var frame_mat := kit.flat("win_frame", Color(0.16, 0.13, 0.10), 0.8)
	var wx0 := -8.35
	var wx1 := -7.45
	var wy0 := 1.05
	var wy1 := 2.45
	var wxc := (wx0 + wx1) * 0.5
	var wyc := (wy0 + wy1) * 0.5
	kit.box(win, "FrameL", Vector3(0.07, wy1 - wy0, 0.12), Vector3(wx0 + 0.035, wyc, Z1 + 0.02), frame_mat)
	kit.box(win, "FrameR", Vector3(0.07, wy1 - wy0, 0.12), Vector3(wx1 - 0.035, wyc, Z1 + 0.02), frame_mat)
	kit.box(win, "FrameT", Vector3(wx1 - wx0, 0.07, 0.12), Vector3(wxc, wy1 - 0.035, Z1 + 0.02), frame_mat)
	kit.box(win, "FrameB", Vector3(wx1 - wx0 + 0.18, 0.08, 0.2), Vector3(wxc, wy0 - 0.02, Z1 - 0.02), frame_mat)
	kit.box(win, "MullionV", Vector3(0.035, wy1 - wy0 - 0.1, 0.05), Vector3(wxc, wyc, Z1 + 0.02), frame_mat, Vector3.ZERO, false)
	kit.box(win, "MullionH", Vector3(wx1 - wx0 - 0.1, 0.035, 0.05), Vector3(wxc, wyc, Z1 + 0.02), frame_mat, Vector3.ZERO, false)
	var ext_mat := kit.mat("exterior", "res://assets/textures/exterior_dusk.jpg", Vector2(1, 1), Color(1, 1, 1), 1.0, true)
	kit.quad(win, "ExteriorView", Vector2(4.6, 3.2), Vector3(wxc, wyc + 0.05, Z1 + 1.1), ext_mat, Vector3(0, 180, 0))
	# Window interactable.
	w.make_flavor(win, "EntWindowInteractable", "Look", "Look out of the front window",
		"Rain on the gravel sweep. The iron gate at the end of the drive is chained shut. No car, no lights, no road beyond that anyone would call a road.",
		Vector3(wxc, wyc, Z1 - 0.14), Vector3(0.86, 1.3, 0.24), {"sound": "paper_rattle.wav"})


func _build_front_door(w: HouseWorld, kit: WorldKit, root: Node3D) -> void:
	# The front door, on the west wall: dark, bolted from outside. Never opens this chapter.
	var door := Node3D.new()
	door.name = "FrontDoor"
	door.position = Vector3(X0 + 0.04, 0.0, 0.55)
	root.add_child(door)
	var wood := kit.mat("door_wood", "res://assets/textures/wood_dark.jpg", Vector2(0.7, 1.4), Color(0.66, 0.58, 0.52))
	kit.box(door, "Leaf", Vector3(0.06, 2.15, 1.05), Vector3(0, 1.075, 0), wood)
	var panel := kit.flat("door_panel", Color(0.115, 0.085, 0.06), 0.85)
	for py in [0.56, 1.46]:
		kit.box(door, "Panel%d" % int(py * 100), Vector3(0.02, 0.66, 0.62), Vector3(0.035, py + 0.08, 0), panel, Vector3.ZERO, false)
	var brass := kit.flat("brass", Color(0.55, 0.45, 0.24), 0.4)
	kit.cyl(door, "Knob", 0.035, 0.035, 0.07, Vector3(0.07, 1.02, 0.38), brass, Vector3(0, 0, 90), 10, false)
	kit.box(door, "Bolt", Vector3(0.03, 0.06, 0.30), Vector3(0.05, 1.30, -0.15), kit.flat("iron", Color(0.18, 0.18, 0.19), 0.5))
	# Static blocker so the player can never walk through it.
	kit.static_box(root, "FrontDoorCol", Vector3(0.4, H, Z1 - Z0), Vector3(X0 + 0.05, H * 0.5, (Z0 + Z1) * 0.5))
	w.make_flavor(door, "FrontDoorInteractable", "Try", "Try the front door",
		"Bolted from the outside. A brass plate under the knocker reads BLACKWOOD — 1871. The knocker has been wired flat against the door.",
		Vector3(0.30, 1.15, 0.0), Vector3(0.2, 2.0, 1.0), {"sound": "ui_click.wav"})


func _build_table(w: HouseWorld, kit: WorldKit, root: Node3D) -> void:
	# Narrow console table on the north wall (x -8.35..-7.05, z -0.88..-0.42, top y 0.80).
	var table := Node3D.new()
	table.name = "EntranceTable"
	root.add_child(table)
	var wood := kit.mat("table_wood", "res://assets/textures/wood_dark.jpg", Vector2(1.2, 0.4), Color(0.60, 0.48, 0.38))
	kit.box(table, "Top", Vector3(1.30, 0.05, 0.46), Vector3(-7.70, 0.78, -0.65), wood)
	for px in [-8.27, -7.13]:
		for pz in [-0.82, -0.48]:
			kit.box(table, "Leg_%d_%d" % [int(px * 100), int(pz * 100)], Vector3(0.05, 0.76, 0.05), Vector3(px, 0.38, pz), wood, Vector3.ZERO, false)
	kit.static_box(table, "TableCol", Vector3(1.32, 0.82, 0.48), Vector3(-7.70, 0.41, -0.65))

	# --- E001: THE ASSIGNMENT (letter, cream envelope + sheet) --------------
	var letter := Node3D.new()
	letter.name = "AssignmentLetter"
	letter.position = Vector3(-8.02, 0.812, -0.62)
	letter.rotation_degrees = Vector3(0, 6, 0)
	table.add_child(letter)
	kit.box(letter, "Paper", Vector3(0.23, 0.004, 0.31), Vector3(0, 0.002, 0), kit.flat("paper_cream", Color(0.82, 0.78, 0.68), 0.95), Vector3.ZERO, false)
	kit.box(letter, "Envelope", Vector3(0.24, 0.008, 0.16), Vector3(0.015, 0.003, 0.06), kit.flat("paper_env", Color(0.74, 0.69, 0.58), 0.95), Vector3(0, -8, 0), false)
	kit.box(letter, "Seal", Vector3(0.05, 0.006, 0.05), Vector3(0.03, 0.008, 0.075), kit.flat("wax", Color(0.42, 0.12, 0.10), 0.6), Vector3(0, 12, 0), false)
	w.make_readable(table, "AssignmentPickup", "document", "doc_assignment", "Read", "Read the letter left for you",
		Vector3(-8.02, 0.86, -0.62), Vector3(0.42, 0.22, 0.44), "pickup_paper.wav")

	# --- A1: THE CONTRACTOR'S MESSAGE (dictaphone cylinder) ------------------
	var dict := Node3D.new()
	dict.name = "Dictaphone"
	dict.position = Vector3(-7.42, 0.812, -0.60)
	table.add_child(dict)
	var dark := kit.flat("dict_body", Color(0.11, 0.11, 0.115), 0.55)
	kit.box(dict, "Body", Vector3(0.19, 0.055, 0.15), Vector3(0, 0.03, 0), dark)
	kit.cyl(dict, "Cylinder", 0.032, 0.032, 0.11, Vector3(0, 0.085, 0.005), kit.flat("dict_wax", Color(0.20, 0.16, 0.12), 0.5), Vector3(90, 0, 0), 12, false)
	kit.cyl(dict, "Horn", 0.012, 0.04, 0.085, Vector3(0, 0.085, -0.085), kit.flat("brass_dim", Color(0.42, 0.34, 0.18), 0.4), Vector3(78, 0, 0), 10, false)
	kit.box(dict, "Key", Vector3(0.03, 0.02, 0.05), Vector3(0.065, 0.066, 0.05), kit.flat("brass_dim2", Color(0.42, 0.34, 0.18), 0.4), Vector3.ZERO, false)
	w.make_readable(table, "DictaphonePickup", "recording", "rec_contractor", "Listen", "Play the dictaphone cylinder",
		Vector3(-7.42, 0.88, -0.60), Vector3(0.36, 0.24, 0.34), "recorder_click.wav")

	# --- E002: SURVEY BLUEPRINT (propped up on a small easel/ledge) ---------
	var bp := Node3D.new()
	bp.name = "Blueprint"
	bp.position = Vector3(-7.72, 1.02, -0.86)
	bp.rotation_degrees = Vector3(-12, 0, 0)
	table.add_child(bp)
	kit.box(bp, "Board", Vector3(0.56, 0.42, 0.012), Vector3(0, 0.21, -0.004), kit.flat("bp_board", Color(0.10, 0.09, 0.08), 0.9))
	kit.quad(bp, "Sheet", Vector2(0.54, 0.40), Vector3(0, 0.21, 0.006), kit.photo_mat("res://assets/textures/blueprint_floor1.png", 1.05))
	# little ledge peg holding it.
	kit.box(table, "BpLedge", Vector3(0.62, 0.03, 0.05), Vector3(-7.72, 0.818, -0.80), wood, Vector3.ZERO, false)
	w.make_readable(table, "BlueprintPickup", "document", "doc_blueprint", "Read", "Examine the survey blueprint",
		Vector3(-7.72, 1.22, -0.78), Vector3(0.60, 0.52, 0.32), "paper_rattle.wav")

	# Small brass stand lamp on the table end (soft pool of light on the documents).
	var lamp := Node3D.new()
	lamp.name = "TableLamp"
	lamp.position = Vector3(-7.06, 0.81, -0.68)
	table.add_child(lamp)
	kit.cyl(lamp, "Stem", 0.012, 0.012, 0.30, Vector3(0, 0.15, 0), kit.flat("brass", Color(0.55, 0.45, 0.24), 0.4), Vector3.ZERO, 8, false)
	kit.cyl(lamp, "Shade", 0.07, 0.12, 0.14, Vector3(0, 0.34, 0), kit.flat("lamp_shade", Color(0.55, 0.42, 0.26), 0.85, Color(1.0, 0.72, 0.42), 0.9), Vector3.ZERO, 12, false)


func _build_dressing(w: HouseWorld, kit: WorldKit, root: Node3D) -> void:
	# Coat rail on the north wall with hooks.
	var rail := Node3D.new()
	rail.name = "CoatRail"
	root.add_child(rail)
	var wood := kit.flat("rail_wood", Color(0.20, 0.15, 0.11), 0.85)
	kit.box(rail, "Board", Vector3(0.40, 0.10, 0.03), Vector3(X1 - 0.24, 1.72, Z0 + 0.045), wood)
	for i in 2:
		kit.cyl(rail, "Hook%d" % i, 0.008, 0.008, 0.07, Vector3(X1 - 0.36 + i * 0.22, 1.70, Z0 + 0.085), kit.flat("hook_brass", Color(0.5, 0.42, 0.22), 0.4), Vector3(90, 0, 0), 6, false)
	# Hanging coat (a dark coat shape: a slim box + shoulder).
	var coat := Node3D.new()
	coat.name = "HangingCoat"
	coat.position = Vector3(X1 - 0.36, 0.98, Z0 + 0.14)
	root.add_child(coat)
	var wool := kit.flat("coat_wool", Color(0.16, 0.15, 0.17), 0.95)
	kit.box(coat, "Body", Vector3(0.42, 0.82, 0.12), Vector3(0, 0.0, 0), wool)
	kit.box(coat, "Shoulders", Vector3(0.50, 0.18, 0.14), Vector3(0, 0.38, 0), wool)
	kit.box(coat, "Collar", Vector3(0.24, 0.08, 0.10), Vector3(0, 0.50, 0.01), wool, Vector3.ZERO, false)
	w.make_flavor(root, "CoatInteractable", "Inspect", "Inspect the coat on the hook",
		"An old wool overcoat, too small for you, still damp at the shoulders. In the pocket: a folded newspaper cutting — 'RECEIVER CLOSES FOURTH HOUSE. Photographer's plates to be surrendered.' The fourth house is named. It is not this one.",
		Vector3(X1 - 0.36, 1.02, Z0 + 0.24), Vector3(0.5, 0.9, 0.18), {"sound": "paper_rattle.wav"})

	# Umbrella stand by the front door.
	var stand := Node3D.new()
	stand.name = "UmbrellaStand"
	stand.position = Vector3(X0 + 0.26, 0.0, 1.36)
	root.add_child(stand)
	kit.cyl(stand, "Pot", 0.11, 0.09, 0.52, Vector3(0, 0.26, 0), kit.mat("ceramic", "", Vector2(1, 1), Color(0.20, 0.24, 0.24), 0.5), Vector3.ZERO, 12)
	kit.cyl(stand, "Stick", 0.012, 0.012, 0.86, Vector3(0.03, 0.60, 0.0), kit.flat("umbrella", Color(0.08, 0.08, 0.09), 0.8), Vector3(0, 0, 5), 6, false)
	kit.cyl(stand, "Handle", 0.018, 0.018, 0.10, Vector3(0.07, 1.03, 0.0), kit.flat("wood_handle", Color(0.34, 0.22, 0.12), 0.6), Vector3(0, 0, 5), 8, false)
	kit.static_box(stand, "StandCol", Vector3(0.26, 0.6, 0.26), Vector3(0, 0.3, 0))
	w.make_flavor(stand, "UmbrellaInteractable", "Inspect", "Examine the umbrella stand",
		"Ash in the bottom, though the grate is cold. A visiting card is caught under the rim: 'Blackwood Estate — Office of the Receiver'. The ink has not had time to fade.",
		Vector3(0, 0.6, 0.14), Vector3(0.3, 0.7, 0.3), {"sound": "ui_click.wav"})

	# Wainscot panel strip on the north wall (cheap visual anchor).
	var wains := kit.flat("wainscot", Color(0.20, 0.16, 0.12), 0.85)
	kit.box(root, "WainscotW", Vector3(0.03, 0.9, Z1 - Z0), Vector3(X0 + 0.02, 0.45, (Z0 + Z1) * 0.5), wains, Vector3.ZERO, false)
	# A framed photograph on the north wall (flavour: the household, before).
	var frame := Node3D.new()
	frame.name = "EntranceFramedPrint"
	frame.position = Vector3(-8.72, 1.62, Z0 + 0.035)
	root.add_child(frame)
	kit.box(frame, "Frame", Vector3(0.40, 0.52, 0.03), Vector3(0, 0, 0), kit.flat("frame_dark", Color(0.13, 0.10, 0.08), 0.8))
	kit.quad(frame, "Picture", Vector2(0.32, 0.44), Vector3(0, 0, 0.018), kit.photo_mat("res://assets/photographs/photo_window.jpg", 0.85))
	w.make_flavor(root, "EntrancePrintInteractable", "Inspect", "Inspect the framed view",
		"The iron gate beyond the wet path, photographed by someone standing at a window of this house. Pencilled on the mount: 'No visitors after the 12th.'",
		Vector3(-8.72, 1.62, Z0 + 0.12), Vector3(0.42, 0.54, 0.14), {"sound": "ui_click.wav"})


func _build_lights(w: HouseWorld, kit: WorldKit, root: Node3D) -> void:
	# Warm pool over the document table.
	kit.omni(root, "EntTableLight", Vector3(-7.6, 1.55, -0.35), Color(1.0, 0.80, 0.56), 1.15, 4.4, 1.4)
	# Cold wash from the south window.
	kit.omni(root, "EntWindowLight", Vector3(-7.9, 1.9, 1.8), Color(0.66, 0.74, 0.90), 0.55, 4.6, 1.3)
	# Faint ceiling fill so nothing is ever unreadable.
	kit.omni(root, "EntFill", Vector3(-7.8, 2.6, 0.7), Color(0.62, 0.64, 0.72), 0.32, 5.2, 1.2)
