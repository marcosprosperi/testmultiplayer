class_name Standings extends CanvasLayer

## Championship table: shown after every race (with that race's results),
## as the champion screen after the last one, and while holding Tab.

const TITLE_COLOR = Color(1, 0.82, 0.25)

@onready var title: Label = %Title
@onready var subtitle: Label = %Subtitle
@onready var table: GridContainer = %Table
@onready var footer: Label = %Footer

## True while the table or the podium is on screen (the HUD hides then)
static var showing := false

var _time_left := 0.0
var _final := false
# Between races: the table stays until every person accepts the next one
var _between := false
var _shown_for := 0.0
var _results: Array = []
var accept: Button
var _podium: Podium

func _ready() -> void:
	visible = false
	RaceManager.results_shown.connect(_on_results_shown)
	RaceManager.accepted_changed.connect(_fill_results)
	RaceManager.state_changed.connect(func():
		# The next race is loading
		if RaceManager.state == RaceManager.State.WAITING and _between:
			_between = false
			accept.visible = false
			visible = false
			showing = false)
	accept = Button.new()
	accept.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	accept.focus_mode = Control.FOCUS_NONE
	accept.pressed.connect(_on_accept)
	accept.visible = false
	footer.add_sibling(accept)
	_podium = Podium.new()
	add_child(_podium)

func _process(delta: float) -> void:
	# Back in the lobby already (the host cut the championship short)
	if not PlayersManager.game_started:
		_time_left = 0.0
	if _between:
		_between = PlayersManager.game_started and Hud.is_connected_to_game(multiplayer)
		_shown_for += delta
		_update_accept()
		visible = _between
		showing = visible
		return
	if _time_left > 0.0:
		_time_left -= delta
		footer.text = "Volviendo a la sala en %d..." % ceili(maxf(_time_left, 0.0))
		_podium.footer_text = footer.text
		visible = _time_left > 0.0
		showing = visible
		return
	showing = false
	accept.visible = false
	# Hold Tab during the race to peek at the championship
	var peek = Input.is_key_pressed(KEY_TAB) and PlayersManager.game_started \
		and Hud.is_connected_to_game(multiplayer)
	if peek and not visible:
		$Panel.visible = true
		$Dim.visible = true
		_podium.visible = false
		_show_current()
	visible = peek
	showing = peek

func _on_results_shown(results: Array, final: bool) -> void:
	_final = final
	Sfx.play("champion" if final else "results")
	_time_left = RaceManager.FINAL_RESULTS_TIME if final else 0.0
	_between = not final
	_shown_for = 0.0
	_results = results
	accept.visible = false
	var race = "Carrera %d de %d" % [RaceManager.round_index + 1, RaceManager.rounds_total]
	results.sort_custom(func(a, b): return PlayersManager.is_ahead(
		{"points": a.total, "finishes": a.finishes}, {"points": b.total, "finishes": b.finishes}))
	# The last race ends on the podium instead of the table
	$Panel.visible = not final
	$Dim.visible = not final
	_podium.visible = false
	if final and not results.is_empty():
		_podium.show_results(results)
		title.text = "¡%s gana el campeonato!" % results[0].name
		title.add_theme_color_override("font_color", results[0].color)
		subtitle.text = "Campeonato terminado · " + race
	else:
		title.text = "Resultados"
		title.add_theme_color_override("font_color", TITLE_COLOR)
		subtitle.text = race
	_fill_results()
	visible = true
	if _between:
		_update_accept()

func _fill_results() -> void:
	if _results.is_empty() or not (_between or _final):
		return
	var rows = []
	for result in _results:
		var race_text = "%dº  +%d" % [result.position, result.gained]
		if result.get("note", "") != "":
			race_text += "   " + result.note
		elif PlayersManager.coins_enabled():
			race_text += "   +%d mon." % result.coins
		rows.append([result.name + (" (bot)" if result.id < 0 else ""), result.color, race_text, result.total,
			_between and (result.id < 0 or RaceManager.has_accepted(result.id))])
	_fill(rows)

# The button (or the jump key) to say you're ready, and who's missing
func _update_accept() -> void:
	var me = multiplayer.get_unique_id()
	var waiting = RaceManager.waiting_for()
	var mine = RaceManager.must_accept(me) and not RaceManager.has_accepted(me)
	var can_force = not mine and multiplayer.is_server() and _shown_for > RaceManager.AWAY_TIME and not waiting.is_empty()
	accept.visible = mine or can_force
	accept.text = "¡Listo!  (%s)" % Settings.key_name("jump") if mine else "Arrancar sin esperar"
	if mine:
		var others = waiting.size() - 1
		footer.text = "La próxima carrera arranca cuando aceptes" if others <= 0 and PlayersManager.joined_players.keys().all(func(id): return id == me or id < 0) \
			else "La próxima carrera arranca cuando acepten todos"
		if _shown_for > RaceManager.ACCEPT_DELAY and not Settings.menu_open \
				and (Input.is_action_just_pressed("jump") or Input.is_action_just_pressed("ui_accept")):
			_on_accept()
	elif waiting.is_empty():
		footer.text = "¡Allá vamos!"
	else:
		footer.text = "Esperando a " + ", ".join(waiting.map(func(id): return PlayersManager.name_of(id)))

func _on_accept() -> void:
	var me = multiplayer.get_unique_id()
	if RaceManager.must_accept(me) and not RaceManager.has_accepted(me):
		Sfx.play_ui("ui_click")
		RaceManager.accept_next()
	elif multiplayer.is_server() and _shown_for > RaceManager.AWAY_TIME:
		RaceManager.start_without_the_rest()

func _show_current() -> void:
	title.text = "Campeonato"
	title.add_theme_color_override("font_color", TITLE_COLOR)
	subtitle.text = "Carrera %d de %d" % [RaceManager.round_index + 1, RaceManager.rounds_total]
	footer.text = "Soltá Tab para volver"
	var rows = []
	for id in PlayersManager.standings():
		rows.append([PlayersManager.label_of(id), PlayersManager.color_of(id), "", PlayersManager.points_of(id)])
	_fill(rows)

# rows: [name, color, race column, total points, ready for the next one], already in standing order
func _fill(rows: Array) -> void:
	for child in table.get_children():
		table.remove_child(child)
		child.queue_free()
	for header in ["", "Jugador", "Esta carrera", "Puntos"]:
		_add_cell(header, Color(1, 1, 1, 0.6))
	for i in rows.size():
		var row = rows[i]
		var color = Color.WHITE
		_add_cell("%dº" % (i + 1), color)
		_add_cell("● " + row[0] + ("  ¡Listo!" if row.size() > 4 and row[4] else ""), row[1])
		_add_cell(row[2], color)
		_add_cell(str(row[3]), color, true)

func _add_cell(text: String, color: Color, align_right := false) -> void:
	var label = Label.new()
	label.text = text
	label.add_theme_color_override("font_color", color)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL if text.begins_with("●") else Control.SIZE_FILL
	if align_right:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	table.add_child(label)
