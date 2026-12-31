class_name Lobby extends CanvasLayer

## Waiting room: pick name and color, see who is in, and (host) share the IP
## and start the race. Also shown to late joiners while the race is running.

@onready var main: Main = get_parent()
@onready var title: Label = %Title
@onready var address_label: Label = %AddressLabel
@onready var copy_button: Button = %CopyButton
@onready var name_edit: LineEdit = %NameEdit
@onready var colors_box: HBoxContainer = %ColorsBox
@onready var confirm_button: Button = %ConfirmButton
@onready var status_label: Label = %StatusLabel
@onready var players_title: Label = %PlayersTitle
@onready var players_list: VBoxContainer = %PlayersList
@onready var leave_button: Button = %LeaveButton
@onready var start_button: Button = %StartButton
@onready var coins_check: CheckButton = %CoinsCheck
@onready var checkpoints_check: CheckButton = %CheckpointsCheck
@onready var bots_check: CheckButton = %BotsCheck
@onready var items_check: CheckButton = %ItemsCheck
@onready var levels_button: Button = %LevelsButton
@onready var playlist_label: Label = %PlaylistLabel
@onready var levels_panel: PanelContainer = %LevelsPanel
@onready var level_cards: GridContainer = %LevelCards

const DIFFICULTY_TEXT = ["", "Fácil", "Medio", "Difícil", "¡Extremo!"]
const DIFFICULTY_COLOR = [Color.WHITE, Color("#55efc4"), Color("#fdcb6e"), Color("#ff7675"), Color("#e056fd")]
@onready var game_name_edit: LineEdit = %GameNameEdit

const NAME_TAKEN_MESSAGE = "Ese nombre ya está en uso"

var selected_color := -1
var _preview_knight: AnimatedSprite2D
var color_buttons: Array[Button] = []

func _ready() -> void:
	name_edit.max_length = PlayersManager.MAX_NAME_LENGTH
	game_name_edit.max_length = PlayersManager.MAX_GAME_NAME_LENGTH
	# Only the host names the game; the others see it as the title
	game_name_edit.visible = NetworkManager.is_hosting
	game_name_edit.text_changed.connect(func(text): PlayersManager.set_game_name(text))
	for i in PlayersManager.COLORS.size():
		var button = Button.new()
		button.custom_minimum_size = Vector2(18, 18)
		button.focus_mode = Control.FOCUS_NONE
		button.pressed.connect(_on_color_pressed.bind(i))
		colors_box.add_child(button)
		color_buttons.append(button)
	# How you'll look: a knight in the color you picked
	var preview = Control.new()
	preview.custom_minimum_size = Vector2(28, 18)
	colors_box.add_child(preview)
	_preview_knight = PlayerLook.knight(Color.WHITE)
	_preview_knight.position = Vector2(16, 3)
	preview.add_child(_preview_knight)

	confirm_button.pressed.connect(_on_confirm_pressed)
	name_edit.text_submitted.connect(func(_text): _on_confirm_pressed())
	name_edit.text_changed.connect(func(_text): _refresh())
	leave_button.pressed.connect(func(): NetworkManager.leave())
	%OptionsButton.pressed.connect(func(): get_tree().call_group("pause_menu", "open_settings"))
	start_button.pressed.connect(func(): main.start_game())
	copy_button.pressed.connect(_on_copy_pressed)
	%InternetButton.visible = NetworkManager.is_hosting
	%InternetButton.pressed.connect(func():
		if NetworkManager.via_steam:
			_show_friends()
		else:
			NetworkManager.open_to_internet())
	if NetworkManager.via_steam:
		%InternetButton.text = "Invitar amigos"
		%InternetButton.tooltip_text = "Elegí a quién invitar entre tus amigos conectados a Steam"
	NetworkManager.internet_changed.connect(_refresh)
	# Only the host can change the rules; everyone else sees them
	coins_check.toggled.connect(func(on): PlayersManager.set_coins_enabled(on))
	checkpoints_check.toggled.connect(func(on): PlayersManager.set_checkpoints_enabled(on))
	bots_check.toggled.connect(func(on): PlayersManager.set_bots_enabled(on))
	items_check.toggled.connect(func(on): PlayersManager.set_items_enabled(on))
	PlayersManager.settings_changed.connect(_refresh)
	PlayersManager.settings_changed.connect(_refresh_level_rows)
	levels_button.visible = NetworkManager.is_hosting
	levels_button.pressed.connect(func():
		levels_panel.visible = true
		%LevelsDim.visible = true
		_refresh_level_rows())
	%LevelsDoneButton.pressed.connect(func():
		levels_panel.visible = false
		%LevelsDim.visible = false)
	%SortButton.pressed.connect(func(): PlayersManager.set_playlist(_sorted_by_difficulty(_playlist())))
	%AllButton.pressed.connect(func():
		_none_chosen = false
		PlayersManager.set_playlist(main.default_playlist()))
	%NoneButton.pressed.connect(func():
		_none_chosen = true
		_refresh_level_rows())
	%ShuffleButton.pressed.connect(func():
		var shuffled = _playlist().duplicate()
		shuffled.shuffle()
		PlayersManager.set_playlist(shuffled))
	# Same rules and levels as the last game you hosted
	if NetworkManager.is_hosting and not PlayersManager.game_started:
		PlayersManager.set_rules(Settings.host_rules)
	if NetworkManager.is_hosting and _playlist_is_default():
		PlayersManager.set_playlist(main.default_playlist())
	PlayersManager.players_changed.connect(_refresh)
	PlayersManager.profile_result.connect(_on_profile_result)
	multiplayer.connected_to_server.connect(_refresh)
	multiplayer.peer_connected.connect(func(_id): _refresh())
	multiplayer.peer_disconnected.connect(func(_id): _refresh())

	start_button.visible = NetworkManager.is_hosting
	copy_button.visible = NetworkManager.is_hosting and not NetworkManager.via_steam
	# Same name and color as last time (if they're free)
	name_edit.text = Settings.player_name if Settings.player_name != "" else SteamNet.my_name().left(PlayersManager.MAX_NAME_LENGTH)
	selected_color = Settings.player_color if Settings.player_color < PlayersManager.COLORS.size() else -1
	_refresh()

func _local_id() -> int:
	return multiplayer.get_unique_id() if Hud.is_connected_to_game(multiplayer) else 0

func _refresh() -> void:
	var connected = Hud.is_connected_to_game(multiplayer)
	var my_id = _local_id()
	var confirmed = connected and PlayersManager.has_player(my_id)

	# Once you're in and the race is running, the lobby gets out of the way
	visible = not (confirmed and PlayersManager.game_started)

	if NetworkManager.is_hosting:
		title.text = "Nombre de la partida:"
		var my_name = name_edit.text.strip_edges()
		game_name_edit.placeholder_text = "Partida de %s" % my_name if my_name != "" else "Ej: Carrera de los viernes"
		if NetworkManager.via_steam:
			address_label.text = "Partida de Steam: invitá a tus amigos, o que la busquen en \"Unirse a una partida\""
		else:
			_refresh_address()
	elif connected:
		title.text = PlayersManager.game_display_name()
		var state = "Carrera en curso" if PlayersManager.game_started else "Sala de espera"
		address_label.text = "%s · conectado %s" % [state, "por Steam" if NetworkManager.via_steam else "a " + NetworkManager.join_address]
	else:
		title.text = "Conectando..."
		address_label.text = "Entrando por Steam" if NetworkManager.via_steam else "Buscando la partida en " + NetworkManager.join_address

	# Colors already used by someone else can't be picked
	for i in color_buttons.size():
		var taken = PlayersManager.is_color_taken(i, my_id)
		var button = color_buttons[i]
		button.disabled = taken or not connected
		button.text = "x" if taken else ""
		_style_color_button(button, PlayersManager.COLORS[i], i == selected_color, taken)
	if selected_color != -1 and PlayersManager.is_color_taken(selected_color, my_id):
		selected_color = -1
	if _preview_knight:
		var picked = selected_color != -1
		PlayerLook.paint(_preview_knight, PlayersManager.COLORS[selected_color] if picked else Color(0.6, 0.6, 0.65))
		_preview_knight.modulate.a = 1.0 if picked else 0.4
		_preview_knight.play("run" if picked else "idle")

	var name_taken = PlayersManager.is_name_taken(name_edit.text, my_id)
	confirm_button.disabled = not connected or name_edit.text.strip_edges().is_empty() \
		or name_taken or selected_color == -1
	confirm_button.text = "Actualizar" if confirmed else ("Entrar a la carrera" if PlayersManager.game_started else "Listo")
	if name_taken:
		_set_status(NAME_TAKEN_MESSAGE, Color("#ff7675"))
	elif status_label.text == NAME_TAKEN_MESSAGE:
		_set_status("", Color.WHITE)

	coins_check.disabled = not NetworkManager.is_hosting
	coins_check.set_pressed_no_signal(PlayersManager.coins_enabled())
	checkpoints_check.disabled = not NetworkManager.is_hosting
	checkpoints_check.set_pressed_no_signal(PlayersManager.checkpoints_enabled())
	bots_check.disabled = not NetworkManager.is_hosting
	bots_check.set_pressed_no_signal(PlayersManager.bots_enabled())
	items_check.disabled = not NetworkManager.is_hosting
	items_check.set_pressed_no_signal(PlayersManager.items_enabled())

	_refresh_players(my_id)
	var names = _playlist().map(func(i): return main.levels[i].title)
	# Long lists: the first few and how many more
	var shown = names.slice(0, 4) + (["+%d más" % (names.size() - 4)] if names.size() > 5 else names.slice(4))
	playlist_label.text = "Carreras (%d): %s" % [names.size(), " → ".join(shown)]
	levels_button.text = "Niveles (%d)…" % names.size()
	start_button.disabled = not PlayersManager.has_player(1)
	start_button.tooltip_text = "" if PlayersManager.has_player(1) else "Primero elegí tu nombre y color"

# Steam: the friends who are connected, to invite them with a click
func _show_friends() -> void:
	var friends = SteamNet.friends_online()
	if friends.is_empty():
		_set_status("No tenés amigos conectados a Steam ahora", Color("#ff7675"))
		return
	var menu = PopupMenu.new()
	for friend in friends:
		menu.add_item(friend.name)
	menu.max_size = Vector2i(400, 180)
	menu.index_pressed.connect(func(index):
		if SteamNet.invite(friends[index].id):
			_set_status("Invitación enviada a %s" % friends[index].name, Color("#55efc4"))
		else:
			_set_status("Steam no pudo mandar la invitación", Color("#ff7675")))
	menu.popup_hide.connect(menu.queue_free)
	add_child(menu)
	var under = %InternetButton.get_global_rect()
	menu.popup(Rect2i(Vector2i(under.position.x, under.end.y), Vector2i.ZERO))

# Host over the network: the IPs people need
func _refresh_address() -> void:
	var ips = NetworkManager.get_local_ips()
	var ip_text = ", ".join(ips) if not ips.is_empty() else "127.0.0.1"
	var local = "En tu red: %s  (puerto %d)" % [ip_text, NetworkManager.port]
	match NetworkManager.internet:
		NetworkManager.Internet.TRYING:
			address_label.text = "Pidiéndole al router que abra el puerto..."
		NetworkManager.Internet.OPEN:
			var public = "Por internet: %s" % NetworkManager.public_ip if NetworkManager.public_ip != "" else "Puerto abierto"
			address_label.text = "%s · %s" % [public, NetworkManager.internet_note if NetworkManager.internet_note != "" else local]
		NetworkManager.Internet.FAILED:
			address_label.text = "%s. %s" % [NetworkManager.internet_note, local]
		_:
			address_label.text = "Compartí tu IP: %s  (puerto %d)" % [ip_text, NetworkManager.port]
	%InternetButton.disabled = NetworkManager.internet in [NetworkManager.Internet.TRYING, NetworkManager.Internet.OPEN]
	%InternetButton.text = "Abierto a internet" if NetworkManager.internet == NetworkManager.Internet.OPEN else "Abrir a internet"

func _refresh_players(my_id: int) -> void:
	for child in players_list.get_children():
		child.queue_free()
	var connected_count = multiplayer.get_peers().size() + 1 if Hud.is_connected_to_game(multiplayer) else 0
	players_title.text = "Jugadores (%d/%d)" % [connected_count, NetworkManager.MAX_PLAYERS]

	# People first, then the bots (if a race is on)
	var ids = PlayersManager.joined_players.keys()
	ids.sort_custom(func(a, b): return a < b if (a < 0) == (b < 0) else b < 0)
	for id in ids:
		var row = Label.new()
		row.text = "● %s%s%s" % [PlayersManager.label_of(id), " (host)" if id == 1 else "", " ← vos" if id == my_id else ""]
		row.add_theme_color_override("font_color", PlayersManager.color_of(id))
		players_list.add_child(row)
	var people = ids.filter(func(id): return id >= 0).size()
	var choosing = connected_count - people
	if choosing > 0:
		_add_faded_row("%d eligiendo nombre..." % choosing)
	if PlayersManager.bots_enabled() and not PlayersManager.game_started and connected_count < PlayersManager.MAX_PLAYERS:
		_add_faded_row("+ %d bots al empezar" % (PlayersManager.MAX_PLAYERS - connected_count))

func _add_faded_row(text: String) -> void:
	var row = Label.new()
	row.text = text
	row.modulate = Color(1, 1, 1, 0.6)
	players_list.add_child(row)

# --- Levels ------------------------------------------------------------------

# Nothing (valid) chosen yet
# Nothing chosen yet in the picker. Only seen here: a championship always has
# levels, so the last ones stay until you choose the first of the new ones
var _none_chosen := false

func _playlist_is_default() -> bool:
	return PlayersManager.get_playlist().filter(func(i): return i >= 0 and i < main.levels.size()).is_empty()

func _playlist() -> Array:
	var chosen = PlayersManager.get_playlist().filter(func(i): return i >= 0 and i < main.levels.size())
	return chosen if not chosen.is_empty() else main.default_playlist()

func _sorted_by_difficulty(order: Array) -> Array:
	var sorted = order.duplicate()
	sorted.sort_custom(func(a, b): return main.levels[a].difficulty < main.levels[b].difficulty \
		or (main.levels[a].difficulty == main.levels[b].difficulty and order.find(a) < order.find(b)))
	return sorted

func _refresh_level_rows() -> void:
	if not levels_panel.visible:
		return
	if level_cards.get_child_count() != main.levels.size():
		for child in level_cards.get_children():
			level_cards.remove_child(child)
			child.queue_free()
		for i in main.levels.size():
			level_cards.add_child(_make_level_card(i))
	var chosen = [] if _none_chosen else _playlist()
	%LevelsDoneButton.text = "Elegí una" if _none_chosen else "Listo (%d)" % chosen.size()
	for button in [%LevelsDoneButton, %NoneButton, %ShuffleButton, %SortButton]:
		button.disabled = _none_chosen
	for i in level_cards.get_child_count():
		_update_level_card(level_cards.get_child(i), chosen.find(i))

# A card: tiny map of the level, its name and difficulty, and its number in
# the play order (if it's chosen)
func _make_level_card(index: int) -> Button:
	var info = main.levels[index]
	var card = Button.new()
	card.custom_minimum_size = Vector2(59, 32)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.clip_contents = true
	card.focus_mode = Control.FOCUS_ALL
	card.tooltip_text = "%s · %s" % [info.title, DIFFICULTY_TEXT[info.difficulty]]
	card.pressed.connect(_on_level_card_pressed.bind(index))
	var box = VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 2)
	box.add_theme_constant_override("separation", 0)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(box)
	var preview = LevelPreview.new()
	preview.custom_minimum_size = Vector2(0, 12)
	preview.size_flags_vertical = Control.SIZE_EXPAND_FILL
	preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	preview.show_level(info.scene)
	box.add_child(preview)
	var title = Label.new()
	title.text = info.title
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title.add_theme_font_size_override("font_size", 8)
	title.add_theme_color_override("font_color", Color.WHITE)
	box.add_child(title)
	var difficulty = Label.new()
	difficulty.text = DIFFICULTY_TEXT[info.difficulty]
	difficulty.add_theme_font_size_override("font_size", 7)
	difficulty.add_theme_color_override("font_color", DIFFICULTY_COLOR[info.difficulty])
	difficulty.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tag := StyleBoxFlat.new()
	tag.bg_color = Color.BLACK
	tag.set_corner_radius_all(0)
	tag.content_margin_left = 3
	tag.content_margin_right = 3
	difficulty.add_theme_stylebox_override("normal", tag)
	preview.add_child(difficulty)
	if info.goal != "":
		card.tooltip_text += " · " + info.goal
	if info.balloons:
		card.tooltip_text += " · Globos: gana quien junta más"
		var globe = TextureRect.new()
		globe.texture = Nes.sheet_of("globe")
		globe.modulate = Color("#f83800")
		globe.position = Vector2(20, -2)
		globe.mouse_filter = Control.MOUSE_FILTER_IGNORE
		preview.add_child(globe)
	difficulty.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE)
	var badge = Label.new()
	badge.name = "Badge"
	badge.position = Vector2(2, 2)
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.add_theme_font_size_override("font_size", 8)
	badge.custom_minimum_size = Vector2(15, 15)
	badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	badge.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	badge.add_theme_color_override("font_color", Color.BLACK)
	var circle = StyleBoxFlat.new()
	circle.bg_color = Color("#f8b800")
	circle.border_color = Color.BLACK
	circle.set_border_width_all(2)
	circle.set_corner_radius_all(0)
	badge.add_theme_stylebox_override("normal", circle)
	card.add_child(badge)
	return card

func _update_level_card(card: Button, order: int) -> void:
	var chosen = order != -1
	var style = StyleBoxFlat.new()
	style.bg_color = Color("#5838b0") if chosen else Color.BLACK
	style.border_color = Color("#f8b800") if chosen else Color("#7c7c7c")
	style.set_border_width_all(3 if chosen else 2)
	style.set_corner_radius_all(0)
	var hover = style.duplicate()
	hover.bg_color = style.bg_color.lightened(0.12)
	for state in ["normal", "pressed", "focus", "disabled"]:
		card.add_theme_stylebox_override(state, style)
	card.add_theme_stylebox_override("hover", hover)
	card.modulate = Color.WHITE if chosen else Color(0.83, 0.83, 0.9, 1.0)
	var badge: Label = card.get_node("Badge")
	badge.visible = chosen
	badge.text = str(order + 1)

func _on_level_card_pressed(index: int) -> void:
	var chosen = [] if _none_chosen else _playlist().duplicate()
	if not chosen.has(index):
		chosen.append(index)
	else:
		chosen.erase(index)
	_none_chosen = chosen.is_empty()
	if _none_chosen:
		_refresh_level_rows()
	else:
		PlayersManager.set_playlist(chosen)

func _style_color_button(button: Button, color: Color, selected: bool, taken: bool) -> void:
	var style = StyleBoxFlat.new()
	style.bg_color = color.darkened(0.6) if taken else color
	style.set_corner_radius_all(0)
	style.set_border_width_all(2 if selected else 0)
	style.border_color = Color.WHITE
	for state in ["normal", "hover", "pressed", "disabled", "focus"]:
		button.add_theme_stylebox_override(state, style)

func _on_color_pressed(index: int) -> void:
	selected_color = index
	_refresh()

func _on_confirm_pressed() -> void:
	if confirm_button.disabled:
		return
	_set_status("Enviando...", Color.WHITE)
	PlayersManager.request_profile.rpc_id(1, name_edit.text, selected_color)

func _on_profile_result(ok: bool, message: String) -> void:
	if ok:
		Settings.set_profile(name_edit.text.strip_edges(), selected_color)
		var waiting = not PlayersManager.game_started and not NetworkManager.is_hosting
		_set_status("¡Listo! Esperando a que el host empiece..." if waiting else "¡Listo!", Color("#55efc4"))
	else:
		_set_status(message, Color("#ff7675"))

func _on_copy_pressed() -> void:
	# The one people outside the house need, once the port is open
	var ips = NetworkManager.get_local_ips()
	var ip = NetworkManager.public_ip if NetworkManager.public_ip != "" else (ips[0] if not ips.is_empty() else "127.0.0.1")
	DisplayServer.clipboard_set(ip)
	_set_status("IP copiada: " + ip, Color.WHITE)

func _set_status(text: String, color: Color) -> void:
	status_label.text = text
	status_label.add_theme_color_override("font_color", color)
