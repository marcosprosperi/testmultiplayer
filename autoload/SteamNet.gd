extends Node

## Playing with friends through Steam: the host opens a Steam lobby, friends
## come in with an invitation (or from the list in "Unirse a una partida"),
## and Valve's relay carries the data, so there are no IPs or ports.
##
## Everything goes through the GodotSteam add-on (addons/godotsteam), always
## by name: without the add-on, or with Steam closed, `available` stays false
## and the game works as usual over the local network.

## The game's number on Steam. 480 is Valve's example (Spacewar), which anyone
## can use for testing; the real one comes with the game's Steamworks page
const APP_ID = 480
## 480 is shared with everybody's tests: this tells our lobbies apart
const GAME_KEY = "carreras-locas"

## What the game uses of the add-on, and how many arguments it gives. If a
## version doesn't have it, Steam stays off instead of breaking the game
const CALLS = {"steamInitEx": 2, "run_callbacks": 0, "getPersonaName": 0, "createLobby": 2, "joinLobby": 1,
	"leaveLobby": 1, "setLobbyData": 3, "getLobbyData": 2, "getLobbyOwner": 1, "getNumLobbyMembers": 1,
	"requestLobbyData": 1, "inviteUserToLobby": 2, "getFriendCount": 1, "getFriendByIndex": 2,
	"getFriendGamePlayed": 1, "getFriendPersonaState": 1, "getFriendPersonaName": 1}
const PEER_CALLS = {"create_host": 1, "create_client": 2}
const SIGNALS = {"lobby_created": 2, "lobby_joined": 4, "join_requested": 2}

const LOBBY_FRIENDS_ONLY = 1
const FRIENDS_REGULAR = 4            # k_EFriendFlagImmediate
const RESULT_OK = 1
const ENTER_OK = 1
const INIT_OK = 0
## If Steam doesn't answer for this long, give up
const ANSWER_TIMEOUT = 12.0

## An answer to create_lobby() or join_lobby(): error is "" if it went well
signal lobby_answer(error: String)
## Someone accepted an invitation in Steam: that lobby is in `invitation`
signal invited
signal friends_games_changed

var available := false
## Why not (for the console)
var problem := ""
## The lobby this game is in, 0 if none
var lobby := 0
## An accepted invitation nobody has taken care of yet
var invitation := 0
## Friends' open games: lobby -> {host, name, players, max_players, started, version}
var friends_games := {}

var _steam: Object
var _waiting := false
var _attempt := 0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_process(false)
	if OS.get_cmdline_user_args().has("--no-steam") or Settings._is_test_run():
		problem = "off"
		return
	if not Engine.has_singleton("Steam"):
		problem = "the GodotSteam add-on isn't there"
		return
	start(Engine.get_singleton("Steam"))

## `steam` is GodotSteam's singleton (the tests give a make-believe one)
func start(steam: Object) -> void:
	var missing = what_is_missing(steam)
	if not missing.is_empty():
		problem = "this version of the add-on doesn't fit: " + ", ".join(missing)
		push_warning("Steam: " + problem)
		return
	_steam = steam
	var answer: Dictionary = _steam.steamInitEx(APP_ID, false)
	if int(answer.get("status", -1)) != INIT_OK:
		problem = str(answer.get("verbal", "Steam didn't start"))
		print("Steam: ", problem)
		return
	available = true
	set_process(true)
	# Finding the way through Valve's network takes a few seconds: start now
	if _steam.has_method("initRelayNetworkAccess"):
		_steam.initRelayNetworkAccess()
	_steam.lobby_created.connect(_on_lobby_created)
	_steam.lobby_joined.connect(_on_lobby_joined)
	_steam.join_requested.connect(func(id: int, _friend: int): _invite(id))
	# Accepting an invitation with the game closed starts it with this
	var arguments = OS.get_cmdline_args()
	var at = arguments.find("+connect_lobby")
	if at != -1 and at + 1 < arguments.size():
		_invite(arguments[at + 1].to_int())

## Which of CALLS, SIGNALS and PEER_CALLS the add-on doesn't have as expected
static func what_is_missing(steam: Object) -> Array[String]:
	var missing: Array[String] = []
	_compare(CALLS, steam.get_method_list(), true, missing)
	_compare(SIGNALS, steam.get_signal_list(), false, missing)
	if not steam.has_method("make_believe_peer"):
		_compare(PEER_CALLS, ClassDB.class_get_method_list("SteamMultiplayerPeer") \
			if ClassDB.class_exists("SteamMultiplayerPeer") else [], true, missing)
	return missing

static func _compare(wanted: Dictionary, there: Array, optional: bool, missing: Array[String]) -> void:
	for call_name in wanted:
		var at = there.find_custom(func(m): return m.name == call_name)
		if at == -1:
			missing.append(call_name)
			continue
		# Optional arguments can be left out
		var most: int = there[at].args.size()
		var least: int = most - there[at].default_args.size() if optional else most
		if wanted[call_name] < least or wanted[call_name] > most:
			missing.append("%s (%d to %d arguments, not %d)" % [call_name, least, most, wanted[call_name]])

func _process(_delta: float) -> void:
	_steam.run_callbacks()

func my_name() -> String:
	return str(_steam.getPersonaName()) if available else ""

# --- Lobbies -------------------------------------------------------------------

func create_lobby(max_players: int) -> void:
	leave_lobby()
	_wait_for_answer("Steam no respondió al crear la partida")
	_steam.createLobby(LOBBY_FRIENDS_ONLY, max_players)

func join_lobby(id: int) -> void:
	leave_lobby()
	_wait_for_answer("Steam no respondió al entrar a la partida")
	_steam.joinLobby(id)

func leave_lobby() -> void:
	_attempt += 1
	_waiting = false
	if lobby != 0:
		_steam.leaveLobby(lobby)
	lobby = 0

## Host: what friends see in their list
func describe(info: Dictionary) -> void:
	if lobby == 0:
		return
	for key in info:
		_steam.setLobbyData(lobby, key, str(info[key]))

## Friends connected to Steam right now: [{id, name}], by name. (Steam's own
## invitation window only opens in games started from Steam, so we have ours)
func friends_online() -> Array:
	var friends = []
	for i in _steam.getFriendCount(FRIENDS_REGULAR) if available else 0:
		var id: int = _steam.getFriendByIndex(i, FRIENDS_REGULAR)
		if int(_steam.getFriendPersonaState(id)) != 0:
			friends.append({"id": id, "name": str(_steam.getFriendPersonaName(id))})
	friends.sort_custom(func(a, b): return a.name.naturalnocasecmp_to(b.name) < 0)
	return friends

func invite(friend: int) -> bool:
	return lobby != 0 and bool(_steam.inviteUserToLobby(lobby, friend))

func _wait_for_answer(message: String) -> void:
	_attempt += 1
	_waiting = true
	var attempt = _attempt
	await get_tree().create_timer(ANSWER_TIMEOUT).timeout
	if _waiting and attempt == _attempt:
		_answer(message)

func _answer(error: String) -> void:
	if error != "":
		leave_lobby()
	_waiting = false
	lobby_answer.emit(error)

func _on_lobby_created(result: int, id: int) -> void:
	if result != RESULT_OK:
		if _waiting:
			_answer("Steam no pudo crear la partida")
		return
	if not _waiting:
		_steam.leaveLobby(id)      # gave up on it already
		return
	lobby = id
	_steam.setLobbyData(id, "game", GAME_KEY)
	_answer("")

func _on_lobby_joined(id: int, _permissions: int, _locked: bool, response: int) -> void:
	# (Steam also says this to the host, about the lobby just created)
	if id == lobby:
		return
	if not _waiting:
		if response == ENTER_OK:
			_steam.leaveLobby(id)
		return
	if response != ENTER_OK:
		_answer("No se pudo entrar: la partida terminó o está llena")
		return
	lobby = id
	var version = str(_steam.getLobbyData(id, "version"))
	if str(_steam.getLobbyData(id, "game")) != GAME_KEY:
		_answer("Esa invitación no es de este juego")
	elif version != "" and version != NetworkManager.version():
		_answer("Versiones distintas del juego: el host tiene la %s y vos la %s" % [version, NetworkManager.version()])
	else:
		_answer("")

func _invite(id: int) -> void:
	if id == 0 or id == lobby:
		return
	invitation = id
	invited.emit()

## The invitation that's waiting, once
func take_invitation() -> int:
	var id = invitation
	invitation = 0
	return id

# --- Connection ------------------------------------------------------------------

## The network peer of the lobby you're in: the host's, or a guest's. Null if it can't be
func make_peer(hosting: bool) -> MultiplayerPeer:
	if lobby == 0:
		return null
	var owner_id: int = _steam.getLobbyOwner(lobby)
	if _steam.has_method("make_believe_peer"):
		return _steam.make_believe_peer(hosting, owner_id)
	if not ClassDB.class_exists("SteamMultiplayerPeer"):
		return null
	var peer = ClassDB.instantiate("SteamMultiplayerPeer")
	var error = peer.create_host(0) if hosting else peer.create_client(owner_id, 0)
	return peer if error == OK else null

# --- Friends' games ----------------------------------------------------------------

## Asks Steam which friends have a game open (call it now and then: what each
## lobby says about itself arrives a moment later)
func look_for_friends() -> void:
	if not available:
		return
	var found := {}
	for i in _steam.getFriendCount(FRIENDS_REGULAR):
		var friend: int = _steam.getFriendByIndex(i, FRIENDS_REGULAR)
		var playing: Dictionary = _steam.getFriendGamePlayed(friend)
		var id = _lobby_of(playing)
		if id == 0 or found.has(id):
			continue
		_steam.requestLobbyData(id)
		if str(_steam.getLobbyData(id, "game")) != GAME_KEY:
			continue
		found[id] = {
			"name": str(_steam.getLobbyData(id, "name")),
			"host": str(_steam.getLobbyData(id, "host")),
			"version": str(_steam.getLobbyData(id, "version")),
			"started": str(_steam.getLobbyData(id, "started")) == "true",
			"players": int(_steam.getNumLobbyMembers(id)),
			"max_players": NetworkManager.MAX_PLAYERS,
		}
	if found != friends_games:
		friends_games = found
		friends_games_changed.emit()

func _lobby_of(playing: Dictionary) -> int:
	if int(playing.get("id", 0)) != APP_ID:
		return 0
	var id = playing.get("lobby", 0)
	return id if id is int else 0
