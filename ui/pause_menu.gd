class_name PauseMenu extends CanvasLayer

## Esc (or Start on a gamepad) during the game: keep playing, options or
## leave. The race doesn't stop for the others, so your player just stands still

@onready var main: Control = %Main
@onready var note: Label = %Note
@onready var resume_button: Button = %ResumeButton
@onready var options_button: Button = %OptionsButton
@onready var lobby_button: Button = %LobbyButton
@onready var leave_button: Button = %LeaveButton
@onready var info_title: Label = %InfoTitle
@onready var info_row: Control = %InfoRow
@onready var info_name: Label = %InfoName
@onready var settings_menu: SettingsMenu = %SettingsMenu

# Options opened from the pause menu go back to it; from the lobby, they don't
var _back_to_pause := false

func _ready() -> void:
	resume_button.pressed.connect(close)
	%InfoBack.pressed.connect(_change_info.bind(-1))
	%InfoNext.pressed.connect(_change_info.bind(1))
	options_button.pressed.connect(func():
		main.visible = false
		_back_to_pause = true
		settings_menu.open())
	# Host only: stop the championship and take everyone back to the lobby
	lobby_button.pressed.connect(func():
		close()
		get_parent().return_to_lobby())
	leave_button.pressed.connect(func():
		close()
		NetworkManager.leave())
	settings_menu.closed.connect(func():
		main.visible = _back_to_pause
		_update_menu_open())

# The race goes on behind the menu: you see how each one looks
func _change_info(by: int) -> void:
	Settings.set_hud_style(Settings.hud_style + by)
	_show_info_name()

func _show_info_name() -> void:
	info_name.text = "%d. %s" % [Settings.hud_style + 1, RaceInfo.STYLES[Settings.hud_style]]

func _unhandled_input(event: InputEvent) -> void:
	if main.visible and info_row.visible and not event.is_echo():
		for way in [["left", -1], ["right", 1]]:
			if event.is_action_pressed(way[0]):
				get_viewport().set_input_as_handled()
				_change_info(way[1])
				Sfx.play_ui("ui_click")
				return
	var key = event as InputEventKey
	var pad = event as InputEventJoypadButton
	var toggle = (key and key.pressed and not key.echo and key.keycode == KEY_ESCAPE) \
		or (pad and pad.pressed and pad.button_index == JOY_BUTTON_START)
	if not toggle or settings_menu.visible:
		return
	get_viewport().set_input_as_handled()
	if main.visible:
		close()
	else:
		open()

func open() -> void:
	var racing = is_instance_valid(RaceManager.current_level)
	note.visible = racing
	# (the ones against the clock have a board of their own)
	info_row.visible = racing and RaceManager.arena() == null
	info_title.visible = info_row.visible
	%Dim.color.a = 0.25 if info_row.visible else 0.6
	_show_info_name()
	lobby_button.visible = NetworkManager.is_hosting and PlayersManager.game_started
	leave_button.text = "Terminar la partida" if NetworkManager.is_hosting else "Salir de la partida"
	leave_button.tooltip_text = "Se termina para todos" if NetworkManager.is_hosting else ""
	main.visible = true
	_update_menu_open()

func close() -> void:
	main.visible = false
	settings_menu.visible = false
	_update_menu_open()

## Straight to the options (the lobby's button)
func open_settings() -> void:
	_back_to_pause = false
	settings_menu.open()
	_update_menu_open()

func _update_menu_open() -> void:
	Settings.menu_open = main.visible or settings_menu.visible

func _exit_tree() -> void:
	Settings.menu_open = false
