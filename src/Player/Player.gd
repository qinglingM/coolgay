extends CharacterBody3D

const SPEED = 5.0
const JUMP_VELOCITY = 4.5
const SENSITIVITY = 0.003
const LERP_VAL = 0.15

# Get the gravity from the project settings to be synced with RigidBody nodes.
var gravity = ProjectSettings.get_setting("physics/3d/default_gravity")

@onready var camera_pivot = $CameraPivot
@onready var visuals = $Visuals

# Animation Nodes
@onready var leg_l = $Visuals/Body/Hip_L/Leg_L
@onready var leg_r = $Visuals/Body/Hip_R/Leg_R
@onready var arm_l = $Visuals/Body/Shoulder_L/Arm_L
@onready var arm_r = $Visuals/Body/Shoulder_R/Arm_R
@onready var head = $Visuals/Body/Neck/Head

var anim_time = 0.0
# Camera rotation state
var _cam_rot_h = 0.0
var _cam_rot_v = 0.0

func _ready():
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	# Detach camera rotation from player rotation
	camera_pivot.set_as_top_level(true)

func _unhandled_input(event):
	if event is InputEventMouseMotion:
		# Update rotation values
		_cam_rot_h -= event.relative.x * SENSITIVITY
		_cam_rot_v -= event.relative.y * SENSITIVITY
		_cam_rot_v = clamp(_cam_rot_v, -PI/2, PI/4)
		
		# Apply rotation precisely (Y then X, Z is always 0)
		camera_pivot.rotation = Vector3(0, _cam_rot_h, 0)
		camera_pivot.rotation.x = _cam_rot_v
	
	if event.is_action_pressed("ui_cancel"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _physics_process(delta):
	# Sync Camera Position to Player (Since it's top_level now)
	camera_pivot.global_position = global_position + Vector3(0, 1.5, 0) # Offset for head height

	# Add the gravity.
	if not is_on_floor():
		velocity.y -= gravity * delta

	# Handle Jump.
	if (Input.is_action_just_pressed("ui_accept") or Input.is_physical_key_pressed(KEY_SPACE)) and is_on_floor():
		velocity.y = JUMP_VELOCITY

	# Get the input direction relative to Camera
	# Support both Arrow Keys (UI actions) and WASD (Physical Keys)
	var input_dir = Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	
	if Input.is_physical_key_pressed(KEY_W): input_dir.y -= 1
	if Input.is_physical_key_pressed(KEY_S): input_dir.y += 1
	if Input.is_physical_key_pressed(KEY_A): input_dir.x -= 1
	if Input.is_physical_key_pressed(KEY_D): input_dir.x += 1
	
	# Normalize to prevent fast diagonal movement
	if input_dir.length() > 1.0:
		input_dir = input_dir.normalized()
		
	var direction = Vector3.ZERO
	
	if input_dir != Vector2.ZERO:
		# Calculate direction based on Camera Pivot's Y rotation
		direction = (camera_pivot.global_transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
		direction.y = 0 # Keep movement flat
		
		# Rotate Player Model to face movement direction
		# Correction: Add PI (180 degrees) because the model might be facing Backwards relative to Z
		var target_angle = atan2(direction.x, direction.z) + PI
		rotation.y = lerp_angle(rotation.y, target_angle, 10.0 * delta)
	
	if direction:
		velocity.x = direction.x * SPEED
		velocity.z = direction.z * SPEED
		
		# Procedural Walk Animation
		anim_time += delta * 15.0
		var limb_angle = sin(anim_time) * 0.8
		
		# Legs Swing
		leg_l.rotation.x = lerp(leg_l.rotation.x, limb_angle, LERP_VAL)
		leg_r.rotation.x = lerp(leg_r.rotation.x, -limb_angle, LERP_VAL)
		
		# Arms Swing (Opposite to legs)
		arm_l.rotation.x = lerp(arm_l.rotation.x, -limb_angle * 0.8, LERP_VAL)
		arm_r.rotation.x = lerp(arm_r.rotation.x, limb_angle * 0.8, LERP_VAL)
		
		# Head Bob
		head.position.y = lerp(head.position.y, 0.5 + abs(sin(anim_time * 2)) * 0.02, LERP_VAL)
		
	else:
		velocity.x = move_toward(velocity.x, 0, SPEED)
		velocity.z = move_toward(velocity.z, 0, SPEED)
		
		# Return to Idle
		leg_l.rotation.x = lerp(leg_l.rotation.x, 0.0, LERP_VAL)
		leg_r.rotation.x = lerp(leg_r.rotation.x, 0.0, LERP_VAL)
		arm_l.rotation.x = lerp(arm_l.rotation.x, 0.0, LERP_VAL)
		arm_r.rotation.x = lerp(arm_r.rotation.x, 0.0, LERP_VAL)

	move_and_slide()
