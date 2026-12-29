class_name Main extends Node

@onready var level_container: Node = $LevelContainer	
@onready var players: Node = $Players
# Make sure this Spawner points to the "Players" node in the editor!
@onready var players_spawner: MultiplayerSpawner = $PlayersSpawner
@onready var level_spawner: MultiplayerSpawner = $LevelMultiplayerSpawner

## Every level that can be played (LevelInfo: title, difficulty, scene).
## The host picks which ones and in what order in the lobby
@export var levels: Array[Resource] = []
@export var player_scene: PackedScene = preload("res://scenes/player.tscn")

# Server only: indices into `levels` for this championship, and which one is on
var playlist: Array = []
var current_round := 0
var _returning := false
var _pending_stops: Array[int] = []

func _ready() -> void:
	# Every level in the list can be replicated to the clients
	for info in levels:
		level_spawner.add_spawnable_scene(info.scene.resource_path)
	PlayersManager.player_added.connect(_on_player_added)
	PlayersManager.player_removed.connect(_on_player_removed)
	PlayersManager.finish_level.connect(_on_level_finished)
	PlayersManager.championship_over.connect(return_to_lobby)
	# Host or join now that the spawners exist
	NetworkManager.start()

## Host only: called from the lobby
func start_game() -> void:
	if not multiplayer.is_server() or PlayersManager.game_started:
		return
	playlist = PlayersManager.get_playlist().filter(func(i): return i >= 0 and i < levels.size())
	if playlist.is_empty():
		playlist = default_playlist()
	Settings.set_host_rules(PlayersManager.settings)
	PlayersManager.reset_points()
	if PlayersManager.bots_enabled():
		PlayersManager.add_bots()
	PlayersManager.start_game()
	current_round = 0
	_announce_round()
	change_level(levels[playlist[current_round]].scene)
	for id in PlayersManager.joined_players:
		create_player(id)

## All levels, easiest first
func default_playlist() -> Array:
	var order = range(levels.size())
	order.sort_custom(func(a, b): return levels[a].difficulty < levels[b].difficulty \
		or (levels[a].difficulty == levels[b].difficulty and a < b))
	return order

## Server: the championship ended (or the host stopped it from the pause
## menu), everyone goes back to the lobby (still connected, with their name
## and color) to change things and play again
func return_to_lobby() -> void:
	if not multiplayer.is_server() or not PlayersManager.game_started or _returning:
		return
	_returning = true
	# Remote owners send position snapshots. Stop them before despawning
	# their nodes, otherwise the last packets reference a deleted path.
	_pending_stops.assign(multiplayer.get_peers())
	if not _pending_stops.is_empty():
		_stop_snapshots.rpc()
		var timeout := get_tree().create_timer(0.8)
		while not _pending_stops.is_empty() and timeout.time_left > 0:
			await get_tree().process_frame
		if not multiplayer.has_multiplayer_peer() or not multiplayer.is_server():
			_returning = false
			return
	for child in level_container.get_children():
		level_container.remove_child(child)
		child.queue_free()
	for player in players.get_children():
		player.queue_free()
	RaceManager.end_championship()
	PlayersManager.remove_bots()
	PlayersManager.stop_game()
	_returning = false

@rpc("authority", "call_remote", "reliable")
func _stop_snapshots() -> void:
	for player in players.get_children():
		if player.is_multiplayer_authority():
			player.get_node("MultiplayerSynchronizer").public_visibility = false
	_snapshots_stopped.rpc_id(1)

@rpc("any_peer", "call_remote", "reliable")
func _snapshots_stopped() -> void:
	if multiplayer.is_server() and _returning:
		_pending_stops.erase(multiplayer.get_remote_sender_id())

func create_player(id: int) -> void:
	if not multiplayer.is_server() or players.has_node(str(id)):
		return
		
	var new_player = player_scene.instantiate()
	if new_player:
		# CRITICAL FIX: Name must be exactly the ID for authority to work easily
		new_player.name = str(id) 
		players.add_child(new_player)
		# The Spawner will automatically replicate this to clients
		# because "players" is the spawn_path

# A player confirmed name and color; late joiners enter the race right away
func _on_player_added(id: int):
	if multiplayer.is_server() and PlayersManager.game_started:
		create_player(id)

func _on_player_removed(id: int):
	if multiplayer.is_server() and players.has_node(str(id)):
		players.get_node(str(id)).queue_free()

func change_level(level_scene: PackedScene):
	# Remove old level
	# (taken out of the tree right away so the new one can reuse its name)
	for child in level_container.get_children():
		if child.is_in_group("Level"):
			level_container.remove_child(child)
			child.queue_free()
	
	# Instantiate new level
	var new_level = level_scene.instantiate()
	if new_level:
		level_container.add_child(new_level, true)
		new_level.add_to_group("Level")
	
func _on_level_finished():
	if multiplayer.is_server():
		current_round = mini(current_round + 1, playlist.size() - 1)
		_announce_round()
		# Using call_deferred is safer for physics/scene tree changes
		call_deferred("change_level", levels[playlist[current_round]].scene)

# Server: which race of the championship is next (and its level's name)
func _announce_round() -> void:
	var info = levels[playlist[current_round]]
	RaceManager.set_round(current_round, playlist.size(), info.title, info.difficulty)
