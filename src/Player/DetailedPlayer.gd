extends CharacterBody3D

const SPEED = 8.0
const JUMP_VELOCITY = 6.0
const SENSITIVITY = 0.003

var gravity = ProjectSettings.get_setting("physics/3d/default_gravity")

@onready var camera_pivot = $CameraPivot
@onready var visuals = $Visuals
@onready var debug_label = $DebugLabel

# Animation Bones
@onready var head = $Visuals/Torso/Neck/Head
@onready var arm_l = $Visuals/Torso/ShoulderL/ArmL
@onready var arm_r = $Visuals/Torso/ShoulderR/ArmR
@onready var leg_l = $Visuals/HipL/ThighL
@onready var leg_r = $Visuals/HipR/ThighR
@onready var calf_l = $Visuals/HipL/ThighL/KneeL/CalfL
@onready var calf_r = $Visuals/HipR/ThighR/KneeR/CalfR

var anim_time = 0.0
var thrust_timer = 0.0 # Timer for the special action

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
	# Camera Sync
	camera_pivot.global_position = global_position + Vector3(0, 1.6, 0)

	# Gravity
	if not is_on_floor():
		velocity.y -= gravity * delta

	# Jump
	if Input.is_physical_key_pressed(KEY_SPACE) and is_on_floor():
		velocity.y = JUMP_VELOCITY

	# --- RAW INPUT DEBUGGING ---
	var raw_input = Vector2.ZERO
	if Input.is_physical_key_pressed(KEY_W): raw_input.y -= 1
	if Input.is_physical_key_pressed(KEY_S): raw_input.y += 1
	if Input.is_physical_key_pressed(KEY_A): raw_input.x -= 1
	if Input.is_physical_key_pressed(KEY_D): raw_input.x += 1
	
	# SIMPLIFIED MOVEMENT (Camera-Independent for Test)
	# Pressing W moves you NORTH (Z-), S moves SOUTH (Z+)
	var direction = Vector3(raw_input.x, 0, raw_input.y).normalized()
	
	# --- SPECIAL ACTION: AIR THRUST (Press F) ---
	if Input.is_physical_key_pressed(KEY_F):
		thrust_timer += delta * 25.0 # High speed
		var thrust = sin(thrust_timer)
		
		# Pelvis thrust (Move visuals forward/back)
		visuals.position.z = thrust * 0.15
		visuals.position.y = 0.14 + abs(thrust) * 0.05 # Bounce up/down
		
		# Lean back
		visuals.rotation.x = -0.2 # Lean torso back slightly
		
		# Arms up
		arm_l.rotation.x = PI * 0.8 # Hands up
		arm_r.rotation.x = PI * 0.8
		
		# Legs bent (squatting slightly)
		leg_l.rotation.x = -0.4
		calf_l.rotation.x = 0.8
		leg_r.rotation.x = -0.4
		calf_r.rotation.x = 0.8
		
		# Update debug label to show status
		if debug_label: debug_label.text = "ACTION: THRUSTING!"
		
		# Skip normal walk animation
		move_and_slide()
		return 

	# Reset thrust offsets when F is released
	visuals.position.z = lerp(visuals.position.z, 0.0, 0.2)
	visuals.position.y = lerp(visuals.position.y, 0.14, 0.2)
	visuals.rotation.x = lerp(visuals.rotation.x, 0.0, 0.2)
	
	# Rotate visuals if moving
	if direction.length() > 0.1:
		# Use Camera basis properly to rotate direction
		var cam_basis = camera_pivot.global_transform.basis
		direction = (cam_basis * Vector3(raw_input.x, 0, raw_input.y)).normalized()
		direction.y = 0
		
		var target_angle = atan2(direction.x, direction.z) + PI
		visuals.rotation.y = lerp_angle(visuals.rotation.y, target_angle, 15.0 * delta)
		
		# --- WALK ANIMATION (RESTORED) ---
		anim_time += delta * 12.0
		var swing = sin(anim_time)
		
		# Arms
		arm_l.rotation.x = -swing * 0.8
		arm_r.rotation.x = swing * 0.8
		
		# Legs & Knees
		leg_l.rotation.x = swing * 0.6
		if swing > 0: calf_l.rotation.x = swing * 0.8
		else: calf_l.rotation.x = 0
			
		leg_r.rotation.x = -swing * 0.6
		if swing < 0: calf_r.rotation.x = -swing * 0.8
		else: calf_r.rotation.x = 0
			
		# Head Bob
		head.position.y = 0.25 + abs(sin(anim_time * 2)) * 0.01
	
	if direction:
		velocity.x = direction.x * SPEED
		velocity.z = direction.z * SPEED
	else:
		velocity.x = move_toward(velocity.x, 0, SPEED)
		velocity.z = move_toward(velocity.z, 0, SPEED)
		
		# Reset Pose (Idle)
		anim_time = 0
		arm_l.rotation.x = lerp(arm_l.rotation.x, 0.0, 0.2)
		arm_r.rotation.x = lerp(arm_r.rotation.x, 0.0, 0.2)
		leg_l.rotation.x = lerp(leg_l.rotation.x, 0.0, 0.2)
		leg_r.rotation.x = lerp(leg_r.rotation.x, 0.0, 0.2)
		calf_l.rotation.x = lerp(calf_l.rotation.x, 0.0, 0.2)
		calf_r.rotation.x = lerp(calf_r.rotation.x, 0.0, 0.2)
		head.position.y = lerp(head.position.y, 0.25, 0.1)

	move_and_slide()
	
	# --- UPDATE DEBUG LABEL ---
	if debug_label:
		debug_label.text = "In: %s\nVel: %.1v\nFloor: %s\nPos: %.1v" % [
			raw_input, 
			velocity, 
			is_on_floor(),
			global_position
		]
