
extends CharacterBody3D

var SPEED = 6.0
var JUMP_VELOCITY = 10.0
var gravity = 25.0
var mouse_sens = 0.01
var health = 100

var direction: Vector3 = Vector3.ZERO
var def_weapon_holder_pos : Vector3
var mouse_input : Vector2


@export var cam_rotation_amount : float = 1
@export var cam_tilt_amount : float = 1
@export_group("sway")
@export var weapon_holder : Node3D
@export var weapon_sway_amount : float = 5
@export var weapon_rotation_amount : float = 1
@export var weapon_tilt_amount : float = 1
@export var invert_weapon_sway : bool = false

@export_group("bob")
@export var bob_amount : float = 0.01
@export var bob_freq : float = 0.01
@export var walk_bob_amount : float = 0.01
@export var walk_bob_freq : float = 0.01
@export var sprint_bob_amount : float = 0.01
@export var sprint_bob_freq : float = 0.02
@export var sprint_gun_rotation = Vector3()
@export var gun : Node3D


@onready var head: Node3D = $Head
@onready var mesh: MeshInstance3D = $Mesh
@onready var camera: Camera3D = $Head/Camera3D
@onready var ray_cast_3d: RayCast3D = $Head/Camera3D/RayCast3D
@onready var health_label: Label3D = $HealthLabel


func _enter_tree() -> void:
	# Assign authority based on player name (peer ID)
	set_multiplayer_authority(str(name).to_int())


func _ready() -> void:

	# Only the owner should capture the mouse
	if is_multiplayer_authority():
		Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
		def_weapon_holder_pos = weapon_holder.position
	# Assigning Random color to each player
		var material := mesh.get_active_material(0)
		
		if material:
			material = material.duplicate()
			mesh.set_surface_override_material(0, material)
			material.albedo_color = Color.from_hsv(randf(), 0.8, 0.9)
	
	
	camera.current = is_multiplayer_authority()





func _input(event: InputEvent) -> void:

	# Only the owner can control mouse movement
	if not is_multiplayer_authority():
		return

	if event is InputEventMouseMotion:
		mouse_input = event.relative * mouse_sens
		head.rotation.x -= event.relative.y * mouse_sens
		head.rotation.x = clamp(head.rotation.x, -1.25, 1.5)

		rotation.y -= event.relative.x * mouse_sens


func _physics_process(delta: float) -> void:

	# Only the owner controls this player
	if not is_multiplayer_authority():
		return

	


	if health <=0:
		position = Vector3(0,1,0)
		health = 100
		
	health_label.text = str(health)
	# Gravity
	if not is_on_floor():
		velocity.y -= gravity * delta

	if Input.is_action_just_pressed("fire"):
		_damage()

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

	cam_tilt(input_dir.x, delta)
	weapon_tilt(input_dir.x, delta)
	weapon_sway(delta)
	_weapon_bob(velocity.length(),delta)


	move_and_slide()


func _damage():
	#if health>0:
	#	health-=20
	if is_multiplayer_authority():
		if ray_cast_3d.is_colliding():
			var target = ray_cast_3d.get_collider()
			if target.is_in_group("player"):
				if target.health>0:
					target.health -=1

func weapon_sway(delta):
	mouse_input = lerp(mouse_input, Vector2.ZERO, 10 * delta)

	weapon_holder.rotation.x = lerp(
		weapon_holder.rotation.x,
		mouse_input.y * weapon_rotation_amount,
		10 * delta
	)

	weapon_holder.rotation.y = lerp(
		weapon_holder.rotation.y,
		mouse_input.x * weapon_rotation_amount,
		10 * delta
	)


func cam_tilt(input_x, delta):
	if camera:
		camera.rotation.z = lerp(
			camera.rotation.z,
			-input_x * cam_tilt_amount,
			10 * delta
		)


func weapon_tilt(input_x, delta):
	if weapon_holder:
		weapon_holder.rotation.z = lerp(
			weapon_holder.rotation.z,
			-input_x * weapon_tilt_amount,
			10 * delta
		)

func _weapon_bob(vel : float, delta):
	if weapon_holder and not Input.is_action_pressed("fire"):
		if vel > 0 and is_on_floor():

			weapon_holder.position.y = lerp(weapon_holder.position.y, def_weapon_holder_pos.y + sin(Time.get_ticks_msec() * bob_freq) * bob_amount, 10 * delta)
			weapon_holder.position.x = lerp(weapon_holder.position.x, def_weapon_holder_pos.x + sin(Time.get_ticks_msec() * bob_freq * 0.5) * bob_amount, 10 * delta)
			
		else:
			weapon_holder.position.y = lerp(weapon_holder.position.y, def_weapon_holder_pos.y + sin(Time.get_ticks_msec() * 0.003) * 0.003, 10 * delta)
			#weapon_holder.position.y = lerp(weapon_holder.position.y, def_weapon_holder_pos.y, 10 * delta)
			weapon_holder.position.x = lerp(weapon_holder.position.x, def_weapon_holder_pos.x, 10 * delta)
