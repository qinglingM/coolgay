extends Node3D

func _ready():
	_spawn_grass()
	_spawn_flowers()

func _spawn_grass():
	var multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = PrismMesh.new() # Grass blades
	multimesh.mesh.size = Vector3(0.1, 0.4, 0.1)
	
	var mat = StandardMaterial3D.new()
	mat.albedo_color = Color(0.2, 0.35, 0.2)
	multimesh.mesh.material = mat
	
	var count = 1000
	multimesh.instance_count = count
	
	for i in range(count):
		var t = Transform3D()
		# Random Position on 100x100 floor
		var pos = Vector3(randf_range(-45, 45), 0.2, randf_range(-45, 45))
		# Random Rotation
		var rot = randf_range(0, TAU)
		t = t.translated(pos).rotated(Vector3.UP, rot)
		# Random Scale variation
		var s = randf_range(0.8, 1.5)
		t = t.scaled(Vector3(s, s, s))
		
		multimesh.set_instance_transform(i, t)
	
	var mmi = MultiMeshInstance3D.new()
	mmi.multimesh = multimesh
	add_child(mmi)

func _spawn_flowers():
	var multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = BoxMesh.new() # Flower heads
	multimesh.mesh.size = Vector3(0.15, 0.15, 0.15)
	
	var mat = StandardMaterial3D.new()
	mat.albedo_color = Color(0.9, 0.8, 0.2) # Yellow
	multimesh.mesh.material = mat
	
	var count = 50
	multimesh.instance_count = count
	
	for i in range(count):
		var t = Transform3D()
		var pos = Vector3(randf_range(-45, 45), 0.3, randf_range(-45, 45))
		t = t.translated(pos)
		multimesh.set_instance_transform(i, t)
		
	var mmi = MultiMeshInstance3D.new()
	mmi.multimesh = multimesh
	add_child(mmi)
