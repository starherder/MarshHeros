extends Node

const Board = preload("res://play/board.gd")
const Preferences = preload("res://ui/preferences.gd")
const Settings = preload("res://ui/settings.gd")
const BOARD_SCENE: PackedScene = preload("res://scenes/demo.tscn")

@export var preferences: Preferences

@onready var menu: Control = %Menu
@onready var settings: Settings = %Settings
@onready var hud: Control = %HUD
@onready var music: AudioStreamPlayer = %Music
@onready var hint: Label = %Hint

var board: Board


func _enter_tree() -> void:
	(get_node("UI/Menu/Settings") as Settings).preferences = preferences


func _ready() -> void:
	get_window().title = tr("TITLE")
	%Version.text = tr("VERSION") % ProjectSettings.get_setting("application/config/version")
	%Start.pressed.connect(_start)
	%Options.pressed.connect(_show_settings)
	settings.closed.connect(_close_settings)
	%Back.pressed.connect(_return_to_menu)


func _show_settings() -> void:
	%Actions.hide()
	settings.open_settings()


func _close_settings() -> void:
	%Actions.show()


func _start() -> void:
	menu.hide()
	board = BOARD_SCENE.instantiate() as Board
	board.selection_changed.connect(_update_hint)
	board.player_died.connect(_on_player_died)
	add_child(board)
	_update_hint(false)
	hud.show()
	music.play()


func _update_hint(selected: bool) -> void:
	hint.text = "HINT_MOVE" if selected else "HINT_SELECT"


func _on_player_died() -> void:
	hint.text = "HINT_DEAD"


func _return_to_menu() -> void:
	music.stop()
	board.queue_free()
	board = null
	hud.hide()
	menu.show()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel"):
		if board != null:
			_return_to_menu()
