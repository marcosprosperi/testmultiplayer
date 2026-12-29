class_name MainMenu extends Control

@onready var start_screen: Control = %StartScreen
@onready var join_screen: Control = %JoinScreen
@onready var error_label: Label = %ErrorLabel
@onready var host_button: Button = %HostButton
@onready var steam_button: Button = %SteamButton
@onready var join_button: Button = %JoinButton
@onready var quit_button: Button = %QuitButton
@onready var games_list: ItemList = %GamesList
@onready var discovery_label: Label = %DiscoveryLabel
@onready var join_selected_button: Button = %JoinSelectedButton
@onready var ip_edit: LineEdit = %IpEdit
@onready var connect_button: Button = %ConnectButton
@onready var back_button: Button = %BackButton
@onready var options_button: Button = %OptionsButton
@onready var settings_menu: SettingsMenu = %SettingsMenu
@onready var ground: TileMapLayer = %Ground
@onready var runners: Node2D = %Runners
@onready var footer: Label = $Footer

const RUNNERS = 5
# Grass tiles (nature tileset in level_tileset.tres)
const NATURE = 7
const BUSHES = [Vector2i(6, 6), Vector2i(5, 6), Vector2i(3, 6), Vector2i(4, 6)]

# ip of each row in games_list (or the Steam lobby, a number)
var _list_ips: Array = []
# Waiting for Steam to create or enter a game
var _busy := false

func _ready() -> void:
	host_button.pressed.connect(NetworkManager.host_game)
	steam_button.visible = SteamNet.available
	if SteamNet.available:
		# One more button: the last two share a line, so they all fit
		var line = HBoxContainer.new()
		line.add_theme_constant_override("separation", 5)
		start_screen.add_child(line)
		for button in [options_button, quit_button]:
			button.reparent(line)
			button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	steam_button.pressed.connect(_host_steam)
	SteamNet.invited.connect(_take_invitation)
	SteamNet.friends_games_changed.connect(_refresh_games)
	var look = Timer.new()
	look.wait_time = 1.5
	look.autostart = true
	look.timeout.connect(func():
		if join_screen.visible:
			SteamNet.look_for_friends())
	add_child(look)
	join_button.pressed.connect(_show_join_screen)
	options_button.pressed.connect(settings_menu.open)
	settings_menu.closed.connect(_refresh_footer)
	quit_button.pressed.connect(get_tree().quit)
	back_button.pressed.connect(_show_start_screen)
	connect_button.pressed.connect(_connect_to_typed_ip)
	ip_edit.text_submitted.connect(func(_text): _connect_to_typed_ip())
	ip_edit.text_changed.connect(func(_text): _refresh_buttons())
	join_selected_button.pressed.connect(_join_selected)
	games_list.item_selected.connect(func(_index): _refresh_buttons())
	games_list.item_activated.connect(func(_index): _join_selected())
	LanDiscovery.games_changed.connect(_refresh_games)

	ip_edit.text = NetworkManager.join_address if NetworkManager.join_address != "" else Settings.last_address
	error_label.text = NetworkManager.last_error
	NetworkManager.last_error = ""
	_show_start_screen()
	_build_scenery()
	_refresh_footer()
	# Which build this is, in a corner: host and guests need the same one
	var version = Label.new()
	version.text = "v" + NetworkManager.version()
	version.add_theme_font_size_override("font_size", 6)
	version.modulate = Color(1, 1, 1, 0.55)
	version.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	version.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	version.position += Vector2(-4, 2)
	add_child(version)
	_take_invitation()

func _host_steam() -> void:
	_wait_for_steam("Creando la partida en Steam...", NetworkManager.host_steam)

func _take_invitation() -> void:
	if _busy:
		return
	var lobby = SteamNet.take_invitation()
	if lobby != 0:
		_wait_for_steam("Entrando a la partida de tu amigo...", NetworkManager.join_steam.bind(lobby))

func _wait_for_steam(message: String, enter: Callable) -> void:
	if _busy:
		return
	_busy = true
	_show_start_screen()
	_set_notice(message, Color("#ffd23f"))
	for button in [host_button, steam_button, join_button]:
		button.disabled = true
	var error: String = await enter.call()
	if error == "" or not is_inside_tree():
		return           # the game scene is on its way
	_busy = false
	_set_notice(error, Color(1, 0.36, 0.36))
	for button in [host_button, steam_button, join_button]:
		button.disabled = false

func _set_notice(text: String, color: Color) -> void:
	error_label.text = text
	error_label.add_theme_color_override("font_color", color)

func _unhandled_input(event: InputEvent) -> void:
	var key = event as InputEventKey
	if key and key.pressed and key.keycode == KEY_ESCAPE and join_screen.visible:
		get_viewport().set_input_as_handled()
		_show_start_screen()

func _refresh_footer() -> void:
	footer.text = "Moverse: %s / %s o flechas · Saltar: %s · Poder: %s · F11: pantalla completa" % [
		Settings.key_name("left"), Settings.key_name("right"), Settings.key_name("jump"), Settings.key_name("use_item")]

# Grass along the bottom with a few racers running over it
func _build_scenery() -> void:
	var view = get_viewport_rect().size
	var top_row = int(view.y / 16) - 2
	for x in range(-1, int(view.x / 16) + 2):
		ground.set_cell(Vector2i(x, top_row), NATURE, Vector2i(1, 0))
		for y in range(top_row + 1, top_row + 4):
			ground.set_cell(Vector2i(x, y), NATURE, Vector2i(1, 1))
		if posmod(x * 7, 5) == 0:
			ground.set_cell(Vector2i(x, top_row - 1), NATURE, BUSHES[posmod(x, BUSHES.size())])
	var frames = PlayerLook.frames()
	if frames == null:
		return
	var colors = PlayersManager.COLORS.duplicate()
	colors.shuffle()
	for i in RUNNERS:
		var runner = MenuRunner.new()
		runner.ground_y = top_row * 16
		runner.position = Vector2(-30 - i * 100 - randf() * 60, runner.ground_y)
		runner.setup(frames, colors[i % colors.size()])
		runners.add_child(runner)

func _show_start_screen() -> void:
	LanDiscovery.stop_listening()
	$Scenery/GridArt.show()
	start_screen.visible = true
	join_screen.visible = false

func _show_join_screen() -> void:
	$Scenery/GridArt.hide()
	start_screen.visible = false
	join_screen.visible = true
	error_label.text = ""
	SteamNet.look_for_friends()
	if LanDiscovery.start_listening():
		discovery_label.text = _searching()
	else:
		discovery_label.text = "No se pueden buscar partidas (puerto %d ocupado). Ingresá la IP." % LanDiscovery.PORT
	_refresh_games()

func _searching() -> String:
	return "Buscando partidas en tu red y de tus amigos de Steam..." if SteamNet.available else "Buscando partidas en tu red..."

func _refresh_games() -> void:
	var selected_ip = _selected_ip()
	games_list.clear()
	_list_ips.clear()
	var games = SteamNet.friends_games.merged(LanDiscovery.games)
	for ip in games:
		var game = games[ip]
		var full = game.players >= game.max_players
		# A game from another build of the game can't be joined
		var other_version = game.get("version", "") != NetworkManager.version()
		var state = "otra versión del juego" if other_version else \
			("llena" if full else ("en carrera" if game.started else "esperando"))
		var host = (" · host: %s" % game.host) if game.get("host", "") != "" else ""
		var text = "%s  (%d/%d, %s%s)  —  %s" % [game.name, game.players, game.max_players, state, host, "Steam" if ip is int else ip]
		var index = games_list.add_item(text)
		games_list.set_item_disabled(index, full or other_version)
		_list_ips.append(ip)
		if is_same(ip, selected_ip) and not full and not other_version:
			games_list.select(index)
	if not _list_ips.is_empty():
		discovery_label.text = "Partidas encontradas:"
	elif LanDiscovery._listener:
		discovery_label.text = _searching()
	_refresh_buttons()

# "" if none
func _selected_ip() -> Variant:
	var selected = games_list.get_selected_items()
	return _list_ips[selected[0]] if not selected.is_empty() and selected[0] < _list_ips.size() else ""

func _refresh_buttons() -> void:
	join_selected_button.disabled = is_same(_selected_ip(), "")
	connect_button.disabled = not ip_edit.text.strip_edges().is_valid_ip_address()

func _join_selected() -> void:
	var ip = _selected_ip()
	if ip is int:
		_wait_for_steam("Entrando a la partida de tu amigo...", NetworkManager.join_steam.bind(ip))
	elif ip != "":
		_join(ip)

func _connect_to_typed_ip() -> void:
	var ip = ip_edit.text.strip_edges()
	if ip.is_valid_ip_address():
		_join(ip)

func _join(ip: String) -> void:
	LanDiscovery.stop_listening()
	NetworkManager.join_game(ip)
