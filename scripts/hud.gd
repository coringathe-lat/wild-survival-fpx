class_name Hud
extends CanvasLayer

signal action(name: String)
signal use_item(id: String)
signal drop_item(id: String)
signal craft(index: int)
signal transfer(id: String, store: bool)
signal reorder(from_id: String, to_id: String)

const GREEN := Color(0.36, 0.72, 0.45)

var player: Player
var root := Control.new()
var bars: Dictionary = {}
var info := Label.new()
var hint := Label.new()
var goal := Label.new()
var minimap := MiniMap.new()
var panel: PanelContainer
var list := VBoxContainer.new()
var buttons: Dictionary = {}
var stick_id := -1
var look_id := -1
var stick_origin := Vector2.ZERO
var knob := ColorRect.new()
var hint_time := 0.0

static func style(color: Color, border: Color = GREEN) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.border_color = border
	s.set_border_width_all(1)
	s.set_corner_radius_all(8)
	s.set_content_margin_all(10)
	return s

static func button(text: String, size: int = 26) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_size_override("font_size", size)
	b.add_theme_stylebox_override("normal", style(Color(0.02, 0.04, 0.03, 0.88)))
	b.add_theme_stylebox_override("hover", style(Color(0.05, 0.12, 0.08, 0.92)))
	b.add_theme_stylebox_override("pressed", style(Color(0.1, 0.25, 0.15, 0.95)))
	b.custom_minimum_size = Vector2(0, 56)
	return b

func _ready() -> void:
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	if OS.has_feature("mobile"):
		var screen := Vector2(DisplayServer.screen_get_size())
		var safe := Rect2(DisplayServer.get_display_safe_area())
		var k := get_viewport().get_visible_rect().size / screen
		root.offset_left = safe.position.x * k.x
		root.offset_top = safe.position.y * k.y
		root.offset_right = -(screen.x - safe.end.x) * k.x
		root.offset_bottom = -(screen.y - safe.end.y) * k.y
	var back := PanelContainer.new()
	back.position = Vector2(14, 12)
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	back.add_theme_stylebox_override("panel", style(Color(0.01, 0.03, 0.02, 0.62), Color(0.36, 0.72, 0.45, 0.35)))
	root.add_child(back)
	var box := VBoxContainer.new()
	back.add_child(box)
	for n: String in ["Vida", "Fome", "Sede", "Energia", "Sono", "Temperatura"]:
		var row := HBoxContainer.new()
		var l := Label.new()
		l.text = n
		l.custom_minimum_size.x = 130
		var bar := ProgressBar.new()
		bar.custom_minimum_size = Vector2(190, 18)
		bar.show_percentage = false
		bar.add_theme_stylebox_override("background", style(Color(0, 0, 0, 0.6), Color(0, 0, 0, 0)))
		bar.add_theme_stylebox_override("fill", style(GREEN.darkened(0.2), Color(0, 0, 0, 0)))
		var value := Label.new()
		row.add_child(l)
		row.add_child(bar)
		row.add_child(value)
		box.add_child(row)
		bars[n] = [bar, value]
	box.add_child(info)
	goal.custom_minimum_size.x = 420
	goal.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	goal.add_theme_color_override("font_color", GREEN)
	box.add_child(goal)
	hint.set_anchors_preset(Control.PRESET_CENTER_TOP)
	hint.grow_horizontal = Control.GROW_DIRECTION_BOTH
	hint.offset_top = 260
	hint.add_theme_font_size_override("font_size", 24)
	root.add_child(hint)
	_touch_button("pegar", "AÇÃO", Vector2(-190, -300))
	_touch_button("confirmar", "CONSTRUIR", Vector2(-640, -110))
	_touch_button("girar", "GIRAR", Vector2(-640, -220))
	_touch_button("cancelar", "CANCELAR", Vector2(-640, -330))
	set_building(false)
	_touch_button("pular", "PULAR", Vector2(-190, -180))
	_touch_button("agachar", "AGACHAR", Vector2(-340, -110))
	_touch_button("correr", "CORRER", Vector2(-340, -230))
	_touch_button("mochila", "MOCHILA", Vector2(-190, 20), true)
	_touch_button("menu", "PAUSA", Vector2(-340, 20), true)
	_touch_button("mapa", "MAPA", Vector2(-490, 20), true)
	_touch_button("camera", "CÂMERA", Vector2(-640, 20), true)
	minimap.anchor_left = 1.0
	minimap.anchor_right = 1.0
	minimap.offset_left = -220
	minimap.offset_top = 100
	root.add_child(minimap)
	knob.size = Vector2(70, 70)
	knob.color = Color(0.36, 0.72, 0.45, 0.4)
	knob.visible = false
	knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(knob)
	panel = PanelContainer.new()
	panel.add_theme_stylebox_override("panel", style(Color(0.01, 0.02, 0.015, 0.95)))
	panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	panel.offset_left = 140
	panel.offset_right = -140
	panel.offset_top = 40
	panel.offset_bottom = -40
	panel.visible = false
	root.add_child(panel)
	var scroll := ScrollContainer.new()
	panel.add_child(scroll)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list)

func _touch_button(id: String, text: String, offset: Vector2, top: bool = false) -> void:
	var p := Label.new()
	p.text = text
	p.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	p.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	p.add_theme_stylebox_override("normal", style(Color(0.02, 0.04, 0.03, 0.6)))
	p.anchor_left = 1.0
	p.anchor_right = 1.0
	p.anchor_top = 0.0 if top else 1.0
	p.anchor_bottom = p.anchor_top
	p.offset_left = offset.x
	p.offset_top = offset.y
	p.offset_right = offset.x + 130
	p.offset_bottom = offset.y + (64 if top else 90)
	root.add_child(p)
	buttons[id] = p

func set_building(on: bool) -> void:
	for id: String in ["confirmar", "girar", "cancelar"]:
		(buttons[id] as Control).visible = on

func refresh(stats: Survival, weather: Weather, delta: float) -> void:
	var values := {"Vida": stats.saude, "Fome": stats.fome, "Sede": stats.sede, "Energia": stats.energia, "Sono": stats.sono}
	for n: String in values:
		bars[n][0].value = values[n]
		bars[n][1].text = "%d" % int(values[n])
	bars["Temperatura"][0].value = clampf((stats.temperatura - 33.0) * 25.0, 0.0, 100.0)
	bars["Temperatura"][1].text = "%.1f °C" % stats.temperatura
	info.text = "%02d:%02d  %s" % [int(weather.hora), int(fmod(weather.hora, 1.0) * 60.0), weather.nome()]
	hint_time -= delta
	if hint_time <= 0.0:
		hint.text = ""

func say(text: String) -> void:
	hint.text = text
	hint_time = 3.0

func show_backpack(inv: Inventory) -> void:
	panel.visible = true
	release()
	for c in list.get_children():
		c.queue_free()
	var close := button("FECHAR")
	close.pressed.connect(func() -> void: panel.visible = false)
	list.add_child(close)
	_title("MOCHILA")
	if inv.items.is_empty():
		_title("Vazia. Aproxime-se de árvores, pedras, galhos e arbustos e toque em AÇÃO.", 20)
	for id: String in inv.items:
		var d: Dictionary = Items.DATA[id]
		var row := _row(id, inv.count(id), str(d.desc))
		if d.get("usar", false):
			var u := button("USAR", 20)
			u.pressed.connect(func() -> void: use_item.emit(id))
			row.add_child(u)
		if not d.get("missao", false):
			var x := button("DESCARTAR", 20)
			x.pressed.connect(func() -> void: drop_item.emit(id))
			row.add_child(x)
		# arrastar o ícone de um item sobre outro troca a ordem
		var icon := row.get_child(0) as Control
		icon.mouse_filter = Control.MOUSE_FILTER_STOP
		icon.set_drag_forwarding(_drag.bind(icon, id), _can_drop, _dropped.bind(id))
	_title("FABRICAR")
	for i in Items.RECIPES.size():
		var r: Dictionary = Items.RECIPES[i]
		var parts: PackedStringArray = []
		for id: String in r.custo:
			parts.append("%s %d/%d" % [Items.DATA[id].nome, inv.count(id), r.custo[id]])
		var out: String = r.saida
		var label := str(Building.NAMES[out]) if r.get("obra", false) else str(Items.DATA[out].nome)
		if r.get("bancada", false):
			label += " [bancada]"
		var b := button("%s  (%s)" % [label, ", ".join(parts)], 20)
		b.disabled = not inv.can_pay(r.custo)
		b.pressed.connect(func() -> void: craft.emit(i))
		list.add_child(b)

func _drag(_at: Vector2, icon: Control, id: String) -> Variant:
	icon.set_drag_preview(ItemIcon.new(id))
	return id

func _can_drop(_at: Vector2, data: Variant) -> bool:
	return data is String

func _dropped(_at: Vector2, data: Variant, to_id: String) -> void:
	reorder.emit(str(data), to_id)

func _row(id: String, amount: int, text: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_child(ItemIcon.new(id))
	var l := Label.new()
	l.text = "%s x%d\n%s" % [Items.DATA[id].nome, amount, text]
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	row.add_child(l)
	list.add_child(row)
	return row

func show_pause() -> void:
	panel.visible = true
	release()
	for c in list.get_children():
		c.queue_free()
	_title("PAUSA")
	var back := button("CONTINUAR")
	back.pressed.connect(func() -> void: panel.visible = false)
	list.add_child(back)
	var out := button("SALVAR E SAIR")
	out.pressed.connect(func() -> void: action.emit("sair"))
	list.add_child(out)

func show_map(world: World) -> void:
	panel.visible = true
	release()
	for c in list.get_children():
		c.queue_free()
	var close := button("FECHAR")
	close.pressed.connect(func() -> void: panel.visible = false)
	list.add_child(close)
	_title("MAPA  (norte para cima). Toque para marcar um destino no GPS.", 24)
	var map := MapView.new()
	map.world = world
	map.player = player
	map.target = minimap.target
	map.picked.connect(func(at: Vector2) -> void: minimap.target = at)
	list.add_child(map)

func show_note(title: String, text: String) -> void:
	panel.visible = true
	release()
	for c in list.get_children():
		c.queue_free()
	_title(title)
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", 28)
	list.add_child(l)
	var close := button("CONTINUAR")
	close.pressed.connect(func() -> void: panel.visible = false)
	list.add_child(close)

func show_chest(inv: Inventory, stored: Dictionary) -> void:
	panel.visible = true
	release()
	for c in list.get_children():
		c.queue_free()
	var close := button("FECHAR")
	close.pressed.connect(func() -> void: panel.visible = false)
	list.add_child(close)
	_title("MOCHILA")
	for id: String in inv.items:
		var b := button("GUARDAR", 20)
		b.pressed.connect(func() -> void: transfer.emit(id, true))
		_row(id, inv.count(id), "na mochila").add_child(b)
	_title("CAIXA")
	for id: String in stored:
		var b := button("PEGAR", 20)
		b.pressed.connect(func() -> void: transfer.emit(id, false))
		_row(id, int(stored[id]), "guardado").add_child(b)

func _title(text: String, size: int = 30) -> void:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", GREEN)
	list.add_child(l)

func release() -> void:
	stick_id = -1
	look_id = -1
	knob.visible = false
	if player:
		player.move_input = Vector2.ZERO

func _input(event: InputEvent) -> void:
	if not visible or panel.visible or player == null:
		return
	if event is InputEventScreenTouch:
		var t := event as InputEventScreenTouch
		if t.pressed:
			for id: String in buttons:
				if (buttons[id] as Control).visible and (buttons[id] as Control).get_global_rect().has_point(t.position):
					action.emit(id)
					return
			if t.position.x < root.size.x * 0.4 and stick_id < 0:
				stick_id = t.index
				stick_origin = t.position
				knob.position = t.position - knob.size / 2.0
				knob.visible = true
			elif look_id < 0:
				look_id = t.index
		elif t.index == stick_id:
			stick_id = -1
			knob.visible = false
			player.move_input = Vector2.ZERO
		elif t.index == look_id:
			look_id = -1
	elif event is InputEventScreenDrag:
		var d := event as InputEventScreenDrag
		if d.index == stick_id:
			var v := ((d.position - stick_origin) / 90.0).limit_length(1.0)
			player.move_input = v
			knob.position = stick_origin + v * 90.0 - knob.size / 2.0
		elif d.index == look_id:
			player.look(d.relative)
