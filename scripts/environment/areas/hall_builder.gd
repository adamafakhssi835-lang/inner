extends RefCounted
## AREA B — THE MAIN HALL (x -6.6 .. 2.4, z -0.9 .. 2.3) and the corridor wall
## that separates it from the Family Room / Room 17 / Photography Study.
##
## Story objects:
##   E003  THE HALLWAY, 12 NOVEMBER 1974   (silver print on the side table)
##   —     THE HIDDEN DOOR                  (papered-over doorway left of the radiator)
##   O1    THE MARKINGS ON THE HALL WALL    (lighter paper patch, tally, "17")
##   capture point cp_hall → E004 (the first impossible frame)
## The missing-door deduction (puzzle_missing_door) triggers the wall splitting open.

const X0 := -6.6
const X1 := 2.4
const Z0 := -0.9
const Z1 := 2.3
const H := 3.0
const T := 0.16

# Hidden doorway opening (shared with Room 17's south wall)
const DOOR_X0 := -5.35
const DOOR_X1 := -4.35
const DOOR_H := 2.12
# Family room doorway opening
const FAM_X0 := -1.90
const FAM_X1 := -0.90
# Photography study doorway on the hall's east wall
const STU_Z0 := -0.40
const STU_Z1 := 0.60


func build(w: HouseWorld) -> void:
	var kit: WorldKit = w.kit
	var root := Node3D.new()
	root.name = "Area_Hall"
	w.add_child(root)

	_build_walls(w, kit, root)
	_build_doories(w, kit, root)
	_build_hidden_door(w, kit, root)
	_build_side_table_and_print(w, kit, root)
	_build_dressing(w, kit, root)
	_build_capture_point(w, kit, root)
	_build_lights(w, kit, root)


func _build_walls(w: HouseWorld, kit: WorldKit, root: Node3D) -> void:
	var hall_tint := Color(0.68, 0.67, 0.62)
	# North wall (shared with Room 17 and the Family Room): two doorways.
	kit.wall_x(root, "HallNorth", Z0 - T * 0.5, X0 - T, X1, H, T, Color(0.62, 0.61, 0.57), [
		{"a": DOOR_X0, "b": DOOR_X1, "y0": 0.0, "y1": DOOR_H},
		{"a": FAM_X0, "b": FAM_X1, "y0": 0.0, "y1": DOOR_H},
	])
	# South wall with two sash windows.
	kit.wall_x(root, "HallSouth", Z1 + T * 0.5, X0, X1, H, T, hall_tint, [
		{"a": -3.35, "b": -2.15, "y0": 1.00, "y1": 2.45},
		{"a": 0.55, "b": 1.75, "y0": 1.00, "y1": 2.45},
	])
	# East wall (shared with the Photography Study): one doorway.
	kit.wall_z(root, "HallEast", X1 + T * 0.5, Z0, Z1, H, T, Color(0.66, 0.65, 0.60), [
		{"a": STU_Z0, "b": STU_Z1, "y0": 0.0, "y1": DOOR_H},
	])

	# Sash windows on the south wall (frames, mullions, exterior, glass, sill).
	var frame_mat := kit.flat("win_frame", Color(0.16, 0.13, 0.10), 0.8)
	var ext_mat := kit.mat("exterior", "res://assets/textures/exterior_dusk.jpg", Vector2(1, 1), Color(1, 1, 1), 1.0, true)
	var glass := StandardMaterial3D.new()
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.albedo_color = Color(0.72, 0.78, 0.84, 0.10)
	glass.roughness = 0.1
	for n in 2:
		var wx0 := -3.35 if n == 0 else 0.55
		var wx1 := -2.15 if n == 0 else 1.75
		var wy0 := 1.00
		var wy1 := 2.45
		var wxc := (wx0 + wx1) * 0.5
		var wyc := (wy0 + wy1) * 0.5
		var wn := Node3D.new()
		wn.name = "HallWindow%d" % (n + 1)
		root.add_child(wn)
		kit.box(wn, "FrameL", Vector3(0.07, wy1 - wy0, 0.13), Vector3(wx0 + 0.035, wyc, Z1 + 0.02), frame_mat)
		kit.box(wn, "FrameR", Vector3(0.07, wy1 - wy0, 0.13), Vector3(wx1 - 0.035, wyc, Z1 + 0.02), frame_mat)
		kit.box(wn, "FrameT", Vector3(wx1 - wx0, 0.07, 0.13), Vector3(wxc, wy1 - 0.035, Z1 + 0.02), frame_mat)
		kit.box(wn, "FrameB", Vector3(wx1 - wx0 + 0.2, 0.08, 0.24), Vector3(wxc, wy0 - 0.02, Z1 - 0.02), frame_mat)
		kit.box(wn, "MullionV", Vector3(0.035, wy1 - wy0 - 0.1, 0.05), Vector3(wxc, wyc, Z1 + 0.02), frame_mat, Vector3.ZERO, false)
		kit.box(wn, "MullionH", Vector3(wx1 - wx0 - 0.1, 0.035, 0.05), Vector3(wxc, wyc, Z1 + 0.02), frame_mat, Vector3.ZERO, false)
		kit.quad(wn, "Exterior", Vector2(5.0, 3.4), Vector3(wxc, wyc + 0.05, Z1 + 1.15), ext_mat, Vector3(0, 180, 0))
		kit.quad(wn, "Glass", Vector2(wx1 - wx0 - 0.12, wy1 - wy0 - 0.14), Vector3(wxc, wyc, Z1 - 0.005), glass)

	# Skirting along hall walls.
	var skirt := kit.flat("skirting", Color(0.22, 0.18, 0.14), 0.85)
	kit.box(root, "HallSkirtN1", Vector3(DOOR_X0 - (X0 - 0.02), 0.14, 0.028), Vector3((X0 + DOOR_X0) * 0.5, 0.07, Z0 + 0.014), skirt, Vector3.ZERO, false)
	kit.box(root, "HallSkirtN2", Vector3(FAM_X0 - DOOR_X1, 0.14, 0.028), Vector3((DOOR_X1 + FAM_X0) * 0.5, 0.07, Z0 + 0.014), skirt, Vector3.ZERO, false)
	kit.box(root, "HallSkirtN3", Vector3(X1 - FAM_X1, 0.14, 0.028), Vector3((FAM_X1 + X1) * 0.5, 0.07, Z0 + 0.014), skirt, Vector3.ZERO, false)
	kit.box(root, "HallSkirtS", Vector3(X1 - X0, 0.14, 0.028), Vector3((X0 + X1) * 0.5, 0.07, Z1 - 0.014), skirt, Vector3.ZERO, false)

	# Long runner rug down the hall.
	var rug := kit.mat("rug", "res://assets/textures/rug.jpg", Vector2(0.72, 2.2), Color(0.74, 0.70, 0.66))
	kit.box(root, "HallRunner", Vector3(1.25, 0.012, 2.6), Vector3(-2.2, 0.008, 0.75), rug, Vector3.ZERO, false)


func _build_doories(w: HouseWorld, kit: WorldKit, root: Node3D) -> void:
	var casing := kit.flat("casing", Color(0.15, 0.115, 0.085), 0.85)
	# Family room doorway casing (north wall).
	kit.box(root, "FamCasingL", Vector3(0.09, DOOR_H + 0.06, 0.2), Vector3(FAM_X0 - 0.045, (DOOR_H + 0.06) * 0.5, Z0), casing)
	kit.box(root, "FamCasingR", Vector3(0.09, DOOR_H + 0.06, 0.2), Vector3(FAM_X1 + 0.045, (DOOR_H + 0.06) * 0.5, Z0), casing)
	kit.box(root, "FamCasingT", Vector3(FAM_X1 - FAM_X0 + 0.18, 0.10, 0.2), Vector3((FAM_X0 + FAM_X1) * 0.5, DOOR_H + 0.08, Z0), casing)
	# Photography study doorway casing (east wall).
	kit.box(root, "StuCasingA", Vector3(0.2, DOOR_H + 0.06, 0.09), Vector3(X1, (DOOR_H + 0.06) * 0.5, STU_Z0 - 0.045), casing)
	kit.box(root, "StuCasingB", Vector3(0.2, DOOR_H + 0.06, 0.09), Vector3(X1, (DOOR_H + 0.06) * 0.5, STU_Z1 + 0.045), casing)
	kit.box(root, "StuCasingT", Vector3(0.2, 0.10, STU_Z1 - STU_Z0 + 0.18), Vector3(X1, DOOR_H + 0.08, (STU_Z0 + STU_Z1) * 0.5), casing)

	# Brass room plates beside the two open rooms.
	kit.quad(root, "PlateFamily", Vector2(0.34, 0.085), Vector3((FAM_X0 + FAM_X1) * 0.5, DOOR_H + 0.30, Z0 + 0.012),
		kit.photo_mat("res://assets/textures/plate_family.png", 1.0))
	kit.quad(root, "PlateStudy", Vector2(0.40, 0.10), Vector3(X1 - 0.012, DOOR_H + 0.30, (STU_Z0 + STU_Z1) * 0.5),
		kit.photo_mat("res://assets/textures/plate_study.png", 1.0), Vector3(0, -90, 0))


func _build_hidden_door(w: HouseWorld, kit: WorldKit, root: Node3D) -> void:
	# --- The doorway itself (revealed when the deduction splits the wall) ----
	var door_root := Node3D.new()
	door_root.name = "HiddenDoor"
	root.add_child(door_root)
	var casing := kit.flat("casing", Color(0.15, 0.115, 0.085), 0.85)
	var cx := (DOOR_X0 + DOOR_X1) * 0.5
	# Revealed casing sits inside the wall opening, slightly recessed from the hall face.
	var z_face := Z0 - 0.03
	kit.box(door_root, "CasingL", Vector3(0.09, DOOR_H + 0.04, T + 0.04), Vector3(DOOR_X0 - 0.03, (DOOR_H + 0.04) * 0.5, Z0 - T * 0.5), casing)
	kit.box(door_root, "CasingR", Vector3(0.09, DOOR_H + 0.04, T + 0.04), Vector3(DOOR_X1 + 0.03, (DOOR_H + 0.04) * 0.5, Z0 - T * 0.5), casing)
	kit.box(door_root, "CasingT", Vector3(DOOR_X1 - DOOR_X0 + 0.2, 0.10, T + 0.04), Vector3(cx, DOOR_H + 0.06, Z0 - T * 0.5), casing)

	# Pivot at the hinge on the left jamb; the leaf swings INTO Room 17 (-z).
	var pivot := Node3D.new()
	pivot.name = "Pivot"
	pivot.position = Vector3(DOOR_X0 + 0.01, 0.0, Z0 - T * 0.5)
	door_root.add_child(pivot)
	var leaf_w := DOOR_X1 - DOOR_X0 - 0.02
	var wood := kit.mat("door_wood", "res://assets/textures/wood_dark.jpg", Vector2(0.7, 1.4), Color(0.60, 0.52, 0.46))
	kit.box(pivot, "Leaf", Vector3(leaf_w, DOOR_H - 0.02, 0.055), Vector3(leaf_w * 0.5, (DOOR_H - 0.02) * 0.5, 0), wood)
	var panel := kit.flat("door_panel", Color(0.115, 0.085, 0.06), 0.85)
	for py in [0.56, 1.46]:
		kit.box(pivot, "Panel%d" % int(py * 100), Vector3(0.62, 0.64, 0.02), Vector3(leaf_w * 0.5, py + 0.08, -0.035), panel, Vector3.ZERO, false)
	var brass := kit.flat("knob", Color(0.62, 0.50, 0.26), 0.35)
	kit.cyl(pivot, "Knob", 0.032, 0.032, 0.06, Vector3(leaf_w - 0.10, 1.02, 0.045), brass, Vector3(90, 0, 0), 10, false)
	# Plate "17" on the room side of the leaf (so it is seen once open, facing the hall).
	kit.quad(pivot, "Plate17", Vector2(0.16, 0.10), Vector3(leaf_w * 0.5, 1.86, 0.031), kit.photo_mat("res://assets/textures/plate_17.png", 1.0))
	# Blocker: stops the player walking into Room 17 until the door opens.
	var blocker := StaticBody3D.new()
	blocker.name = "Blocker"
	blocker.collision_layer = 1
	blocker.collision_mask = 0
	blocker.position = Vector3(leaf_w * 0.5, DOOR_H * 0.5, 0)
	var bcs := CollisionShape3D.new()
	var bshape := BoxShape3D.new()
	bshape.size = Vector3(leaf_w + 0.1, DOOR_H, 0.3)
	bcs.shape = bshape
	blocker.add_child(bcs)
	pivot.add_child(blocker)

	# --- The papered-over skin that hides the doorway -------------------------
	# Rendered in front of the opening: a papered panel + skirting strip that
	# reads as continuous hall wall until the seam splits.
	var flap := Node3D.new()
	flap.name = "PaperFlap"
	root.add_child(flap)
	var paper := kit._wall_mat("res://assets/textures/wallpaper.jpg", DOOR_X1 - DOOR_X0, DOOR_H, Color(0.70, 0.69, 0.64))
	kit.box(flap, "Skin", Vector3(DOOR_X1 - DOOR_X0 + 0.02, DOOR_H, 0.03), Vector3(cx, DOOR_H * 0.5, Z0 + 0.005), paper, Vector3.ZERO, false)
	var skirt := kit.flat("skirting", Color(0.22, 0.18, 0.14), 0.85)
	kit.box(flap, "Skirt", Vector3(DOOR_X1 - DOOR_X0 + 0.02, 0.14, 0.032), Vector3(cx, 0.07, Z0 + 0.016), skirt, Vector3.ZERO, false)
	# The seam: a fine dark vertical line down each side of the patch.
	var seam_mat := kit.flat("seam", Color(0.10, 0.085, 0.07), 1.0)
	kit.box(flap, "SeamL", Vector3(0.012, DOOR_H - 0.16, 0.006), Vector3(DOOR_X0 + 0.005, DOOR_H * 0.5 + 0.06, Z0 + 0.023), seam_mat, Vector3.ZERO, false)
	kit.box(flap, "SeamR", Vector3(0.012, DOOR_H - 0.16, 0.006), Vector3(DOOR_X1 - 0.005, DOOR_H * 0.5 + 0.06, Z0 + 0.023), seam_mat, Vector3.ZERO, false)
	# The paper is a slightly lighter dye lot, and it stops short of the skirting (a hairline gap).
	kit.box(flap, "GapLine", Vector3(DOOR_X1 - DOOR_X0 - 0.04, 0.012, 0.004), Vector3(cx, 0.15, Z0 + 0.023), kit.flat("gap_shadow", Color(0.05, 0.045, 0.04), 1.0), Vector3.ZERO, false)
	# Scratched tally marks through the paper, right side near the seam.
	kit.quad(flap, "Tally", Vector2(0.34, 0.34), Vector3(DOOR_X1 - 0.26, 1.42, Z0 + 0.024), kit.decal_mat("res://assets/textures/chalk_tally.png", Color(1, 1, 1, 0.55)))
	kit.quad(flap, "Scratched17", Vector2(0.24, 0.12), Vector3(DOOR_X1 - 0.26, 1.16, Z0 + 0.0245), kit.decal_mat("res://assets/textures/chalk_17.png", Color(1, 1, 1, 0.42)))

	# --- The interactable wall panel -----------------------------------------
	var wd := WallDoor.new()
	wd.name = "HiddenDoorPanel"
	wd.position = Vector3(cx, 1.10, Z0 + 0.10)
	# The panel is a child of HiddenDoor; the pivot is its sibling and the
	# papered skin lives on Area_Hall (two levels up from the panel).
	wd.pivot_path = NodePath("../Pivot")
	wd.paper_flap_path = NodePath("../../PaperFlap")
	wd.open_angle_deg = 106.0
	wd.open_duration = 1.9
	door_root.add_child(wd)
	kit.attach_area(wd, Vector3(DOOR_X1 - DOOR_X0 + 0.06, 2.0, 0.34))
	w.hidden_door = wd


func _build_side_table_and_print(w: HouseWorld, kit: WorldKit, root: Node3D) -> void:
	# Console side table against the south wall, carrying the 1974 print.
	var table := Node3D.new()
	table.name = "HallSideTable"
	root.add_child(table)
	var wood := kit.mat("table_wood", "res://assets/textures/wood_dark.jpg", Vector2(1.1, 0.4), Color(0.58, 0.46, 0.36))
	kit.box(table, "Top", Vector3(1.25, 0.05, 0.42), Vector3(-0.55, 0.78, Z1 - 0.30), wood)
	for px in [-1.10, 0.0]:
		for pz in [Z1 - 0.45, Z1 - 0.14]:
			kit.box(table, "Leg_%d_%d" % [int(px * 100), int(pz * 100)], Vector3(0.05, 0.76, 0.05), Vector3(px, 0.38, pz), wood, Vector3.ZERO, false)
	kit.static_box(table, "TableCol", Vector3(1.27, 0.82, 0.44), Vector3(-0.55, 0.41, Z1 - 0.30))

	# E003 — The Hallway, 12 November 1974 (framed print propped on the table)
	var print_root := Node3D.new()
	print_root.name = "Hall1974Print"
	print_root.position = Vector3(-0.62, 0.812, Z1 - 0.30)
	print_root.rotation_degrees = Vector3(-14, 180, 0)
	table.add_child(print_root)
	kit.box(print_root, "Backing", Vector3(0.50, 0.39, 0.014), Vector3(0, 0.195, 0), kit.flat("frame_dark", Color(0.13, 0.10, 0.08), 0.8))
	kit.quad(print_root, "Picture", Vector2(0.46, 0.345), Vector3(0, 0.195, 0.010), kit.photo_mat("res://assets/photographs/photo_hall_1974.jpg", 1.0))
	kit.box(table, "PrintBack", Vector3(0.06, 0.22, 0.05), Vector3(-0.62, 0.90, Z1 - 0.22), kit.flat("print_back", Color(0.10, 0.085, 0.07), 0.9), Vector3(-24, 0, 0), false)
	# The pickup is a child of the print so taking it down hides the print only.
	var print_pickup := ReadableInteractable.new()
	print_pickup.name = "Hall1974PrintPickup"
	print_pickup.kind = "photo"
	print_pickup.data_id = "photo_hall_1974"
	print_pickup.action_label = "Take"
	print_pickup.prompt_text = "Take the silver print from the side table"
	print_pickup.sound_file = "pickup_paper.wav"
	print_pickup.surface_evidence_id = "ev_hall_photo"
	print_pickup.hide_on_take = true
	print_pickup.position = Vector3(0, 0.21, 0.08)
	print_root.add_child(print_pickup)
	kit.attach_area(print_pickup, Vector3(0.56, 0.44, 0.26))

	# Small candle-style lamp on the table for a warm pool on the print.
	kit.cyl(table, "TableLampStem", 0.012, 0.012, 0.24, Vector3(-0.02, 0.92, Z1 - 0.30), kit.flat("brass", Color(0.55, 0.45, 0.24), 0.4), Vector3.ZERO, 8, false)
	kit.cyl(table, "TableLampShade", 0.06, 0.11, 0.13, Vector3(-0.02, 1.10, Z1 - 0.30), kit.flat("lamp_shade", Color(0.55, 0.42, 0.26), 0.85, Color(1.0, 0.72, 0.42), 0.9), Vector3.ZERO, 12, false)


func _build_dressing(w: HouseWorld, kit: WorldKit, root: Node3D) -> void:
	# Cast-iron radiator right of the hidden door (left of the family room doorway).
	var rad := Node3D.new()
	rad.name = "Radiator"
	rad.position = Vector3(-3.55, 0.0, Z0 + 0.114)
	root.add_child(rad)
	var iron := kit.flat("radiator_iron", Color(0.20, 0.20, 0.21), 0.6)
	for i in 11:
		kit.box(rad, "Rib%d" % i, Vector3(0.035, 0.62, 0.09), Vector3(-0.42 + i * 0.084, 0.44, 0), iron)
	kit.box(rad, "TopPipe", Vector3(0.98, 0.035, 0.07), Vector3(0, 0.76, 0), iron, Vector3.ZERO, false)
	kit.box(rad, "BotPipe", Vector3(0.98, 0.035, 0.07), Vector3(0, 0.13, 0), iron, Vector3.ZERO, false)
	kit.static_box(rad, "RadCol", Vector3(1.0, 0.8, 0.16), Vector3(0, 0.4, 0))
	w.make_flavor(rad, "RadiatorInteractable", "Inspect", "Touch the radiator",
		"Cast iron, cold through and cold right to the valve. Eleven ribs, painted and painted again over old rust. It has not been lit in a long time — nobody has lived here to light it.",
		Vector3(0, 0.5, 0.14), Vector3(1.0, 0.8, 0.2), {"sound": "ui_click.wav"})

	# A small mirror above the side table (south wall), unremarkable.
	var mirror := Node3D.new()
	mirror.name = "HallMirror"
	mirror.position = Vector3(-0.62, 1.62, Z1 - 0.03)
	root.add_child(mirror)
	kit.box(mirror, "Frame", Vector3(0.52, 0.68, 0.03), Vector3(0, 0, 0), kit.flat("frame_dark", Color(0.13, 0.10, 0.08), 0.8))
	kit.quad(mirror, "Glass", Vector2(0.42, 0.58), Vector3(0, 0, -0.018), kit.flat("mirror_glass", Color(0.30, 0.32, 0.34), 0.15), Vector3(0, 180, 0))
	w.make_flavor(root, "HallMirrorInteractable", "Inspect", "Look into the hall mirror",
		"The glass is so old it gives back nothing but a grey smear — the doorway you came through, your own outline in it, and then only your own outline.",
		Vector3(-0.62, 1.62, Z1 - 0.14), Vector3(0.5, 0.66, 0.16), {"sound": "ui_click.wav"})

	# Staircase newel + banister along the south wall at the far end (visual only).
	var stair := Node3D.new()
	stair.name = "StairRail"
	stair.position = Vector3(0.95, 0.0, Z1 - 0.20)
	root.add_child(stair)
	var rail_wood := kit.mat("rail_wood", "res://assets/textures/wood_dark.jpg", Vector2(0.4, 0.6), Color(0.48, 0.38, 0.30))
	kit.box(stair, "Newel", Vector3(0.11, 1.05, 0.11), Vector3(0, 0.52, 0), rail_wood)
	kit.cyl(stair, "NewelCap", 0.07, 0.07, 0.07, Vector3(0, 1.09, 0), rail_wood, Vector3.ZERO, 10, false)
	for i in 7:
		var bx := 0.22 + i * 0.20
		var bh := 0.86 - i * 0.075
		kit.box(stair, "Baluster%d" % i, Vector3(0.03, bh, 0.03), Vector3(bx, bh * 0.5 + 0.02, 0), rail_wood, Vector3.ZERO, false)
	kit.box(stair, "Handrail", Vector3(1.55, 0.06, 0.07), Vector3(0.82, 0.98, 0), rail_wood, Vector3(0, 0, -8.0))
	kit.static_box(stair, "StairCol", Vector3(1.6, 1.2, 0.16), Vector3(0.82, 0.6, 0))

	# Ceiling pendant (simple brass lantern) over the hall centre.
	var pend := Node3D.new()
	pend.name = "HallPendant"
	pend.position = Vector3(-1.9, H - 0.02, 0.7)
	root.add_child(pend)
	kit.cyl(pend, "Rod", 0.01, 0.01, 0.45, Vector3(0, -0.225, 0), kit.flat("brass_dim", Color(0.36, 0.30, 0.18), 0.5), Vector3.ZERO, 6, false)
	kit.cyl(pend, "Shade", 0.13, 0.07, 0.20, Vector3(0, -0.55, 0), kit.flat("pendant_shade", Color(0.62, 0.50, 0.30), 0.8, Color(1.0, 0.74, 0.46), 0.7), Vector3.ZERO, 12, false)

	# A doorframe-height coat of shadow: dark wainscot on the south wall between windows.
	var wains := kit.flat("wainscot", Color(0.20, 0.16, 0.12), 0.85)
	kit.box(root, "HallWainscotS", Vector3(X1 - X0, 0.9, 0.03), Vector3((X0 + X1) * 0.5, 0.45, Z1 - 0.02), wains, Vector3.ZERO, false)


func _build_capture_point(w: HouseWorld, kit: WorldKit, root: Node3D) -> void:
	# cp_hall — the hall wall left of the radiator. Capture ray hits layer 8 first.
	kit.capture_point(root, "CP_Hall", "cp_hall", "the hall wall, left of the radiator",
		Vector3(-4.85, 1.35, Z0 + 0.34), Vector3(2.2, 2.0, 0.42))


func _build_lights(w: HouseWorld, kit: WorldKit, root: Node3D) -> void:
	# Warm pool around the side table print.
	kit.omni(root, "HallTableLight", Vector3(-0.62, 1.45, Z1 - 0.55), Color(1.0, 0.80, 0.56), 0.95, 4.4, 1.4)
	# Pendant light mid-hall.
	kit.omni(root, "HallPendantLight", Vector3(-1.9, 2.15, 0.7), Color(1.0, 0.82, 0.60), 0.95, 6.4, 1.3)
	# Cold daylight from the two south windows.
	kit.omni(root, "HallWindowLight1", Vector3(-2.75, 1.9, 1.7), Color(0.66, 0.74, 0.90), 0.55, 5.0, 1.3)
	kit.omni(root, "HallWindowLight2", Vector3(1.15, 1.9, 1.7), Color(0.66, 0.74, 0.90), 0.55, 5.0, 1.3)
	# West-end light near the arch from the entrance so the hall's near end is readable.
	kit.omni(root, "HallWestFill", Vector3(-5.6, 2.5, 0.8), Color(0.62, 0.64, 0.72), 0.40, 5.4, 1.2)
	# A faint cold glimmer on the hidden wall (so the markings read in the dark).
	kit.omni(root, "HallWallFill", Vector3(-4.8, 2.2, 0.0), Color(0.72, 0.70, 0.64), 0.42, 4.2, 1.3)
