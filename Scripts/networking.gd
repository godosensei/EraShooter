
extends Node

signal host_created()

const LOBBY_TYPE := Steam.LobbyType.LOBBY_TYPE_FRIENDS_ONLY
const MAX_MEMBERS := 4

var peer: SteamMultiplayerPeer


func _ready() -> void:
	Steam.initRelayNetworkAccess()

	Steam.lobby_created.connect(on_lobby_created)
	Steam.lobby_joined.connect(on_lobby_joined)
	Steam.join_requested.connect(on_join_requested)

	multiplayer.connected_to_server.connect(_on_connected_to_server)
	multiplayer.connection_failed.connect(_on_connection_failed)
	multiplayer.server_disconnected.connect(_on_server_disconnected)


func _process(_delta: float) -> void:
	Steam.run_callbacks()


# HOST LOBBY
func host_lobby() -> void:
	print("Creating Steam lobby...")
	Steam.createLobby(LOBBY_TYPE, MAX_MEMBERS)


func on_lobby_created(result: int, lobby_id: int) -> void:
	if result != Steam.RESULT_OK:
		print("Failed to create lobby: ", result)
		return

	print("Lobby created: ", lobby_id)

	peer = SteamMultiplayerPeer.new()
	peer.server_relay = true

	var error = peer.create_host()

	if error != OK:
		print("Host creation failed: ", error)
		return

	multiplayer.multiplayer_peer = peer

	print("Hosting multiplayer game!")

	host_created.emit()


# JOIN LOBBY
func on_lobby_joined(
	lobby_id: int,
	_permissions: int,
	_locked: bool,
	response: int
) -> void:

	print("Lobby joined callback: ", lobby_id)
	print("Response: ", response)

	if response != Steam.CHAT_ROOM_ENTER_RESPONSE_SUCCESS:
		print("Failed to join lobby!")
		return

	var owner_id: int = Steam.getLobbyOwner(lobby_id)

	print("Lobby owner: ", owner_id)
	print("My Steam ID: ", Steam.getSteamID())

	# Don't create a client peer if we are the host
	if owner_id == Steam.getSteamID():
		print("We are the host.")
		return

	peer = SteamMultiplayerPeer.new()
	peer.server_relay = true

	var error = peer.create_client(owner_id)

	if error != OK:
		print("Client creation failed: ", error)
		return

	multiplayer.multiplayer_peer = peer

	print("Client peer created. Connecting...")


func on_join_requested(lobby_id: int, _steam_id: int) -> void:
	print("Join requested: ", lobby_id)
	Steam.joinLobby(lobby_id)


# CONNECTION CALLBACKS
func _on_connected_to_server() -> void:
	print("SUCCESSFULLY CONNECTED TO SERVER!")


func _on_connection_failed() -> void:
	print("MULTIPLAYER CONNECTION FAILED!")


func _on_server_disconnected() -> void:
	print("DISCONNECTED FROM SERVER!")
