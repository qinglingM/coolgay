extends Node3D

# Materials
var mat_skin = StandardMaterial3D.new()
var mat_shirt = StandardMaterial3D.new()
var mat_pants = StandardMaterial3D.new()
var mat_joint = StandardMaterial3D.new() # Dark color for joints

func _ready():
	mat_skin.albedo_color = Color(0.96, 0.8, 0.65)
	mat_shirt.albedo_color = Color(0.2, 0.4, 0.8)
	mat_pants.albedo_color = Color(0.15, 0.15, 0.2)
	mat_joint.albedo_color = Color(0.1, 0.1, 0.1)

func build_skeleton(parent_node: Node3D) -> Dictionary:
	var bones = {}
	
	# --- ROOT ---
	var hips = _create_bone(parent_node, "Hips", Vector3(0, 1.0, 0), Vector3(0.35, 0.15, 0.25), mat_pants)
	bones["Hips"] = hips
	
	# --- SPINE (3 Segments) ---
	var spine1 = _create_bone(hips, "Spine1", Vector3(0, 0.15, 0), Vector3(0.3, 0.15, 0.2), mat_shirt) # Waist
	var spine2 = _create_bone(spine1, "Spine2", Vector3(0, 0.15, 0), Vector3(0.32, 0.15, 0.22), mat_shirt) # Chest Lower
	var spine3 = _create_bone(spine2, "Spine3", Vector3(0, 0.15, 0), Vector3(0.35, 0.2, 0.25), mat_shirt) # Chest Upper
	bones["Spine1"] = spine1
	bones["Spine2"] = spine2
	bones["Spine3"] = spine3
	
	# --- HEAD & NECK ---
	var neck = _create_bone(spine3, "Neck", Vector3(0, 0.2, 0), Vector3(0.1, 0.1, 0.1), mat_skin)
	var head = _create_bone(neck, "Head", Vector3(0, 0.15, 0), Vector3(0.25, 0.3, 0.28), mat_skin)
	bones["Head"] = head
	
	# Eyes - MOVED TO OPPOSITE SIDE (Back of head becomes face)
	# Previous Z was -0.14. New Z is 0.14.
	_create_detail(head, Vector3(0.08, 0.05, 0.14), Vector3(0.06, 0.03, 0.02), Color.WHITE)
	_create_detail(head, Vector3(-0.08, 0.05, 0.14), Vector3(0.06, 0.03, 0.02), Color.WHITE)
	
	# --- LEGS ---
	bones["LegL"] = _build_leg(hips, "L", Vector3(0.12, -0.1, 0))
	bones["LegR"] = _build_leg(hips, "R", Vector3(-0.12, -0.1, 0))
	
	# --- ARMS ---
	bones["ArmL"] = _build_arm(spine3, "L", Vector3(0.2, 0.1, 0))
	bones["ArmR"] = _build_arm(spine3, "R", Vector3(-0.2, 0.1, 0))
	
	return bones

func _build_leg(parent, side, pos) -> Dictionary:
	var parts = {}
	var thigh = _create_bone(parent, "Thigh"+side, pos, Vector3(0.15, 0.4, 0.15), mat_pants)
	# Pivot adjustment for hip
	thigh.position.y -= 0.1
	
	var knee = _create_bone(thigh, "Knee"+side, Vector3(0, -0.4, 0), Vector3(0.12, 0.12, 0.12), mat_joint)
	var calf = _create_bone(knee, "Calf"+side, Vector3(0, -0.1, 0), Vector3(0.12, 0.35, 0.12), mat_pants)
	var ankle = _create_bone(calf, "Ankle"+side, Vector3(0, -0.35, 0), Vector3(0.1, 0.08, 0.1), mat_joint)
	var foot = _create_bone(ankle, "Foot"+side, Vector3(0, -0.05, 0.05), Vector3(0.13, 0.1, 0.2), mat_pants)
	var toes = _create_bone(foot, "Toes"+side, Vector3(0, 0, -0.1), Vector3(0.13, 0.08, 0.1), mat_pants)
	
	parts["Thigh"] = thigh
	parts["Calf"] = calf
	parts["Foot"] = foot
	parts["Toes"] = toes
	return parts

func _build_arm(parent, side, pos) -> Dictionary:
	var parts = {}
	var clavicle = _create_bone(parent, "Clavicle"+side, pos, Vector3(0.15, 0.08, 0.1), mat_shirt)
	var shoulder = _create_bone(clavicle, "Shoulder"+side, Vector3(0.1 if side=="L" else -0.1, 0, 0), Vector3(0.12, 0.12, 0.12), mat_joint)
	var upper = _create_bone(shoulder, "UpperArm"+side, Vector3(0, -0.1, 0), Vector3(0.1, 0.25, 0.1), mat_skin)
	var elbow = _create_bone(upper, "Elbow"+side, Vector3(0, -0.25, 0), Vector3(0.09, 0.09, 0.09), mat_joint)
	var lower = _create_bone(elbow, "Forearm"+side, Vector3(0, -0.1, 0), Vector3(0.09, 0.22, 0.09), mat_skin)
	var wrist = _create_bone(lower, "Wrist"+side, Vector3(0, -0.22, 0), Vector3(0.08, 0.05, 0.08), mat_joint)
	var palm = _create_bone(wrist, "Palm"+side, Vector3(0, -0.05, 0), Vector3(0.08, 0.1, 0.04), mat_skin)
	
	parts["Clavicle"] = clavicle
	parts["Upper"] = upper
	parts["Forearm"] = lower
	parts["Hand"] = palm
	
	# Fingers (5 fingers per hand)
	parts["Fingers"] = []
	var start_x = 0.04 if side=="L" else -0.04
	var step_x = -0.02 if side=="L" else 0.02
	
	for i in range(5):
		var f_name = "Finger" + str(i)
		var f_pos = Vector3(start_x + (i * step_x), -0.1, 0)
		# Thumb is special
		if i == 4: f_pos = Vector3(start_x + (i*step_x*0.5), -0.05, 0.03)
		
		var p1 = _create_bone(palm, f_name+"_1", f_pos, Vector3(0.015, 0.04, 0.015), mat_skin)
		var p2 = _create_bone(p1, f_name+"_2", Vector3(0, -0.04, 0), Vector3(0.012, 0.03, 0.012), mat_skin)
		var p3 = _create_bone(p2, f_name+"_3", Vector3(0, -0.03, 0), Vector3(0.01, 0.025, 0.01), mat_skin)
		parts["Fingers"].append([p1, p2, p3])

	return parts

func _create_bone(parent, name, pos, size, material) -> Node3D:
	var joint = Node3D.new()
	joint.name = name
	joint.position = pos
	parent.add_child(joint)
	
	var mesh = MeshInstance3D.new()
	mesh.mesh = BoxMesh.new()
	mesh.mesh.size = size
	mesh.material_override = material
	
	# Offset mesh so pivot is at the top/start of the bone
	mesh.position.y = -size.y / 2.0
	if name.contains("Head"): mesh.position.y = size.y / 2.0 # Head pivot at bottom
	if name.contains("Foot"): mesh.position.y = 0; mesh.position.z = size.z / 2.0
	
	joint.add_child(mesh)
	return joint

func _create_detail(parent, pos, size, color):
	var mesh = MeshInstance3D.new()
	mesh.mesh = BoxMesh.new()
	mesh.mesh.size = size
	var mat = StandardMaterial3D.new()
	mat.albedo_color = color
	mesh.material_override = mat
	mesh.position = pos
	parent.add_child(mesh)
