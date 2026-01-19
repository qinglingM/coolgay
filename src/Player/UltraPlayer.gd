extends CharacterBody3D

const SPEED = 10.0
const JUMP_VELOCITY = 6.0
const SENSITIVITY = 0.003

var gravity = ProjectSettings.get_setting("physics/3d/default_gravity")
var bio_gen = preload("res://src/Player/BioGenerator.gd").new()

@onready var camera_pivot = $CameraPivot
@onready var visuals_root = $Visuals

# Skeleton Cache
var bones = {}
var anim_time = 0.0

func _ready():
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	camera_pivot.set_as_top_level(true)
	bio_gen._ready() # Init materials
	
	# Build the skeleton at runtime!
	bones = bio_gen.build_skeleton(visuals_root)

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
	camera_pivot.global_position = global_position + Vector3(0, 1.7, 0)

	if not is_on_floor():
		velocity.y -= gravity * delta

	if Input.is_physical_key_pressed(KEY_SPACE) and is_on_floor():
		velocity.y = JUMP_VELOCITY

	# Input
	var raw_input = Vector2.ZERO
	if Input.is_physical_key_pressed(KEY_W): raw_input.y -= 1
	if Input.is_physical_key_pressed(KEY_S): raw_input.y += 1
	if Input.is_physical_key_pressed(KEY_A): raw_input.x -= 1
	if Input.is_physical_key_pressed(KEY_D): raw_input.x += 1
	
	var direction = Vector3.ZERO
	if raw_input.length() > 0:
		var cam_basis = camera_pivot.global_transform.basis
		direction = (cam_basis * Vector3(raw_input.x, 0, raw_input.y)).normalized()
		direction.y = 0
		
		# Rotate Character
		# Fix: REMOVED "+ PI". Now Z+ (Eyes) will face the movement direction.
		var target_angle = atan2(direction.x, direction.z)
		visuals_root.rotation.y = lerp_angle(visuals_root.rotation.y, target_angle, 10.0 * delta)

	# --- NEXT-GEN PROCEDURAL ANIMATION ---
	anim_time += delta * 12.0
	
	# 1. Base Motion
	var swing = sin(anim_time)
	var cos_swing = cos(anim_time)
	var is_moving = direction.length() > 0.1
	
	if not is_moving:
		swing = 0
		cos_swing = 1
		anim_time = 0
	
	# 2. Spine Logic (Snake-like motion)
	var spine_rot = swing * 0.1
	
	# IMPROVED WALK: Hip Sway (Sexy/Natural Walk)
	# Roll hips (Z axis) based on weight shift
	bones["Hips"].rotation.z = swing * 0.05 
	# Twist hips (Y axis) opposite to chest
	bones["Hips"].rotation.y = swing * 0.15 
	
	bones["Spine1"].rotation.y = spine_rot
	bones["Spine2"].rotation.y = spine_rot * 0.8
	bones["Spine3"].rotation.y = spine_rot * 0.5
	bones["Head"].rotation.y = -spine_rot * 1.5 # Stabilize head more
	
	# 3. Arms (Including Clavicles)
	_animate_arm(bones["ArmL"], -swing, delta)
	_animate_arm(bones["ArmR"], swing, delta)
	
	# 4. Legs (Including Toes)
	_animate_leg(bones["LegL"], swing, delta)
	_animate_leg(bones["LegR"], -swing, delta)
	
	# 5. Special F Action (Thrust)
	if Input.is_physical_key_pressed(KEY_F):
		_do_special_action(delta)
	else:
		# --- AUTO RESET (Recovery from F Action) ---
		# Smoothly return hips and spine to neutral if F is released
		bones["Hips"].position.z = lerp(bones["Hips"].position.z, 0.0, 0.1)
		bones["Hips"].position.y = lerp(bones["Hips"].position.y, 1.0, 0.1)
		bones["Hips"].rotation.x = lerp_angle(bones["Hips"].rotation.x, 0.0, 0.1)
		
		bones["Spine1"].rotation.x = lerp_angle(bones["Spine1"].rotation.x, 0.0, 0.1)
		bones["Spine2"].rotation.x = lerp_angle(bones["Spine2"].rotation.x, 0.0, 0.1)
		bones["Spine3"].rotation.x = lerp_angle(bones["Spine3"].rotation.x, 0.0, 0.1)
		bones["Head"].rotation.x = lerp_angle(bones["Head"].rotation.x, 0.0, 0.1)
		
		# If standing still, also reset arms heavily (override walking drift)
		if not is_moving:
			for arm in [bones["ArmL"], bones["ArmR"]]:
				arm["Upper"].rotation.x = lerp_angle(arm["Upper"].rotation.x, 0.0, 0.1)
				arm["Forearm"].rotation.x = lerp_angle(arm["Forearm"].rotation.x, 0.0, 0.1)
				arm["Hand"].rotation.x = lerp_angle(arm["Hand"].rotation.x, 0.0, 0.1)

	# Apply Velocity
	if direction:
		velocity.x = direction.x * SPEED
		velocity.z = direction.z * SPEED
	else:
		velocity.x = move_toward(velocity.x, 0, SPEED)
		velocity.z = move_toward(velocity.z, 0, SPEED)

	move_and_slide()

func _animate_arm(arm_dict, swing, delta):
	# Clavicle breathing/moving
	arm_dict["Clavicle"].rotation.z = abs(swing) * 0.05 
	
	# Upper arm swing
	arm_dict["Upper"].rotation.x = swing * 0.6
	
	# FIX: Elbow should bend FORWARD (Inverted from previous)
	# Assuming Positive X is "Back" and Negative X is "Forward"
	arm_dict["Forearm"].rotation.x = -abs(swing) * 0.4 - 0.2
	
	# Wrist relax
	arm_dict["Hand"].rotation.x = swing * 0.2
	
	# Fingers relax wave
	var fingers = arm_dict["Fingers"]

	for i in range(5):
		var f_bones = fingers[i]
		var curl = sin(anim_time + i) * 0.1 + 0.1
		f_bones[0].rotation.x = curl
		f_bones[1].rotation.x = curl
		f_bones[2].rotation.x = curl

func _animate_leg(leg_dict, swing, delta):
	leg_dict["Thigh"].rotation.x = swing * 0.6
	
	# Knee IK approximation
	if swing > 0: # Leg raising
		leg_dict["Calf"].rotation.x = swing * 0.8
		leg_dict["Toes"].rotation.x = 0.2 # Point toes up
	else: # Leg planting/pushing
		leg_dict["Calf"].rotation.x = 0
		# Toe push-off logic
		if swing < -0.5:
			leg_dict["Foot"].rotation.x = 0.4 # Lift heel
			leg_dict["Toes"].rotation.x = -0.4 # Bend toes
		else:
			leg_dict["Foot"].rotation.x = 0
			leg_dict["Toes"].rotation.x = 0

func _do_special_action(delta):
	# The "Thrust" Action - REMASTERED "VIVID" VERSION
	# Concept: Pelvic Tilt + Spine Wave
	
	var speed = 40.0 # High frequency
	var t = Time.get_ticks_msec() / speed
	var power = sin(t)
	var abs_power = abs(power)
	
	# 1. PELVIS (The Engine)
	# Thrust forward significantly
	bones["Hips"].position.z = power * 0.35 
	# Dip down at the extreme points (bounce)
	bones["Hips"].position.y = 1.0 - abs_power * 0.15
	# ROTATION: Tilt pelvis up sharply when thrusting forward (Anterior/Posterior tilt)
	bones["Hips"].rotation.x = power * 0.6 
	
	# 2. SPINE (The Whip)
	# Counter-rotate spine to keep chest relatively upright but arch the lower back
	# Creates the "flexible waist" look
	bones["Spine1"].rotation.x = -power * 0.4
	bones["Spine2"].rotation.x = -power * 0.3
	bones["Spine3"].rotation.x = -power * 0.2
	
	# Head stabilization (Keep eyes on target)
	bones["Head"].rotation.x = -power * 0.2
	
	# 3. LEGS (The Suspension)
	# Deep knee bends to support the thrust
	var knee_bend = 0.5 + power * 0.5 # Oscillate
	
	for leg in [bones["LegL"], bones["LegR"]]:
		leg["Thigh"].rotation.x = -0.5 + power * 0.2 # Thighs move opposite to hips
		leg["Calf"].rotation.x = 1.0 + power * 0.5  # Knees buckle
		leg["Foot"].rotation.x = -0.5 # Keep feet planted
	
	# 4. ARMS (The Grip -> Remastered to "Swing")
	# Motion: "Slightly bent forward" <-> "Slightly bent back & down"
	
	for arm in [bones["ArmL"], bones["ArmR"]]:
		# Clavicles shrug slightly
		arm["Clavicle"].rotation.z = 0.05 
		
		# Swing Logic
		# power = 1.0 (Thrust Forward) -> Arms Back (Counter balance)
		# power = -1.0 (Retract) -> Arms Forward
		
		# Upper Arm: Range from 0.6 (Forward) to -0.6 (Back)
		arm["Upper"].rotation.x = -power * 0.7 - 0.2
		arm["Upper"].rotation.z = 0.1 if arm == bones["ArmL"] else -0.1 # Keep close to body
		
		# Forearm: Always slightly bent
		# When Forward: Bent more (1.0)
		# When Back: Straighter (0.2)
		arm["Forearm"].rotation.x = 0.6 - power * 0.4
		
		# Hands
		arm["Hand"].rotation.x = power * 0.5
		
		# Fingers: Dynamic Grip (Clench on thrust)
		var clench = 0.5 + power * 1.0
		for f in arm["Fingers"]:
			f[0].rotation.x = clench
			f[1].rotation.x = clench
