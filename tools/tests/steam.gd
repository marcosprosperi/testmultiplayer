extends SceneTree
## Steam lobbies with a make-believe Steam (no add-on or Steam client needed),
## two games at once with the same folder:
##
##   godot --headless --path . -s tools/tests/steam.gd -- host FOLDER --port=N &
##   godot --headless --path . -s tools/tests/steam.gd -- client FOLDER --port=N
##
## No class names here: this script is compiled before the game's autoloads

var role := ""
var failed := false

func check(what: String, ok: bool, detail = "") -> void:
	failed = failed or not ok
	print("[%s] %s %s %s" % [role, "ok  " if ok else "FAIL", what, detail])

func until(what: String, seconds: float, done: Callable) -> void:
	var left = create_timer(seconds)
	var ok = done.call()
	while left.time_left > 0.0 and not ok:
		await process_frame
		ok = done.call()
	check(what, ok)

func _initialize() -> void:
	var arguments = OS.get_cmdline_user_args()
	role = arguments[0]
	var net = root.get_node("NetworkManager")
	var steam_net = root.get_node("SteamNet")
	var steam = load("res://tools/tests/steam_make_believe.gd").new()
	steam.folder = arguments[1]
	check("without Steam it stays off", not steam_net.available)
	change_scene_to_file("res://scenes/main_menu.tscn")
	await create_timer(0.6).timeout
	steam.port = net.port      # (known once the autoloads have started)
	check("and the menu doesn't offer it", not current_scene.steam_button.visible)
	steam_net.start(RefCounted.new())
	check("an add-on that doesn't fit is left alone", not steam_net.available, steam_net.problem.left(60))
	steam_net.start(steam)
	change_scene_to_file("res://scenes/main_menu.tscn")
	await create_timer(0.6).timeout
	check("with Steam, it does", current_scene.steam_button.visible)
	if role == "host":
		await host(net, steam_net, steam)
	else:
		await client(net, steam_net, steam)
	print("[%s] %s" % [role, "SOMETHING FAILED" if failed else "ALL AS EXPECTED"])
	await create_timer(0.5).timeout
	quit()

func in_lobby() -> bool:
	return current_scene != null and current_scene.has_node("Lobby")

func confirm(who: String, color: int) -> void:
	var lobby = current_scene.get_node("Lobby")
	lobby.name_edit.text = who
	lobby._on_color_pressed(color)
	lobby._on_confirm_pressed()

func host(net, steam_net, steam) -> void:
	var players = root.get_node("PlayersManager")
	# A game that can't start: back to the menu, saying so
	steam.broken = true
	current_scene.steam_button.pressed.emit()
	await create_timer(2.0).timeout
	check("can't start, back to the menu", not in_lobby() and current_scene.error_label.text != "", current_scene.error_label.text if not in_lobby() else "")
	steam.broken = false
	current_scene.steam_button.pressed.emit()
	await until("creates the game", 6.0, in_lobby)
	await create_timer(0.6).timeout
	var lobby = current_scene.get_node("Lobby")
	check("your Steam name is there", lobby.name_edit.text != "", lobby.name_edit.text)
	check("invite instead of IPs", lobby.get_node("%InternetButton").text == "Invitar amigos" and not lobby.copy_button.visible, lobby.address_label.text)
	lobby.get_node("%InternetButton").pressed.emit()
	await process_frame
	var friends = lobby.get_children().filter(func(n): return n is PopupMenu)[0]
	check("the friends who are connected", friends.item_count == 2 and friends.get_item_text(0) == "Beto")
	friends.index_pressed.emit(0)
	check("invites that one", steam.invitations.size() == 1 and steam.invitations[0] == 76561190000000002, lobby.status_label.text)
	friends.hide()
	confirm("Ana", 0)
	await create_timer(0.3).timeout
	check("the lobby says whose it is", steam.getLobbyData(0, "host") == "Ana" and steam.getLobbyData(0, "version") == net.version())
	await until("a friend comes in", 14.0, func(): return players.joined_players.size() == 2)
	players.set_bots_enabled(false)
	players.set_playlist([0])
	current_scene.start_game()
	await until("the race starts", 12.0, root.get_node("RaceManager").can_move)
	check("the lobby says it started", steam.getLobbyData(0, "started") == "true")
	await until("the friend left", 8.0, func(): return players.joined_players.size() == 1)
	# The friend comes back through an invitation, in the middle of the race
	await until("and came back", 12.0, func(): return players.joined_players.size() == 2)
	await create_timer(1.0).timeout
	net.leave()
	await create_timer(1.5).timeout
	check("the lobby is closed", steam_net.lobby == 0)

func client(net, steam_net, steam) -> void:
	var menu = current_scene
	menu.join_button.pressed.emit()
	await until("sees the friend's game", 12.0, func(): return menu._list_ips.has(steam.LOBBY) and steam_net.friends_games.values()[0].host == "Ana")
	# (games on the local network, like other tests, are in the same list)
	var row = menu._list_ips.find(steam.LOBBY)
	print("[client] list: ", menu.games_list.get_item_text(row))
	check("it can be picked", not menu.games_list.is_item_disabled(row))
	# A build of another version
	var real = steam.getLobbyData(0, "version")
	steam.setLobbyData(0, "version", "1.old")
	var error = await net.join_steam(steam.LOBBY)
	check("another version is turned away", error.contains("Versiones distintas"), error)
	steam.setLobbyData(0, "version", real)
	error = await net.join_steam(123)
	check("a game that ended", error != "", error)
	await until("still in the list", 4.0, func(): return menu._list_ips.has(steam.LOBBY))
	menu.games_list.select(menu._list_ips.find(steam.LOBBY))
	menu._refresh_buttons()
	menu.join_selected_button.pressed.emit()
	await until("comes in", 5.0, in_lobby)
	await create_timer(0.8).timeout
	print("[client] ", current_scene.get_node("Lobby").address_label.text)
	confirm("Beto", 1)
	await until("races", 14.0, root.get_node("RaceManager").can_move)
	net.leave()
	await create_timer(2.0).timeout
	check("back in the menu", not in_lobby())
	# Accepting an invitation while in another game leaves that one first
	net.port += 1000      # (the host is on this same PC)
	current_scene.host_button.pressed.emit()
	await create_timer(1.5).timeout
	check("hosting another game", in_lobby() and net.is_hosting and not net.via_steam)
	steam.join_requested.emit(steam.LOBBY, 0)
	await until("the invitation takes you there", 6.0, func(): return in_lobby() and net.via_steam and not net.is_hosting)
	await create_timer(0.8).timeout
	confirm("Beto", 1)
	await until("the host closes it, back to the menu", 8.0, func(): return not in_lobby())
	await create_timer(1.0).timeout
	check("with a message", current_scene.error_label.text != "", current_scene.error_label.text)
	steam.silent = true
	var start = Time.get_ticks_msec()
	current_scene.steam_button.pressed.emit()
	await create_timer(0.3).timeout
	check("says it's trying", current_scene.host_button.disabled, current_scene.error_label.text)
	await until("gives up if Steam doesn't answer", 14.0, func(): return not current_scene.host_button.disabled)
	print("[client] ", current_scene.error_label.text, " ", (Time.get_ticks_msec() - start) / 1000, " s")
