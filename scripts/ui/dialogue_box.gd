class_name DialogueBox
extends CanvasLayer
## Dark Medieval Dialogue, Lore Reader, Prologue, and Branching Choice overlay.

signal action_selected(action_id: StringName)
signal closed

var _lines: Array[String] = []
var _choices: Array[Dictionary] = []
var _line_idx: int = 0
var _visible_chars: float = 0.0
var _full_text: String = ""

@onready var _panel: PanelContainer = %Panel
@onready var _speaker_label: Label = %SpeakerLabel
@onready var _role_label: Label = %RoleLabel
@onready var _body_label: Label = %BodyLabel
@onready var _choices_box: VBoxContainer = %ChoicesBox
@onready var _btn_next: Button = %BtnNext


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	UITheme.style_panel(_panel, UITheme.CRIMSON, UITheme.PANEL_ELEVATED)
	UITheme.style_crimson_button(_btn_next)
	_btn_next.pressed.connect(_on_next_pressed)


func open_dialogue(speaker: String, role: String, lines: Array[String], choices: Array[Dictionary] = []) -> void:
	_speaker_label.text = "†  %s  †" % speaker
	_role_label.text = role
	_lines = lines.duplicate()
	_choices = choices.duplicate()
	_line_idx = 0
	if _lines.is_empty():
		_lines = ["..."]
	visible = true
	get_tree().paused = true
	_show_current_line()


func close_dialogue() -> void:
	visible = false
	get_tree().paused = false
	closed.emit()


func _show_current_line() -> void:
	_full_text = _lines[_line_idx]
	_body_label.text = _full_text
	_visible_chars = 0.0
	_body_label.visible_characters = 0
	_clear_choices()

	var is_last: bool = (_line_idx >= _lines.size() - 1)
	if is_last and not _choices.is_empty():
		_btn_next.visible = false
		for ch: Dictionary in _choices:
			var btn := Button.new()
			btn.text = "† " + str(ch.get("label", "ตกลง"))
			var act: StringName = ch.get("action", &"close")
			if act == &"close":
				UITheme.style_ice_button(btn)
			else:
				UITheme.style_crimson_button(btn)
			btn.pressed.connect(_on_choice_pressed.bind(act))
			_choices_box.add_child(btn)
	else:
		_btn_next.visible = true
		_btn_next.text = "ปิดหน้าต่าง [G / Space]" if is_last else "ต่อไป (%d/%d) [G / Space]" % [_line_idx + 1, _lines.size()]
	AudioManager.play_sfx(&"dialogue", 0.08)


func _clear_choices() -> void:
	for c: Node in _choices_box.get_children():
		c.queue_free()


func _process(delta: float) -> void:
	if not visible:
		return
	if _body_label.visible_characters >= 0 and _body_label.visible_characters < _full_text.length():
		_visible_chars += delta * 58.0
		_body_label.visible_characters = mini(int(_visible_chars), _full_text.length())


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed(&"pause"):
		get_viewport().set_input_as_handled()
		close_dialogue()
		return
	if event.is_action_pressed(&"interact") or event.is_action_pressed(&"dodge"):
		get_viewport().set_input_as_handled()
		if _body_label.visible_characters < _full_text.length():
			_body_label.visible_characters = _full_text.length()
		elif _btn_next.visible:
			_on_next_pressed()


func _on_next_pressed() -> void:
	if _body_label.visible_characters < _full_text.length():
		_body_label.visible_characters = _full_text.length()
		return
	if _line_idx < _lines.size() - 1:
		_line_idx += 1
		_show_current_line()
	else:
		close_dialogue()


func _on_choice_pressed(action_id: StringName) -> void:
	close_dialogue()
	if action_id != &"close":
		action_selected.emit(action_id)
