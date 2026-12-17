class_name Player
extends CharacterBody3D
## First-person controller for THE LAST FRAME.
## Movement (WASD, optional sprint), mouse look, head-bob, footsteps, the
## interaction ray (E) and the photography viewfinder (F). The controller knows
## nothing about specific objects or UI: it emits signals and main.gd reacts.

signal focus_changed(target: Interactable)
signal interact_requested(target: Interactable)
signal capture_focus_changed(point_id: String)

const GRAVITY := 12.0
const STEP_INTERVAL := 0.52
const HEAD_BOB_AMOUNT := 0.022

@onready var head: Node3D = $Head
@onready var camera: Camera3D = $Head/Camera3D
@onready var interact_ray: RayCast3D = $Head/InteractRay
@onready var capture_ray: RayCast3D = $Head/CaptureRay

## Master switch for look + interact (set by main.gd each time the mode changes).
var controls_enabled: bool = false
## Walking is allowed only during plain exploration.
var movement_enabled: bool = false
## The E interaction is handled by the player only during plain exploration.
var interaction_enabled: bool = false
## True while the camera viewfinder is raised.
var photo_mode: bool = false
## Frames to wait after the camera is raised before the capture ray may target
## anything (keeps the F key press from taking an exposure on the same frame).
var capture_settle_frames: int = 0
## Mouse look is ignored while false (e.g. during overlays).
var look_enabled: bool = true
var mouse_sensitivity: float = GameSettings.PLAYER_MOUSE_SENSITIVITY

var _pitch: float = 0.0
var _bob_time: float = 0.0
var _step_timer: float = 0.0
var _focus: Interactable = null
var _capture_focus: String = ""
var _base_eye_y: float = 0.0


func _ready() -> void:
	# GameSettings is the single source of truth for these two numbers; the
	# scene used to duplicate them (1.62 m eye height, 2.4 m reach) and could
	# drift away from the tuning constants without anything noticing.
	head.position.y = GameSettings.PLAYER_EYE_HEIGHT
	interact_ray.target_position = Vector3(0.0, 0.0, -GameSettings.INTERACT_RANGE)
	_base_eye_y = head.position.y
	_pitch = head.rotation.x
	interact_ray.add_exception(self)
	capture_ray.add_exception(self)


func set_controls_enabled(value: bool) -> void:
	controls_enabled = value
	if not value:
		_clear_focus()
		_clear_capture_focus()


func set_photo_mode(value: bool) -> void:
	photo_mode = value
	if value:
		_clear_focus()
	else:
		_clear_capture_focus()


## Points the view at a world position (used by tests and cut-scene style helpers).
func look_at_point(world_pos: Vector3) -> void:
	var eye := head.global_position
	var dir := world_pos - eye
	if dir.length() < 0.001:
		return
	dir = dir.normalized()
	rotation.y = atan2(-dir.x, -dir.z)
	_pitch = asin(clampf(dir.y, -1.0, 1.0))
	head.rotation.x = _pitch


func teleport(pos: Vector3, yaw: float = 0.0, pitch: float = 0.0) -> void:
	global_position = pos
	rotation.y = yaw
	_pitch = pitch
	head.rotation.x = pitch
	velocity = Vector3.ZERO


func get_view_yaw_pitch() -> Vector2:
	return Vector2(rotation.y, _pitch)


## World-space transform the save system stores (feet position + view angles).
func get_save_transform() -> Transform3D:
	var t := Transform3D(Basis.from_euler(Vector3(_pitch, rotation.y, 0.0)), global_position)
	return t


# --- Input -------------------------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	if not controls_enabled or not look_enabled:
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var motion := event as InputEventMouseMotion
		var sens := mouse_sensitivity * (0.55 if photo_mode else 1.0)
		rotate_y(-motion.relative.x * sens)
		_pitch = clampf(_pitch - motion.relative.y * sens, deg_to_rad(GameSettings.PLAYER_PITCH_MIN_DEG), deg_to_rad(GameSettings.PLAYER_PITCH_MAX_DEG))
		head.rotation.x = _pitch
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("interact") and interaction_enabled and not photo_mode:
		if _focus != null and is_instance_valid(_focus) and _focus.can_interact():
			interact_requested.emit(_focus)
			get_viewport().set_input_as_handled()


# --- Simulation --------------------------------------------------------------

func _physics_process(delta: float) -> void:
	# While the camera is being raised the capture ray is blind for a few frames,
	# so holding F into a capture key press never fires an exposure on frame one.
	if photo_mode and capture_settle_frames > 0:
		capture_settle_frames -= 1
		_clear_focus()
		_clear_capture_focus()
		_settle_physics(delta)
		return
	if controls_enabled and movement_enabled and not photo_mode:
		_move(delta)
	else:
		# Bleed off horizontal velocity and settle on the floor.
		velocity.x = move_toward(velocity.x, 0.0, 20.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 20.0 * delta)
		if not is_on_floor():
			velocity.y -= GRAVITY * delta
		else:
			velocity.y = 0.0
		move_and_slide()

	if not controls_enabled:
		return
	if photo_mode:
		_update_capture_focus()
	elif interaction_enabled:
		_update_focus()
	else:
		_clear_focus()


func _move(delta: float) -> void:
	var input_vec := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var local_dir := Vector3(input_vec.x, 0.0, input_vec.y)
	var direction := (global_transform.basis * local_dir)
	direction.y = 0.0
	if direction.length() > 1.0:
		direction = direction.normalized()
	var sprinting := Input.is_action_pressed("sprint") and input_vec.length() > 0.1
	var max_speed := GameSettings.PLAYER_SPRINT_SPEED if sprinting else GameSettings.PLAYER_WALK_SPEED
	var target := direction * max_speed
	velocity.x = move_toward(velocity.x, target.x, GameSettings.PLAYER_ACCELERATION * delta)
	velocity.z = move_toward(velocity.z, target.z, GameSettings.PLAYER_ACCELERATION * delta)
	if is_on_floor():
		velocity.y = -0.5
	else:
		velocity.y -= GRAVITY * delta
	move_and_slide()
	_update_footsteps(delta)
	_update_head_bob(delta)


func _update_footsteps(delta: float) -> void:
	var planar_speed := Vector2(velocity.x, velocity.z).length()
	if planar_speed > 0.4 and is_on_floor():
		_step_timer -= delta * planar_speed
		if _step_timer <= 0.0:
			_step_timer = STEP_INTERVAL * 2.4
			AudioManager.play_step()


func _update_head_bob(delta: float) -> void:
	var planar_speed := Vector2(velocity.x, velocity.z).length()
	if planar_speed > 0.3 and is_on_floor():
		_bob_time += delta * planar_speed * 2.6
		var offset := sin(_bob_time * 2.0) * HEAD_BOB_AMOUNT
		head.position.y = lerpf(head.position.y, _base_eye_y + offset, 1.0 - exp(-12.0 * delta))
	else:
		head.position.y = lerpf(head.position.y, _base_eye_y, 1.0 - exp(-10.0 * delta))


func _process(delta: float) -> void:
	# FOV transitions: 72 walking, 50 through the viewfinder.
	var target_fov := GameSettings.CAMERA_FOV_NORMAL
	if photo_mode:
		target_fov = GameSettings.CAMERA_FOV_DEFAULT
	camera.fov = lerpf(camera.fov, target_fov, 1.0 - exp(-GameSettings.CAMERA_FOV_ENTER_SPEED * delta))


# --- Focus detection ---------------------------------------------------------

func _settle_physics(delta: float) -> void:
	# Bleed off horizontal velocity and settle on the floor (no walking, no focus).
	velocity.x = move_toward(velocity.x, 0.0, 20.0 * delta)
	velocity.z = move_toward(velocity.z, 0.0, 20.0 * delta)
	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	else:
		velocity.y = 0.0
	move_and_slide()


func _update_focus() -> void:
	if photo_mode:
		return
	interact_ray.force_raycast_update()
	var new_focus: Interactable = null
	if interact_ray.is_colliding():
		var col := interact_ray.get_collider()
		if col is Interactable and (col as Interactable).can_interact():
			new_focus = col as Interactable
	_set_focus(new_focus)


func _set_focus(target: Interactable) -> void:
	if target == _focus:
		return
	_focus = target
	focus_changed.emit(_focus)


func _clear_focus() -> void:
	_set_focus(null)


func get_focus() -> Interactable:
	return _focus


func _update_capture_focus() -> void:
	capture_ray.force_raycast_update()
	var new_id := ""
	if capture_ray.is_colliding():
		var col := capture_ray.get_collider()
		if col is CapturePoint:
			new_id = (col as CapturePoint).point_id
	if new_id != _capture_focus:
		_capture_focus = new_id
		capture_focus_changed.emit(_capture_focus)


func get_capture_focus() -> String:
	return _capture_focus


func _clear_capture_focus() -> void:
	if _capture_focus != "":
		_capture_focus = ""
		capture_focus_changed.emit("")


func get_camera() -> Camera3D:
	return camera
