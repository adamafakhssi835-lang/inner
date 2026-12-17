class_name WorldKit
extends RefCounted
## Small procedural-geometry kit shared by the Chapter 01 world builder.
## Everything is built from primitive meshes, generated textures and
## StandardMaterial3D so the whole house stays lightweight (boxes, quads,
## a few cylinders, shadowless omnis, no external 3D assets).

var _mats: Dictionary = {}

# Approved Chapter 01 palette (see docs/PHASE25_PLAN.md): shared trim, frame
# and paper tones derive from these so the house reads as one palette.
const PAL_CHARCOAL := Color(0.090, 0.098, 0.106)   # #17191B
const PAL_SLATE := Color(0.204, 0.231, 0.251)      # #343B40
const PAL_WOOD := Color(0.341, 0.271, 0.220)       # #574538
const PAL_PAPER := Color(0.769, 0.725, 0.624)      # #C4B99F
const PAL_IVORY := Color(0.871, 0.843, 0.784)      # #DED7C8
const PAL_BURGUNDY := Color(0.408, 0.267, 0.267)   # #684444

## Shadow casting on small props is wasted work: at 512 px cube faces a sheet of
## paper or a bottle changes nothing, yet each mesh is a draw call in every
## shadow pass (five shadow-casting lights = 30 passes). Only meshes with a real
## silhouette cast, unless the caller explicitly asks for it.
const SHADOW_MIN_SIZE := 0.35

# Surface maps (Phase 2.5.2). Derived from the existing albedo textures by
# tools/make_material_maps.py: a tiling normal map per surface, plus one
# low-frequency grunge tile used as a detail multiply so two walls of the same
# wallpaper do not age by the same pixels.
const NORMAL_SUFFIX := "_n"
const GRUNGE_TEX := "res://assets/textures/grunge_detail.jpg"
const WALL_NORMAL := 0.85
const WALL_GRUNGE := 1.0


func tex(path: String) -> Texture2D:
	if ResourceLoader.exists(path):
		return load(path) as Texture2D
	return null


## Textured material with a UV scale, tint and roughness. Cached by key.
func mat(name: String, tex_path: String, uv_scale: Vector2, tint: Color = Color.WHITE, rough: float = 0.95, unshaded: bool = false, normal_strength: float = 0.0, grunge: float = 0.0) -> StandardMaterial3D:
	var key := "m|" + name + "|" + str(uv_scale) + "|" + str(tint) + "|" + str(rough) + "|" + str(unshaded) + "|" + str(normal_strength) + "|" + str(grunge)
	if _mats.has(key):
		return _mats[key] as StandardMaterial3D
	var m := StandardMaterial3D.new()
	if tex_path != "":
		m.albedo_texture = tex(tex_path)
	m.uv1_scale = Vector3(uv_scale.x, uv_scale.y, 1.0)
	m.albedo_color = tint
	m.roughness = rough
	m.metallic = 0.0
	m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED if unshaded else BaseMaterial3D.SPECULAR_SCHLICK_GGX
	if unshaded:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	# Relief: without it every plane is a colour field and raking lamplight has
	# nothing to catch.
	if normal_strength > 0.0 and tex_path != "":
		var n_path := tex_path.get_basename() + NORMAL_SUFFIX + ".png"
		if ResourceLoader.exists(n_path):
			m.normal_enabled = true
			m.normal_texture = tex(n_path)
			m.normal_scale = snappedf(normal_strength, 0.05)
	# Age: a large-scale multiply on UV2, offset per material so neighbouring
	# walls never show the same patch of grime.
	if grunge > 0.0:
		var g := tex(GRUNGE_TEX)
		if g != null:
			m.detail_enabled = true
			m.detail_albedo = g
			m.detail_blend_mode = BaseMaterial3D.BLEND_MODE_MUL
			m.detail_uv_layer = BaseMaterial3D.DETAIL_UV_LAYER_UV2
			var jitter := float(absi(name.hash()) % 100) / 100.0
			m.uv2_scale = Vector3(grunge, grunge, 1.0)
			m.uv2_offset = Vector3(jitter, fposmod(jitter * 3.7, 1.0), 0.0)
	_mats[key] = m
	return m


## Deterministic per-surface tint drift: two panels of the same wallpaper are
## never the same age. `amount` is the fraction of tint variation (+-3%).
func variant_tint(tint: Color, seed_name: String, amount: float = 0.035) -> Color:
	var h := float(absi(seed_name.hash()) % 1000) / 1000.0
	var k := 1.0 + (h - 0.5) * 2.0 * amount
	return Color(clampf(tint.r * k, 0.0, 1.0), clampf(tint.g * k, 0.0, 1.0), clampf(tint.b * k, 0.0, 1.0), tint.a)


func variant_rough(base: float, seed_name: String, amount: float = 0.04) -> float:
	var h := float(absi(seed_name.hash() * 7) % 1000) / 1000.0
	return clampf(base + (h - 0.5) * 2.0 * amount, 0.05, 1.0)


## Flat colour material, optional emission.
func flat(name: String, color: Color, rough: float = 0.9, emission: Color = Color.BLACK, emission_energy: float = 0.0, unshaded: bool = false) -> StandardMaterial3D:
	var key := "f|" + name + "|" + str(color) + "|" + str(rough) + "|" + str(emission) + "|" + str(emission_energy) + "|" + str(unshaded)
	if _mats.has(key):
		return _mats[key] as StandardMaterial3D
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


## Material for a photograph / print quad (kept unlit-safe: full rough, no specular).
func photo_mat(tex_path: String, brightness: float = 1.0) -> StandardMaterial3D:
	var key := "p|" + tex_path + "|" + str(brightness)
	if _mats.has(key):
		return _mats[key] as StandardMaterial3D
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex(tex_path)
	m.albedo_color = Color(brightness, brightness, brightness, 1.0)
	m.roughness = 0.92
	m.metallic = 0.0
	m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_mats[key] = m
	return m


## Translucent decal material (chalk marks, small paper labels).
func decal_mat(tex_path: String, tint: Color = Color.WHITE) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex(tex_path)
	m.albedo_color = tint
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 0.95
	m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


func box(parent: Node, node_name: String, size: Vector3, pos: Vector3, material: Material, rot_deg: Vector3 = Vector3.ZERO, cast_shadow: bool = true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	var mesh := BoxMesh.new()
	mesh.size = size
	mi.mesh = mesh
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.material_override = material
	var casts := cast_shadow and maxf(size.x, maxf(size.y, size.z)) >= SHADOW_MIN_SIZE
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if casts else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


func cyl(parent: Node, node_name: String, radius_top: float, radius_bottom: float, height: float, pos: Vector3, material: Material, rot_deg: Vector3 = Vector3.ZERO, segments: int = 10, cast_shadow: bool = true) -> MeshInstance3D:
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
	mi.material_override = material
	var casts := cast_shadow and maxf(height, 2.0 * maxf(radius_top, radius_bottom)) >= SHADOW_MIN_SIZE
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if casts else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


func quad(parent: Node, node_name: String, size: Vector2, pos: Vector3, material: Material, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	var mesh := QuadMesh.new()
	mesh.size = size
	mi.mesh = mesh
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.material_override = material
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


## Static collision box on physics layer 1 ("world").
func static_box(parent: Node, node_name: String, size: Vector3, pos: Vector3, rot_deg: Vector3 = Vector3.ZERO, layer: int = 1) -> StaticBody3D:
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


## Collision + interactable area shape for an Interactable node.
func attach_area(target: Interactable, size: Vector3, offset: Vector3 = Vector3.ZERO) -> void:
	target.collision_layer = 2
	target.collision_mask = 0
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	cs.shape = shape
	cs.position = offset
	target.add_child(cs)


## Builds a camera capture point (Area3D on layer 8) that the viewfinder's
## capture ray can hit while the player frames the subject.
func capture_point(parent: Node, node_name: String, point_id: String, label: String, pos: Vector3, size: Vector3) -> CapturePoint:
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
	return cp


## Omni light (shadowless by default — cheap). With `shadows` on, the light
## renders a cube shadow map (one positional-atlas slot); the bias values are
## tuned for the GLES3 omni path, where the bias is used raw (no range scale).
func omni(parent: Node, node_name: String, pos: Vector3, color: Color, energy: float, radius: float, attenuation: float = 1.3, shadows: bool = false, shadow_bias: float = 0.05, shadow_normal_bias: float = 1.0) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.name = node_name
	l.position = pos
	l.light_color = color
	l.light_energy = energy
	l.omni_range = radius
	l.omni_attenuation = attenuation
	l.shadow_enabled = shadows
	if shadows:
		l.shadow_bias = shadow_bias
		l.shadow_normal_bias = shadow_normal_bias
	l.light_specular = 0.2
	parent.add_child(l)
	return l


# =============================================================================
# Sash windows (shared by all area builders)
# =============================================================================

const EXTERIOR_TEX := "res://assets/textures/exterior_dusk.jpg"
const SHAFT_TEX := "res://assets/textures/light_shaft.png"
const DUST_SCRIPT := "res://scripts/environment/dust_motes.gd"


## Shared faint window glass (10% blue-grey sheen, catches a specular streak).
func glass_mat() -> StandardMaterial3D:
	if _mats.has("glass"):
		return _mats["glass"] as StandardMaterial3D
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(0.72, 0.78, 0.84, 0.10)
	m.roughness = 0.1
	m.metallic = 0.0
	_mats["glass"] = m
	return m


## Additive, unshaded material for the fake light shafts (soft gradient).
func shaft_mat() -> StandardMaterial3D:
	if _mats.has("shaft"):
		return _mats["shaft"] as StandardMaterial3D
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_texture = tex(SHAFT_TEX)
	# A crossed pair of additive quads seen edge-on used to stack into a hard
	# white sliver (audit T3): back faces are culled so only one face of the pair
	# can ever accumulate, the alpha is lower, and the quad writes no depth.
	m.albedo_color = Color(1.0, 0.96, 0.88, 0.14)
	m.cull_mode = BaseMaterial3D.CULL_BACK
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_mats["shaft"] = m
	return m


## A soft elliptical pool of light on a surface (window daylight on the boards,
## the spill under a table lamp). Additive and texture-masked, so it reads as a
## gradient rather than a bright rectangle, and it costs one quad.
func glow_pool_mat(tint: Color, alpha: float) -> StandardMaterial3D:
	var key := "pool|" + str(tint) + "|" + str(alpha)
	if _mats.has(key):
		return _mats[key] as StandardMaterial3D
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_texture = tex("res://assets/textures/dust_mote.png")
	m.albedo_color = Color(tint.r, tint.g, tint.b, alpha)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_mats[key] = m
	return m


## Lays a soft pool flat on the floor (XZ plane) at `pos`.
func floor_pool(parent: Node, node_name: String, pos: Vector3, size: Vector2, tint: Color, alpha: float) -> MeshInstance3D:
	var m := glow_pool_mat(tint, alpha)
	return quad(parent, node_name, size, Vector3(pos.x, pos.y + 0.004, pos.z), m, Vector3(-90, 0, 0))


## Tiny additive dots for the drifting dust motes (kept barely-there: they
## add depth in the shaft, they must never read as snow).
func dust_mat() -> StandardMaterial3D:
	if _mats.has("dust"):
		return _mats["dust"] as StandardMaterial3D
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(1.0, 0.97, 0.90, 0.13)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mats["dust"] = m
	return m


## Builds a sash window in a wall opening and returns its root node (placed at
## the world origin, like the old per-area code, so interactables parented to
## it keep world coordinates).
##   axis  "x": wall runs along X at z = face (south/north walls)
##         "z": wall runs along Z at x = face (east/west walls)
##   face  inner-face coordinate of the wall; the room is on the low side
##   a0, a1  opening span along the wall; y0, y1  opening height span
## opts: glass (bool, default true), curtain_a / curtain_b (bool),
##       rod (bool), shaft (bool: light shaft + dust motes),
##       ext_size (Vector2), ext_offset (float)
func window(parent: Node, node_name: String, axis: String, face: float, a0: float, a1: float, y0: float, y1: float, opts: Dictionary = {}) -> Node3D:
	var win := Node3D.new()
	win.name = node_name
	parent.add_child(win)
	var frame_mat := flat("win_frame", PAL_WOOD * 0.5, 0.8)
	var ac := (a0 + a1) * 0.5
	var yc := (y0 + y1) * 0.5
	var wdt := a1 - a0
	var hgt := y1 - y0
	var ext_size: Vector2 = opts.get("ext_size", Vector2(5.0, 3.4))
	var ext_off := float(opts.get("ext_offset", 1.15))
	# Exterior backdrop: unshaded dusk, facing INTO the room. (The old study
	# window faced outward and was back-face culled — a black hole.)
	var ext_mat := mat("exterior", EXTERIOR_TEX, Vector2(1, 1), Color(1.0, 1.0, 1.05), 1.0, true)
	if axis == "x":
		box(win, "FrameL", Vector3(0.07, hgt, 0.13), Vector3(a0 + 0.035, yc, face + 0.02), frame_mat)
		box(win, "FrameR", Vector3(0.07, hgt, 0.13), Vector3(a1 - 0.035, yc, face + 0.02), frame_mat)
		box(win, "FrameT", Vector3(wdt, 0.07, 0.13), Vector3(ac, y1 - 0.035, face + 0.02), frame_mat)
		box(win, "FrameB", Vector3(wdt + 0.2, 0.08, 0.24), Vector3(ac, y0 - 0.02, face - 0.02), frame_mat)
		box(win, "MullionV", Vector3(0.035, hgt - 0.1, 0.05), Vector3(ac, yc, face + 0.02), frame_mat, Vector3.ZERO, false)
		box(win, "MullionH", Vector3(wdt - 0.1, 0.035, 0.05), Vector3(ac, yc, face + 0.02), frame_mat, Vector3.ZERO, false)
		quad(win, "ExteriorView", ext_size, Vector3(ac, yc + 0.05, face + ext_off), ext_mat, Vector3(0, 180, 0))
		if bool(opts.get("glass", true)):
			quad(win, "Glass", Vector2(wdt - 0.12, hgt - 0.14), Vector3(ac, yc, face - 0.005), glass_mat(), Vector3(0, 180, 0))
	else:
		box(win, "FrameA", Vector3(0.13, hgt, 0.07), Vector3(face + 0.02, yc, a0 + 0.035), frame_mat)
		box(win, "FrameB", Vector3(0.13, hgt, 0.07), Vector3(face + 0.02, yc, a1 - 0.035), frame_mat)
		box(win, "FrameT", Vector3(0.13, 0.07, wdt), Vector3(face + 0.02, y1 - 0.035, ac), frame_mat)
		box(win, "FrameBtm", Vector3(0.24, 0.08, wdt + 0.2), Vector3(face, y0 - 0.02, ac), frame_mat)
		box(win, "MullionV", Vector3(0.05, hgt - 0.1, 0.035), Vector3(face + 0.02, yc, ac), frame_mat, Vector3.ZERO, false)
		box(win, "MullionH", Vector3(0.05, 0.035, wdt - 0.1), Vector3(face + 0.02, yc, ac), frame_mat, Vector3.ZERO, false)
		quad(win, "Exterior", ext_size, Vector3(face + ext_off, yc + 0.05, ac), ext_mat, Vector3(0, -90, 0))
		if bool(opts.get("glass", true)):
			quad(win, "Glass", Vector2(wdt - 0.12, hgt - 0.14), Vector3(face - 0.03, yc, ac), glass_mat(), Vector3(0, -90, 0))
	# Curtains hang just inside the room, beyond the opening's edges.
	var curtain_a := bool(opts.get("curtain_a", false))
	var curtain_b := bool(opts.get("curtain_b", false))
	if curtain_a or curtain_b:
		var curtain := mat("curtain", "res://assets/textures/curtain.jpg", Vector2(1.0, 1.0), Color(0.50, 0.46, 0.44))
		if axis == "x":
			if curtain_a:
				box(win, "CurtainA", Vector3(0.46, hgt + 0.4, 0.08), Vector3(a0 - 0.22, yc + 0.14, face - 0.15), curtain, Vector3(0, 0, 2.0), false)
			if curtain_b:
				box(win, "CurtainB", Vector3(0.46, hgt + 0.4, 0.08), Vector3(a1 + 0.22, yc + 0.14, face - 0.15), curtain, Vector3(0, 0, -2.0), false)
			if bool(opts.get("rod", false)):
				cyl(win, "CurtainRod", 0.02, 0.02, wdt + 0.9, Vector3(ac, y1 + 0.23, face - 0.14), flat("brass_dim", Color(0.36, 0.30, 0.18), 0.5), Vector3(0, 0, 90), 8, false)
		else:
			if curtain_a:
				box(win, "CurtainA", Vector3(0.08, hgt + 0.4, 0.46), Vector3(face - 0.15, yc + 0.14, a0 - 0.22), curtain, Vector3(0, 0, -2.0), false)
			if curtain_b:
				box(win, "CurtainB", Vector3(0.08, hgt + 0.4, 0.46), Vector3(face - 0.15, yc + 0.14, a1 + 0.22), curtain, Vector3(0, 0, 2.0), false)
			if bool(opts.get("rod", false)):
				cyl(win, "CurtainRod", 0.02, 0.02, wdt + 0.9, Vector3(face - 0.14, y1 + 0.23, ac), flat("brass_dim", Color(0.36, 0.30, 0.18), 0.5), Vector3(90, 0, 0), 8, false)
	if bool(opts.get("shaft", false)):
		_light_shaft(win, node_name, axis, face, ac, yc, wdt)
	return win


## Fake volumetric shaft from the window into the room: one additive gradient
## quad angled down to the floor, with drifting dust motes inside it. The
## quad's local +Y (texture v = 1, the bright end) points back at the window.
func _light_shaft(win: Node3D, node_name: String, axis: String, face: float, ac: float, yc: float, wdt: float) -> void:
	var into := Vector3(0, 0, -1) if axis == "x" else Vector3(-1, 0, 0)
	var start := Vector3(ac, yc, face) if axis == "x" else Vector3(face, yc, ac)
	var end := start + into * 1.25 + Vector3.DOWN * 1.05
	var y_axis := (start - end).normalized()
	var width_dir := Vector3.RIGHT if axis == "x" else Vector3.BACK
	var x_axis := (width_dir - y_axis * width_dir.dot(y_axis)).normalized()
	var z_axis := x_axis.cross(y_axis).normalized()
	var length := start.distance_to(end)
	var shaft := MeshInstance3D.new()
	shaft.name = node_name + "_Shaft"
	var qm := QuadMesh.new()
	qm.size = Vector2(wdt * 0.80, length)
	qm.material = shaft_mat()
	shaft.mesh = qm
	shaft.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shaft.transform = Transform3D(Basis(x_axis, y_axis, z_axis), (start + end) * 0.5)
	win.add_child(shaft)
	# Dust motes scattered through the shaft volume (seeded, so the drift
	# pattern is the same every run).
	var rng := RandomNumberGenerator.new()
	rng.seed = 1974 + int(ac * 100.0) + int(face * 100.0)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var dm := SphereMesh.new()
	dm.radius = 0.006
	dm.height = 0.012
	dm.radial_segments = 6
	dm.rings = 3
	dm.material = dust_mat()
	mm.mesh = dm
	var count := 34
	mm.instance_count = count
	for i in count:
		# Spread through the shaft *volume*, not along the plane between the
		# window and the floor (that read as a streak of snow from the side).
		var p := start.lerp(end, rng.randf())
		p += x_axis * rng.randf_range(-wdt * 0.42, wdt * 0.42)
		p += z_axis * rng.randf_range(-0.42, 0.42)
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, p))
	var motes := (load(DUST_SCRIPT) as GDScript).new() as MultiMeshInstance3D
	motes.name = node_name + "_Dust"
	motes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	motes.multimesh = mm
	win.add_child(motes)


# =============================================================================
# Walls with openings
# =============================================================================

const WALL_TEX := "res://assets/textures/wallpaper.jpg"
const WALL_TILE := 1.9   # metres covered by one wallpaper tile


func _wall_mat(tex_path: String, length: float, height: float, tint: Color, seed_name: String = "") -> StandardMaterial3D:
	var t := tint
	var rough := 0.95
	if seed_name != "":
		t = variant_tint(tint, seed_name)
		rough = variant_rough(0.95, seed_name)
	return mat("wall_" + tex_path + "_" + str(int(length * 20)) + "_" + str(int(height * 20)) + "_" + str(t),
		tex_path, Vector2(maxf(length, 0.2) / WALL_TILE, maxf(height, 0.2) / WALL_TILE), t, rough, false,
		WALL_NORMAL, WALL_GRUNGE)


func _solid_x(parent: Node, node_name: String, z: float, xa: float, xb: float, ya: float, yb: float, t: float, tex_path: String, tint: Color, collide: bool) -> void:
	var size := Vector3(xb - xa, yb - ya, t)
	var pos := Vector3((xa + xb) * 0.5, (ya + yb) * 0.5, z)
	box(parent, node_name, size, pos, _wall_mat(tex_path, xb - xa, yb - ya, tint, node_name))
	if collide:
		static_box(parent, node_name + "_Col", size, pos)


func _solid_z(parent: Node, node_name: String, x: float, za: float, zb: float, ya: float, yb: float, t: float, tex_path: String, tint: Color, collide: bool) -> void:
	var size := Vector3(t, yb - ya, zb - za)
	var pos := Vector3(x, (ya + yb) * 0.5, (za + zb) * 0.5)
	box(parent, node_name, size, pos, _wall_mat(tex_path, zb - za, yb - ya, tint, node_name))
	if collide:
		static_box(parent, node_name + "_Col", size, pos)


## Wall along the X axis: plane z = const, spanning x0..x1, height h, thickness t.
## `openings` is an Array of Dictionaries {a, b, y0, y1} (x-range and height range).
func wall_x(parent: Node, name: String, z: float, x0: float, x1: float, h: float, t: float, tint: Color, openings: Array = [], collide: bool = true, tex_path: String = "") -> void:
	var tp := tex_path if tex_path != "" else WALL_TEX
	var sorted_o: Array = openings.duplicate()
	sorted_o.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a.get("a", 0.0)) < float(b.get("a", 0.0)))
	var cursor := x0
	var idx := 0
	for o in sorted_o:
		var a := float(o.get("a", 0.0))
		var b := float(o.get("b", 0.0))
		var y0 := float(o.get("y0", 0.0))
		var y1 := float(o.get("y1", h))
		if a > cursor + 0.001:
			_solid_x(parent, "%s_S%d" % [name, idx], z, cursor, a, 0.0, h, t, tp, tint, collide)
		if y0 > 0.001:
			_solid_x(parent, "%s_B%d" % [name, idx], z, a, b, 0.0, y0, t, tp, tint, collide)
		if y1 < h - 0.001:
			_solid_x(parent, "%s_T%d" % [name, idx], z, a, b, y1, h, t, tp, tint, collide)
		cursor = b
		idx += 1
	if cursor < x1 - 0.001:
		_solid_x(parent, "%s_S%d" % [name, idx], z, cursor, x1, 0.0, h, t, tp, tint, collide)


## Wall along the Z axis: plane x = const, spanning z0..z1, height h, thickness t.
## `openings` items are {a, b, y0, y1} where a, b are z-coordinates.
func wall_z(parent: Node, name: String, x: float, z0: float, z1: float, h: float, t: float, tint: Color, openings: Array = [], collide: bool = true, tex_path: String = "") -> void:
	var tp := tex_path if tex_path != "" else WALL_TEX
	var sorted_o: Array = openings.duplicate()
	sorted_o.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a.get("a", 0.0)) < float(b.get("a", 0.0)))
	var cursor := z0
	var idx := 0
	for o in sorted_o:
		var a := float(o.get("a", 0.0))
		var b := float(o.get("b", 0.0))
		var y0 := float(o.get("y0", 0.0))
		var y1 := float(o.get("y1", h))
		if a > cursor + 0.001:
			_solid_z(parent, "%s_S%d" % [name, idx], x, cursor, a, 0.0, h, t, tp, tint, collide)
		if y0 > 0.001:
			_solid_z(parent, "%s_B%d" % [name, idx], x, a, b, 0.0, y0, t, tp, tint, collide)
		if y1 < h - 0.001:
			_solid_z(parent, "%s_T%d" % [name, idx], x, a, b, y1, h, t, tp, tint, collide)
		cursor = b
		idx += 1
	if cursor < z1 - 0.001:
		_solid_z(parent, "%s_S%d" % [name, idx], x, cursor, z1, 0.0, h, t, tp, tint, collide)
