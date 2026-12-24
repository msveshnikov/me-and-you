class_name Look
## Font sizes are multiples of 8 (one pixel of Tiny5 = size / 8).
## Shared pixel look of the interface: theme, fonts, colours, small builders.

const INK := Color("54444e")
const SOFT := Color("8a7680")
const ACCENT := Color("c2607c")

static var _theme: Theme
static var _font: FontVariation


static func touch() -> bool:
	return DisplayServer.is_touchscreen_available()


static func font() -> Font:
	if _font == null:
		_font = FontVariation.new()
		_font.base_font = load("res://assets/fonts/Tiny5.ttf")
	return _font


## Latin only: the name of the game on the first screen
static func title_font() -> Font:
	var f := FontVariation.new()
	f.base_font = load("res://assets/fonts/PixelifySans.ttf")
	f.variation_opentype = {"wght": 500}
	return f


static func box(tex: String, margin := 14, pad := 14) -> StyleBoxTexture:
	var s := StyleBoxTexture.new()
	s.texture = load("res://assets/ui/%s.png" % tex)
	s.set_texture_margin_all(margin)
	s.content_margin_left = pad; s.content_margin_right = pad
	s.content_margin_top = pad * 0.6; s.content_margin_bottom = pad * 0.7
	return s


static func theme() -> Theme:
	if _theme:
		return _theme
	var t := Theme.new()
	t.default_font = font()
	t.default_font_size = 24
	for c in ["Label", "Button", "LineEdit", "CheckBox"]:
		t.set_color("font_color", c, INK)
	for c in ["font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color"]:
		t.set_color(c, "Button", INK)
		t.set_color(c, "CheckBox", INK)
	t.set_color("font_disabled_color", "Button", Color(INK, 0.4))
	t.set_stylebox("normal", "Button", box("btn", 12, 18))
	t.set_stylebox("hover", "Button", box("btn_hover", 12, 18))
	t.set_stylebox("focus", "Button", box("btn_hover", 12, 18))
	t.set_stylebox("pressed", "Button", box("btn_down", 12, 18))
	t.set_stylebox("disabled", "Button", box("btn", 12, 18))
	t.set_stylebox("panel", "PanelContainer", box("panel", 14, 24))
	t.set_stylebox("normal", "LineEdit", box("slot", 12, 14))
	t.set_stylebox("focus", "LineEdit", box("slot", 12, 14))
	t.set_color("font_placeholder_color", "LineEdit", Color(INK, 0.5))
	t.set_color("caret_color", "LineEdit", INK)
	var groove := StyleBoxFlat.new()
	groove.bg_color = Color("c9b8a8"); groove.set_border_width_all(3); groove.border_color = INK
	groove.content_margin_top = 7; groove.content_margin_bottom = 7
	var fill := groove.duplicate()
	fill.bg_color = Color("d98a9c")
	t.set_stylebox("slider", "HSlider", groove)
	t.set_stylebox("grabber_area", "HSlider", fill)
	t.set_stylebox("grabber_area_highlight", "HSlider", fill)
	var heart := _scaled("res://assets/props/heart.png", 4)
	for i in ["grabber", "grabber_highlight", "grabber_disabled"]:
		t.set_icon(i, "HSlider", heart)
	t.set_constant("separation", "VBoxContainer", 10)
	t.set_constant("separation", "HBoxContainer", 10)
	_theme = t
	return t


static func _scaled(path: String, k: int) -> ImageTexture:
	var im: Image = (load(path) as Texture2D).get_image()
	if im.is_compressed():
		im.decompress()
	im.resize(im.get_width() * k, im.get_height() * k, Image.INTERPOLATE_NEAREST)
	return ImageTexture.create_from_image(im)


static func button(text: String, action: Callable, width := 0.0) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(width, 48)
	b.pressed.connect(func() -> void:
		Audio.play("click")
		action.call())
	b.mouse_entered.connect(func() -> void: if not b.disabled: Audio.play("hover", 0.5))
	return b


static func icon_button(icon: String, hint: String, action: Callable) -> Button:
	var b := button("", action)
	b.icon = load("res://assets/ui/%s.png" % icon)
	b.tooltip_text = hint
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.custom_minimum_size = Vector2(84, 78) if touch() else Vector2(62, 58)
	b.focus_mode = Control.FOCUS_NONE
	return b


static func label(text: String, size := 24, color := INK) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l


## Full-screen dimmed layer with a centred panel; returns the content box
static func window(root: Control, title: String, width: float, on_close: Callable) -> VBoxContainer:
	root.theme = theme()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color(0.13, 0.09, 0.12, 0.55)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size.x = width
	center.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	panel.add_child(v)
	var head := HBoxContainer.new()
	v.add_child(head)
	var l := label(title, 40)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(l)
	var x := button("×", on_close, 48)
	x.focus_mode = Control.FOCUS_NONE
	head.add_child(x)
	return v
