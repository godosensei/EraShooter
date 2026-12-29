
extends Node3D

const PLAYER = preload("uid://yhq6uxhhpuxe")


@onready var canvas_layer: CanvasLayer = $CanvasLayer
@onready var multiplayer_spawner: MultiplayerSpawner = $MultiplayerSpawner

var players: Array[CharacterBody3D] = []


func _ready() -> void:
	Networking.host_created.connect(on_host_created)

	multiplayer_spawner.spawn_path = NodePath("..")
	multiplayer_spawner.add_spawnable_scene(PLAYER.resource_path)

	multiplayer_spawner.spawned.connect(_on_multiplayer_spawner_spawned)


func on_host_created() -> void:
	print("Host created!")

	# Spawn host's own player
	spawn_player(multiplayer.get_unique_id())

	# Listen for new players
	if not multiplayer.peer_connected.is_connected(spawn_player):
		multiplayer.peer_connected.connect(spawn_player)

	if not multiplayer.peer_disconnected.is_connected(remove_player):
		multiplayer.peer_disconnected.connect(remove_player)


func spawn_player(peer_id: int) -> void:
	print("Spawning player: ", peer_id)

	# Prevent duplicate spawning
	if get_node_or_null(str(peer_id)) != null:
		return

	var new_player := PLAYER.instantiate() as CharacterBody3D
	new_player.name = str(peer_id)

	# Assign ownership
	new_player.set_multiplayer_authority(peer_id)

	# Spawn through MultiplayerSpawner so clients receive it
	add_child(new_player, true)

	initialize_player(new_player)


func initialize_player(player: CharacterBody3D) -> void:
	if player in players:
		return

	player.position = $SpawnPoint.position

	#for other in players:
	#	player.add_collision_exception_with(other)
	#	other.add_collision_exception_with(player)

	players.append(player)


func remove_player(peer_id: int) -> void:
	print("Removing player: ", peer_id)

	var player := get_node_or_null(str(peer_id))

	if player:
		players.erase(player)
		player.queue_free()


func _on_multiplayer_spawner_spawned(node: Node) -> void:
	if node is CharacterBody3D:
		initialize_player(node)


func _on_host_button_pressed() -> void:
	Networking.host_lobby()
	canvas_layer.visible = false
