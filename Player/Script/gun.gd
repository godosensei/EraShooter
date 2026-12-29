extends Node3D



@export var player:CharacterBody3D

#Recoil
@export_group("Recoil")
@export var target_object : Node3D
@export var recoil_rotation_x : Curve
@export var recoil_rotation_z : Curve
@export var recoil_position_z : Curve
@export var recoil_amplitude := Vector3(1,1,1)
@export var lerp_speed : float = 10
@export var fire_rate : float = 0.1
@export var is_auto:bool = false
@export var flash: GPUParticles3D

var def_pos : Vector3
var def_rot : Vector3
var target_rot : Vector3
var target_pos : Vector3
var current_time : float
var time_since_last_shot : float = 0

#CameraShake
@export_group("CameraShake")
@export var camera: Camera3D 
@export var shake_duration: float = 0.5
@export var shake_magnitude_deg: float = 5.0 

var original_rotation: Vector3
var shake_time: float = 0.0
var shaking: bool = false


func _ready() -> void:
	
	set_multiplayer_authority(player.get_multiplayer_authority(), true)
#Recoil
	def_pos = target_object.position
	def_rot = target_object.rotation
	target_rot = target_object.rotation
	target_pos = Vector3.ZERO
	current_time = 1
#CameraShake
	if camera:
		original_rotation = camera.rotation_degrees
	else:
		push_warning("Camera not assigned!")


func _process(_delta: float) -> void:
	if is_multiplayer_authority():
		_Recoil(_delta)
		_CameraShake(_delta)



func _Recoil(delta):
	# Update recoil interpolation
	if is_multiplayer_authority():
		if current_time < 1:
			current_time += delta
			target_object.position.z = lerp(target_object.position.z, def_pos.z + target_pos.z, lerp_speed * delta)
			target_object.rotation.z = lerp(target_object.rotation.z, def_rot.z + target_rot.z, lerp_speed * delta)
			target_object.rotation.x = lerp(target_object.rotation.x, def_rot.x + target_rot.x, lerp_speed * delta)

			target_rot.z = recoil_rotation_z.sample(current_time) * recoil_amplitude.y
			target_rot.x = recoil_rotation_x.sample(current_time) * -recoil_amplitude.x
			target_pos.z = recoil_position_z.sample(current_time) * recoil_amplitude.z


		time_since_last_shot += delta

		if not is_auto:  # semi-auto
		# Fire once if clicked
			if Input.is_action_just_pressed("fire") and time_since_last_shot >= fire_rate:
				apply_recoil()
				time_since_last_shot = 0
			# Allow holding, but still respect fire_rate
			#elif Input.is_action_pressed("l-click") and time_since_last_shot >= fire_rate:
				#apply_recoil()
				#time_since_last_shot = 0

		else:  # auto
			if Input.is_action_pressed("fire") and time_since_last_shot >= fire_rate:
				apply_recoil()
				time_since_last_shot = 0

func apply_recoil():
	#shot.play()
	flash.restart()
	flash.emitting = true
	recoil_amplitude.y *= -1 if randf() > 0.5 else 1
	shake()

	# Reset recoil timers
	current_time = 0
	target_rot.z += recoil_rotation_z.sample(0) * recoil_amplitude.y
	target_rot.x += recoil_rotation_x.sample(0) * -recoil_amplitude.x
	target_pos.z += recoil_position_z.sample(0) * recoil_amplitude.z
	show_flash.rpc()

func _CameraShake(delta):
	if shaking and camera:
		shake_time -= delta
		if shake_time <= 0:
			shaking = false
			camera.rotation_degrees = original_rotation
		else:
			# Random rotation offset
			var offset = Vector3(
				randf_range(-shake_magnitude_deg, shake_magnitude_deg),
				randf_range(-shake_magnitude_deg, shake_magnitude_deg),
				randf_range(-shake_magnitude_deg, shake_magnitude_deg)
			)
			# Fade out over time
			var factor = shake_time / shake_duration
			camera.rotation_degrees = original_rotation + offset * factor

# Call this to trigger shake
func shake():
	if camera:
		shaking = true
		shake_time = shake_duration
		original_rotation = camera.rotation_degrees

@rpc("call_remote", "unreliable")
func show_flash():
	flash.restart()
	flash.emitting = true
