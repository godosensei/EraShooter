
extends CharacterBody3D

var SPEED = 6.0
var JUMP_VELOCITY = 10.0
var gravity = 25.0
var mouse_sens = 0.01
var direction: Vector3 = Vector3.ZERO

@onready var head: Node3D = $Head
@onready var mesh: MeshInstance3D = $Mesh
@onready var camera_3d: Camera3D = $Head/Camera3D


func _enter_tree() -> void:
	# Assign authority based on player name (peer ID)
	set_multiplayer_authority(str(name).to_int())


func _ready() -> void:

	# Only the owner should capture the mouse
	if is_multiplayer_authority():
		Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	
	camera_3d.current = is_multiplayer_authority()

	# Give player a random color
	var material := mesh.get_active_material(0)

	if material:
		material = material.duplicate()
		mesh.set_surface_override_material(0, material)
		material.albedo_color = Color.from_hsv(randf(), 0.8, 0.9)


func _input(event: InputEvent) -> void:

	# Only the owner can control mouse movement
	if not is_multiplayer_authority():
		return

	if event is InputEventMouseMotion:
		head.rotation.x -= event.relative.y * mouse_sens
		head.rotation.x = clamp(head.rotation.x, -1.25, 1.5)

		rotation.y -= event.relative.x * mouse_sens


func _physics_process(delta: float) -> void:

	# Only the owner controls this player
	if not is_multiplayer_authority():
		return

	# Gravity
	if not is_on_floor():
		velocity.y -= gravity * delta

	# Jump
	if Input.is_action_just_pressed("jump") and is_on_floor():
		velocity.y = JUMP_VELOCITY

	# Movement input
	var input_dir := Input.get_vector("left","right","up","down")

	direction = (transform.basis *Vector3(input_dir.x, 0, input_dir.y)).normalized()

	if direction:
		velocity.x = direction.x * SPEED
		velocity.z = direction.z * SPEED
	else:
		velocity.x = move_toward(velocity.x, 0, SPEED)
		velocity.z = move_toward(velocity.z, 0, SPEED)

	move_and_slide()
