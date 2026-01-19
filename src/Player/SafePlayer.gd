extends CharacterBody3D

const SPEED = 8.0
const JUMP_VELOCITY = 6.0
const SENSITIVITY = 0.003

var gravity = ProjectSettings.get_setting("physics/3d/default_gravity")

@onready var camera_pivot = $CameraPivot
@onready var visuals = $Visuals

func _ready():
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	camera_pivot.set_as_top_level(true)

func _unhandled_input(event):
	if event is InputEventMouseMotion:
		camera_pivot.rotation.y -= event.relative.x * SENSITIVITY
		camera_pivot.rotation.x -= event.relative.y * SENSITIVITY
		camera_pivot.rotation.x = clamp(camera_pivot.rotation.x, -PI/2, PI/4)
		camera_pivot.rotation.z = 0 
	
	if event.is_action_pressed("ui_cancel"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _physics_process(delta):
	# Camera Follow
	camera_pivot.global_position = global_position + Vector3(0, 1.5, 0)

	if not is_on_floor():
		velocity.y -= gravity * delta

	if Input.is_action_just_pressed("ui_accept") or Input.is_physical_key_pressed(KEY_SPACE):
		if is_on_floor():
			velocity.y = JUMP_VELOCITY

	# WASD Movement
	var input_dir = Vector2.ZERO
	if Input.is_physical_key_pressed(KEY_W): input_dir.y -= 1
	if Input.is_physical_key_pressed(KEY_S): input_dir.y += 1
	if Input.is_physical_key_pressed(KEY_A): input_dir.x -= 1
	if Input.is_physical_key_pressed(KEY_D): input_dir.x += 1
	
	var direction = Vector3.ZERO
	if input_dir.length() > 0:
		input_dir = input_dir.normalized()
		# Move relative to camera look
		var cam_basis = camera_pivot.global_transform.basis
		direction = (cam_basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
		direction.y = 0
		
		# Rotate visual body to face movement
		var target_angle = atan2(direction.x, direction.z)
		visuals.rotation.y = lerp_angle(visuals.rotation.y, target_angle, 15.0 * delta)

	if direction:
		velocity.x = direction.x * SPEED
		velocity.z = direction.z * SPEED
	else:
		velocity.x = move_toward(velocity.x, 0, SPEED)
		velocity.z = move_toward(velocity.z, 0, SPEED)

	move_and_slide()
