class_name UiKit
extends RefCounted
## Shared look for menu screens, so every label and button matches without a
## theme file. All sizes are in the 720-wide design space.

const INK: Color = Color(0.96, 0.93, 0.87)
const INK_SOFT: Color = Color(0.79, 0.74, 0.82)
const ACCENT: Color = Color(1.0, 0.82, 0.45)
const PANEL: Color = Color(0.13, 0.1, 0.18, 0.82)
const PANEL_LINE: Color = Color(0.36, 0.3, 0.45)
## Labels at least this large are headings.
const TITLE_SIZE: int = 50

static var _button_styles: Dictionary = {}


static func label(text: String, size: int = 30, soft: bool = false) -> Label:
	var node: Label = Label.new()
	node.text = text
	node.add_theme_font_size_override("font_size", size)
	node.add_theme_color_override("font_color", INK_SOFT if soft else INK)
	# Big headings use the display font; it is wider, so it is set a little smaller.
	if size >= TITLE_SIZE:
		node.add_theme_font_override("font", Sprites.TITLE_FONT)
		node.add_theme_font_size_override("font_size", roundi(size * 0.72))
	node.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	node.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return node


## A full-width button that calls on_pressed. primary marks the main action.
static func button(text: String, on_pressed: Callable, primary: bool = false) -> Button:
	var node: Button = Button.new()
	node.text = text
	node.custom_minimum_size = Vector2(0.0, 92.0)
	node.add_theme_font_size_override("font_size", 32)
	style_button(node, primary)
	node.pressed.connect(AudioService.play_click)
	node.pressed.connect(on_pressed)
	return node


## Gives a button made elsewhere (in a scene file) the shared look.
static func style_button(node: Button, primary: bool = false) -> void:
	node.add_theme_color_override("font_color", INK)
	node.add_theme_color_override("font_disabled_color", INK_SOFT)
	for state: String in ["normal", "hover", "pressed", "disabled", "focus"]:
		node.add_theme_stylebox_override(state, _button_style(state, primary))


static func column(separation: int = 16) -> VBoxContainer:
	var node: VBoxContainer = VBoxContainer.new()
	node.add_theme_constant_override("separation", separation)
	return node


static func row(separation: int = 16) -> HBoxContainer:
	var node: HBoxContainer = HBoxContainer.new()
	node.add_theme_constant_override("separation", separation)
	return node


## Fills parent with a dimming sheet plus a centred column that stays clear
## of notches, and returns the column to put content in.
static func screen(parent: Control, dim: float) -> VBoxContainer:
	var sheet: ColorRect = ColorRect.new()
	sheet.color = Color(0.08, 0.06, 0.12, dim)
	sheet.set_anchors_preset(Control.PRESET_FULL_RECT)
	parent.add_child(sheet)
	var margin: MarginContainer = MarginContainer.new()
	margin.set_script(preload("res://scenes/ui/safe_margin.gd"))
	margin.padding = 48
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	parent.add_child(margin)
	# Wide screens (tablets, landscape) keep the column at a comfortable width.
	var centre: CenterContainer = CenterContainer.new()
	margin.add_child(centre)
	var content: VBoxContainer = column()
	content.custom_minimum_size = Vector2(600.0, 0.0)
	centre.add_child(content)
	return content


static func _button_style(state: String, primary: bool) -> StyleBoxFlat:
	var key: String = "%s/%s" % [state, primary]
	if _button_styles.has(key):
		return _button_styles[key]
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = PANEL.lightened(0.12) if state in ["hover", "pressed"] else PANEL
	if state == "disabled":
		style.bg_color = Color(PANEL, 0.4)
	style.border_color = ACCENT if primary or state == "focus" else PANEL_LINE
	style.set_border_width_all(2)
	style.set_corner_radius_all(18)
	style.set_content_margin_all(18.0)
	_button_styles[key] = style
	return style
