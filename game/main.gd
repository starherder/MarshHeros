extends Node

const Board = preload("res://play/board.gd")
const Preferences = preload("res://config/preferences.gd")
const BOARD_SCENE: PackedScene = preload("res://play/board.tscn")

@export var preferences: Preferences

@onready var menu: Control = %Menu
@onready var settings: Control = %Settings
@onready var hud: Control = %HUD
@onready var music: AudioStreamPlayer = %Music
@onready var fullscreen: CheckButton = %Fullscreen
@onready var volume: HSlider = %Volume
@onready var volume_label: Label = %VolumeLabel
@onready var hint: Label = %Hint

var board: Board


func _ready() -> void:
	preferences.restore()
	get_window().title = tr("TITLE")
	%Version.text = tr("VERSION") % ProjectSettings.get_setting("application/config/version")
	%Start.pressed.connect(_start)
	%Options.pressed.connect(_show_settings)
	%Done.pressed.connect(_close_settings)
	%Back.pressed.connect(_return_to_menu)
	fullscreen.toggled.connect(_toggle_fullscreen)
	volume.value_changed.connect(_change_volume)


func _show_settings() -> void:
	fullscreen.set_pressed_no_signal(preferences.fullscreen)
	volume.set_value_no_signal(preferences.volume)
	volume_label.text = "%d%%" % preferences.volume
	%Actions.hide()
	settings.show()


func _toggle_fullscreen(enabled: bool) -> void:
	preferences.fullscreen = enabled
	preferences.apply_display()
	preferences.save()


func _change_volume(value: float) -> void:
	preferences.volume = roundi(value)
	preferences.apply_volume()
	volume_label.text = "%d%%" % preferences.volume


func _close_settings() -> void:
	preferences.save()
	settings.hide()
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
		if settings.visible:
			_close_settings()
		elif board != null:
			_return_to_menu()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and settings.visible:
		preferences.save()
