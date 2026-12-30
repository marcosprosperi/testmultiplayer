extends RefCounted
## Stands in for GodotSteam's singleton in the tests (steam.gd): same calls and
## signals, with the lobbies in a folder both games can see, and ENet underneath

signal lobby_created(result: int, lobby: int)
signal lobby_joined(lobby: int, permissions: int, locked: bool, response: int)
signal join_requested(lobby: int, friend: int)

const LOBBY = 109775240000000001
var folder := ""
var port := 0
var silent := false
var broken := false
var _queue: Array[Callable] = []

func _file() -> String:
	return folder + "/lobby.json"

func _read() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(_file())) if FileAccess.file_exists(_file()) else {}

func _write(data: Dictionary) -> void:
	# In one go, so the other game never reads half a file
	var file = FileAccess.open(_file() + ".new", FileAccess.WRITE)
	file.store_string(JSON.stringify(data))
	file.close()
	DirAccess.rename_absolute(_file() + ".new", _file())

func steamInitEx(_app: int, _embed: bool) -> Dictionary:
	return {"status": 0, "verbal": "make-believe"}

func run_callbacks() -> void:
	var now = _queue.duplicate()
	_queue.clear()
	for answer in now:
		answer.call()

func getPersonaName() -> String:
	return "Un nombre de Steam larguísimo"

func createLobby(_type: int, _max: int) -> void:
	if silent:
		return
	_write({})
	_queue.append(func():
		lobby_created.emit(1, LOBBY)
		lobby_joined.emit(LOBBY, 0, false, 1))

func joinLobby(id: int) -> void:
	if silent:
		return
	_queue.append(func(): lobby_joined.emit(id, 0, false, 1 if id == LOBBY and FileAccess.file_exists(_file()) else 2))

func leaveLobby(_id: int) -> void:
	pass

func setLobbyData(_id: int, key: String, value: String) -> void:
	var data = _read()
	data[key] = value
	_write(data)

func getLobbyData(_id: int, key: String) -> String:
	return _read().get(key, "")

func getLobbyOwner(_id: int) -> int:
	return 76561190000000001

func getNumLobbyMembers(_id: int) -> int:
	return 1

func requestLobbyData(_id: int) -> void:
	pass

func getFriendPersonaState(friend: int) -> int:
	return 0 if friend % 10 == 3 else 1

func getFriendPersonaName(friend: int) -> String:
	return ["", "Zoe", "Beto", "Desconectada"][friend % 10]

var invitations: Array[int] = []
func inviteUserToLobby(_id: int, friend: int) -> bool:
	invitations.append(friend)
	return true

func getFriendCount(_flags: int) -> int:
	return 3

func getFriendByIndex(i: int, _flags: int) -> int:
	return 76561190000000001 + i

func getFriendGamePlayed(friend: int) -> Dictionary:
	# One is in our lobby, one plays something else, one plays nothing
	match friend % 10:
		1: return {"id": 480, "lobby": LOBBY} if FileAccess.file_exists(_file()) else {}
		2: return {"id": 730, "lobby": "No valid lobby"}
	return {}

func make_believe_peer(hosting: bool, _owner: int) -> MultiplayerPeer:
	if broken:
		return null
	var peer = ENetMultiplayerPeer.new()
	var error = peer.create_server(port, 7) if hosting else peer.create_client("127.0.0.1", port)
	return peer if error == OK else null
