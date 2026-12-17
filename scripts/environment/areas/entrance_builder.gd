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

	# Arch casing (dark wood trim around the opening). Opening spans live here so
	# the casing, the reveal and the skirting all agree on where the holes are.
	var arch_a := 0.35
	var arch_b := 1.65
	var door_a := 0.02
	var door_b := 1.09
	var trim := kit.flat("trim_dark", Color(0.15, 0.115, 0.085), 0.85)
	kit.box(root, "ArchPostL", Vector3(0.10, 2.50, 0.10), Vector3(X1, 1.25, 0.31), trim)
	kit.box(root, "ArchPostR", Vector3(0.10, 2.50, 0.10), Vector3(X1, 1.25, 1.69), trim)
	kit.box(root, "ArchLintel", Vector3(0.10, 0.10, 1.48), Vector3(X1, 2.48, 1.0), trim)
	# Reveal faces inside the wall thickness, so the doorway has depth instead of
	# being a hole cut in paper, and a worn oak threshold underfoot.
	var reveal := kit.flat("reveal", Color(0.19, 0.17, 0.15), 0.9)
	kit.box(root, "ArchRevealL", Vector3(0.17, 2.45, 0.02), Vector3(X1 + 0.008, 1.225, arch_a - 0.005), reveal, Vector3.ZERO, false)
	kit.box(root, "ArchRevealR", Vector3(0.17, 2.45, 0.02), Vector3(X1 + 0.008, 1.225, arch_b + 0.005), reveal, Vector3.ZERO, false)
	kit.box(root, "ArchRevealTop", Vector3(0.17, 0.02, 1.30), Vector3(X1 + 0.008, 2.44, 1.0), reveal, Vector3.ZERO, false)
	kit.box(root, "Threshold", Vector3(0.20, 0.014, 1.30), Vector3(X1, 0.008, 1.0),
		kit.mat("threshold_oak", "res://assets/textures/wood_dark.jpg", Vector2(0.6, 0.1), Color(0.52, 0.44, 0.37), 0.8, false, 0.8, 0.6), Vector3.ZERO, false)

	# Joiner's trim: a two-piece skirting on every wall (base + cap bead), broken
	# where the arch and the front door actually interrupt it, plus a dado rail
	# at wainscot height. Trim is the cheapest way to make a box room read as a
	# built room: it draws the eye along the wall and gives the lamplight an edge
	# to catch.
	var skirt := kit.flat("skirting", Color(0.22, 0.18, 0.14), 0.85)
	var skirt_cap := kit.flat("skirting_cap", Color(0.27, 0.22, 0.17), 0.8)
	_skirt_run(kit, root, "SkirtN", "x", Z0 + 0.014, X0, X1, skirt, skirt_cap)
	_skirt_run(kit, root, "SkirtS", "x", Z1 - 0.014, X0, X1, skirt, skirt_cap)
	_skirt_run(kit, root, "SkirtW1", "z", X0 + 0.014, Z0, door_a, skirt, skirt_cap)
	_skirt_run(kit, root, "SkirtW2", "z", X0 + 0.014, door_b, Z1, skirt, skirt_cap)
	_skirt_run(kit, root, "SkirtE1", "z", X1 - 0.014, Z0, arch_a, skirt, skirt_cap)
	_skirt_run(kit, root, "SkirtE2", "z", X1 - 0.014, arch_b, Z1, skirt, skirt_cap)
	# Dado rail on the two walls the player reads at eye height.
	var dado := kit.flat("dado", Color(0.24, 0.19, 0.145), 0.8)
	kit.box(root, "DadoN", Vector3(X1 - X0 - 0.06, 0.032, 0.028), Vector3((X0 + X1) * 0.5, 0.95, Z0 + 0.016), dado, Vector3.ZERO, false)
	kit.box(root, "DadoS", Vector3(X1 - X0 - 0.06, 0.032, 0.028), Vector3((X0 + X1) * 0.5, 0.95, Z1 - 0.016), dado, Vector3.ZERO, false)

	# Rug at the entrance.
	var rug := kit.mat("rug", "res://assets/textures/rug.jpg", Vector2(1, 1), Color(0.78, 0.74, 0.70))
	kit.box(root, "EntryRug", Vector3(1.3, 0.012, 1.1), Vector3(-7.75, 0.008, 0.9), rug, Vector3.ZERO, false)
	# Wear is placed, not sprinkled: two scuff patches where the door is opened
	# and the traffic line between the door and the arch. Everything else in this
	# room stays clean, which is what makes the wear read.
	var scuff := kit.flat("scuff", Color(0.115, 0.100, 0.088), 0.98)
	kit.quad(root, "ScuffDoor", Vector2(0.46, 0.30), Vector3(X0 + 0.34, 0.005, 0.60), scuff, Vector3(-90, 0, 0))
	kit.quad(root, "ScuffTraffic", Vector2(0.40, 0.55), Vector3(-6.86, 0.005, 1.02), scuff, Vector3(-90, 4, 0))
	# A rubbed-down patch on the rug edge where the arch is stepped through.
	kit.box(root, "RugWornEdge", Vector3(0.30, 0.003, 1.08), Vector3(-7.14, 0.0155, 0.9), kit.flat("rug_worn", Color(0.42, 0.38, 0.34), 1.0), Vector3.ZERO, false)

	# South window: shared sash build (frame, mullions, cold exterior,
	# light shaft + dust). The entrance pane is old and clear, so no glass.
	var win := kit.window(root, "EntWindow", "x", Z1, -8.35, -7.45, 1.05, 2.45,
		{"glass": false, "shaft": true, "ext_size": Vector2(4.6, 3.2), "ext_offset": 1.1})
	# A projecting sill, and the daylight it actually throws: a soft cold pool on
	# the boards in front of the window. This is the light the room is lit by, so
	# the pool is placed where the window is, not in the middle of the floor.
	var sill := kit.mat("sill_stone", "res://assets/textures/plaster_ceiling.jpg", Vector2(1.4, 0.3), Color(0.62, 0.62, 0.60), 0.7, false, 0.5, 0.4)
	kit.box(root, "WindowSill", Vector3(0.95, 0.05, 0.14), Vector3(-7.90, 1.03, Z1 - 0.06), sill, Vector3.ZERO, false)
	kit.floor_pool(root, "DaylightPool", Vector3(-7.90, 0.0, Z1 - 1.05), Vector2(1.55, 2.0), Color(0.58, 0.66, 0.82), 0.42)
	kit.floor_pool(root, "SillSpill", Vector3(-7.90, 0.0, Z1 - 0.32), Vector2(1.05, 0.55), Color(0.60, 0.68, 0.84), 0.30)
	# Window interactable.
	w.make_flavor(win, "EntWindowInteractable", "Look", "Look out of the front window",
		"Rain on the gravel sweep. The iron gate at the end of the drive is chained shut. No car, no lights, no road beyond that anyone would call a road.",
		Vector3(-7.90, 1.75, Z1 - 0.14), Vector3(0.86, 1.3, 0.24), {"sound": "paper_rattle.wav"})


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
	# Door casing: jambs and head, matching the arch trim.
	var casing := kit.flat("door_casing", Color(0.16, 0.13, 0.10), 0.82)
	kit.box(door, "CasingL", Vector3(0.05, 2.26, 0.10), Vector3(0.05, 1.13, -0.575), casing, Vector3.ZERO, false)
	kit.box(door, "CasingR", Vector3(0.05, 2.26, 0.10), Vector3(0.05, 1.13, 0.575), casing, Vector3.ZERO, false)
	kit.box(door, "CasingHead", Vector3(0.05, 0.10, 1.25), Vector3(0.05, 2.31, 0.0), casing, Vector3.ZERO, false)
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
	# The table lamp is the room's one practical: its light sits at the shade, not
	# floating above the table, and its warm spill is also painted on the boards
	# right under it so the pool has a source.
	kit.omni(root, "EntTableLight", Vector3(-7.06, 1.17, -0.68), Color(1.0, 0.80, 0.56), 1.30, 4.4, 1.5, true)
	kit.floor_pool(root, "LampSpill", Vector3(-7.06, 0.0, -0.55), Vector2(1.5, 1.2), Color(0.95, 0.74, 0.46), 0.22)
	# Cold wash from the south window, sitting just inside the revealed opening.
	kit.omni(root, "EntWindowLight", Vector3(-7.90, 2.05, Z1 - 0.45), Color(0.66, 0.74, 0.90), 0.82, 5.0, 1.3)
	# Faint ceiling fill so nothing is ever unreadable. Lowered now that the
	# window and the lamp carry the picture: the room gains contrast without
	# losing its dark, cold first impression.
	kit.omni(root, "EntFill", Vector3(-7.8, 2.6, 0.7), Color(0.62, 0.64, 0.72), 0.42, 5.2, 1.2)


## One full skirting run along a wall: base board plus a cap bead. `axis` is the
## direction the run travels ("x" or "z"); `face` is the wall's inner coordinate.
func _skirt_run(kit: WorldKit, root: Node3D, node_name: String, axis: String, face: float, a0: float, a1: float, base_mat: Material, cap_mat: Material) -> void:
	var length := absf(a1 - a0)
	if length < 0.04:
		return
	var mid := (a0 + a1) * 0.5
	if axis == "x":
		var z := face
		kit.box(root, node_name + "_Base", Vector3(length, 0.115, 0.026), Vector3(mid, 0.0575, z), base_mat, Vector3.ZERO, false)
		kit.box(root, node_name + "_Cap", Vector3(length, 0.022, 0.038), Vector3(mid, 0.126, z), cap_mat, Vector3.ZERO, false)
	else:
		var x := face
		kit.box(root, node_name + "_Base", Vector3(0.026, 0.115, length), Vector3(x, 0.0575, mid), base_mat, Vector3.ZERO, false)
		kit.box(root, node_name + "_Cap", Vector3(0.038, 0.022, length), Vector3(x, 0.126, mid), cap_mat, Vector3.ZERO, false)
