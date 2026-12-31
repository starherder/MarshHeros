extends ColorRect

signal closed

const Preferences = preload("res://ui/preferences.gd")

@export var preferences: Preferences

@onready var fullscreen: CheckButton = %Fullscreen
@onready var volume: HSlider = %Volume
@onready var volume_label: Label = %VolumeLabel


func _ready() -> void:
	%Done.pressed.connect(close_settings)
	fullscreen.toggled.connect(_toggle_fullscreen)
	volume.value_changed.connect(_change_volume)
	preferences.restore()
	_refresh_controls()


func open_settings() -> void:
	_refresh_controls()
	show()


func close_settings() -> void:
	preferences.save()
	hide()
	closed.emit()


func _refresh_controls() -> void:
	fullscreen.set_pressed_no_signal(preferences.fullscreen)
	volume.set_value_no_signal(preferences.volume)
	volume_label.text = "%d%%" % preferences.volume


func _toggle_fullscreen(enabled: bool) -> void:
	preferences.fullscreen = enabled
	preferences.apply_display()
	preferences.save()


func _change_volume(value: float) -> void:
	preferences.volume = roundi(value)
	preferences.apply_volume()
	volume_label.text = "%d%%" % preferences.volume


func _unhandled_input(event: InputEvent) -> void:
	if is_visible_in_tree() and event.is_action_pressed(&"ui_cancel"):
		close_settings()
		get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and is_visible_in_tree():
		preferences.save()
