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
var stats: Survival
var inv: Inventory
var gauges: Dictionary = {}
var quick := HBoxContainer.new()
var quick_state := ""
var selected := ""
var tab := 0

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
	var top := HBoxContainer.new()
	top.position = Vector2(14, 10)
	top.add_theme_constant_override("separation", 4)
	root.add_child(top)
	var colors: Dictionary = {"vida": Color(0.9, 0.3, 0.3), "fome": Color(0.95, 0.62, 0.2), "sede": Color(0.3, 0.65, 0.95),
		"energia": Color(0.95, 0.85, 0.3), "sono": Color(0.65, 0.55, 0.95), "temp": Color(0.36, 0.8, 0.55)}
	for id: String in colors:
		var g := Gauge.new(id, colors[id])
		top.add_child(g)
		gauges[id] = g
	var back := PanelContainer.new()
	back.position = Vector2(14, 98)
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	back.add_theme_stylebox_override("panel", style(Color(0.01, 0.03, 0.02, 0.55), Color(0.36, 0.72, 0.45, 0.25)))
	root.add_child(back)
	var box := VBoxContainer.new()
	back.add_child(box)
	box.add_child(info)
	goal.custom_minimum_size.x = 400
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
	quick.anchor_left = 0.5
	quick.anchor_right = 0.5
	quick.anchor_top = 1.0
	quick.anchor_bottom = 1.0
	quick.grow_horizontal = Control.GROW_DIRECTION_BOTH
	quick.offset_top = -92
	quick.offset_bottom = -14
	root.add_child(quick)
	_touch_button("atirar", "ATIRAR", Vector2(-190, -420))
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

func refresh(who: Survival, weather: Weather, delta: float) -> void:
	gauges.vida.put(who.saude, "%d" % int(who.saude))
	gauges.fome.put(who.fome, "%d" % int(who.fome))
	gauges.sede.put(who.sede, "%d" % int(who.sede))
	gauges.energia.put(who.energia, "%d" % int(who.energia))
	gauges.sono.put(who.sono, "%d" % int(who.sono))
	gauges.temp.put(clampf((who.temperatura - 33.0) * 25.0, 0.0, 100.0), "%.1f°" % who.temperatura)
	info.text = "%02d:%02d  %s" % [int(weather.hora), int(fmod(weather.hora, 1.0) * 60.0), weather.nome()]
	hint_time -= delta
	if hint_time <= 0.0:
		hint.text = ""
	if inv:
		(buttons["atirar"] as Control).visible = inv.count("arco") > 0 and not (buttons["confirmar"] as Control).visible
		(buttons["atirar"] as Label).text = "ATIRAR\n%d flechas" % inv.count("flecha")
		_update_quick()

# atalhos de comida, água e bandagem na parte de baixo
func _update_quick() -> void:
	var ids: Array[String] = []
	for id: String in ["agua_limpa", "carne_assada", "peixe_assado", "cogumelo_assado", "fruta", "bandagem"]:
		if inv.count(id) > 0 and ids.size() < 4:
			ids.append(id)
	var state := ""
	for id in ids:
		state += "%s%d;" % [id, inv.count(id)]
	if state == quick_state:
		return
	quick_state = state
	for c in quick.get_children():
		c.queue_free()
		quick.remove_child(c)
	for id in ids:
		quick.add_child(_slot(id, inv.count(id), Vector2(76, 76)))

func _slot(id: String, amount: int, size: Vector2) -> Control:
	var slot := Panel.new()
	slot.custom_minimum_size = size
	slot.add_theme_stylebox_override("panel", style(Color(0.02, 0.05, 0.035, 0.85), GREEN if id == selected else Color(0.36, 0.72, 0.45, 0.35)))
	slot.set_meta("item", id)
	var icon := ItemIcon.new(id)
	icon.position = (size - Vector2(56, 56)) / 2.0
	slot.add_child(icon)
	var n := Label.new()
	n.text = str(amount)
	n.position = Vector2(size.x - 26, size.y - 28)
	n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slot.add_child(n)
	return slot

func say(text: String) -> void:
	hint.text = text
	hint_time = 3.0

func _clear() -> void:
	panel.visible = true
	release()
	for c in list.get_children():
		c.queue_free()
		list.remove_child(c)

func show_backpack(bag: Inventory) -> void:
	inv = bag
	_clear()
	var tabs := HBoxContainer.new()
	for i in 3:
		var names: Array[String] = ["MOCHILA", "FABRICAR", "PERSONAGEM"]
		var b := button(names[i], 24)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.modulate = Color(1, 1, 1, 1.0 if i == tab else 0.55)
		b.pressed.connect(func() -> void:
			tab = i
			show_backpack(inv))
		tabs.add_child(b)
	var close := button("X", 24)
	close.custom_minimum_size.x = 70
	close.pressed.connect(func() -> void: panel.visible = false)
	tabs.add_child(close)
	list.add_child(tabs)
	if tab == 0:
		_tab_items()
	elif tab == 1:
		_tab_craft()
	else:
		_tab_character()

func _tab_items() -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	list.add_child(row)
	var grid := GridContainer.new()
	grid.columns = 6
	row.add_child(grid)
	var keys: Array = inv.items.keys()
	if not keys.has(selected):
		selected = str(keys[0]) if not keys.is_empty() else ""
	for i in maxi(24, keys.size()):
		if i >= keys.size():
			var empty := Panel.new()
			empty.custom_minimum_size = Vector2(92, 92)
			empty.mouse_filter = Control.MOUSE_FILTER_IGNORE
			empty.add_theme_stylebox_override("panel", style(Color(0.03, 0.05, 0.04, 0.6), Color(1, 1, 1, 0.07)))
			grid.add_child(empty)
			continue
		var id: String = keys[i]
		var slot := _slot(id, inv.count(id), Vector2(92, 92))
		slot.gui_input.connect(_slot_input.bind(id))
		slot.set_drag_forwarding(_drag.bind(slot, id), _can_drop, _dropped.bind(id))
		grid.add_child(slot)
	var detail := VBoxContainer.new()
	detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(detail)
	if selected == "":
		var l := Label.new()
		l.text = "Mochila vazia. Toque em AÇÃO perto de árvores, pedras, galhos e arbustos."
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		detail.add_child(l)
		return
	var d: Dictionary = Items.DATA[selected]
	var item := selected
	var big := ItemIcon.new(item)
	big.scale = Vector2(2, 2)
	var holder := Control.new()
	holder.custom_minimum_size = Vector2(112, 118)
	holder.add_child(big)
	detail.add_child(holder)
	var name_label := Label.new()
	name_label.text = "%s  x%d" % [d.nome, inv.count(item)]
	name_label.add_theme_font_size_override("font_size", 30)
	name_label.add_theme_color_override("font_color", GREEN)
	detail.add_child(name_label)
	var desc := Label.new()
	desc.text = str(d.desc)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail.add_child(desc)
	if d.get("usar", false):
		var u := button("USAR", 24)
		u.pressed.connect(func() -> void: use_item.emit(item))
		detail.add_child(u)
	if not d.get("missao", false):
		var x := button("DESCARTAR 1", 22)
		x.pressed.connect(func() -> void: drop_item.emit(item))
		detail.add_child(x)

func _slot_input(event: InputEvent, id: String) -> void:
	var click := event as InputEventMouseButton
	if click and not click.pressed and click.button_index == MOUSE_BUTTON_LEFT and selected != id:
		selected = id
		show_backpack(inv)

func _tab_craft() -> void:
	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_child(grid)
	for i in Items.RECIPES.size():
		var r: Dictionary = Items.RECIPES[i]
		var out: String = r.saida
		var label := str(Building.NAMES[out]) if r.get("obra", false) else str(Items.DATA[out].nome)
		if int(r.get("qtd", 1)) > 1:
			label += " x%d" % int(r.qtd)
		if r.get("bancada", false):
			label += " [bancada]"
		var parts: PackedStringArray = []
		for id: String in r.custo:
			parts.append("%s %d/%d" % [Items.DATA[id].nome, inv.count(id), r.custo[id]])
		var b := button("%s\n%s" % [label, ", ".join(parts)], 18)
		b.custom_minimum_size = Vector2(440, 74)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.disabled = not inv.can_pay(r.custo)
		b.pressed.connect(func() -> void: craft.emit(i))
		grid.add_child(b)

func _tab_character() -> void:
	if stats == null:
		return
	_title("Nível %d" % stats.nivel(), 34)
	var xp := ProgressBar.new()
	xp.custom_minimum_size = Vector2(0, 26)
	xp.value = stats.xp % 100
	xp.add_theme_stylebox_override("fill", style(GREEN.darkened(0.2), Color(0, 0, 0, 0)))
	list.add_child(xp)
	var gear: PackedStringArray = []
	for id: String in ["machado", "picareta", "lanca", "arco", "tocha", "casaco", "vara"]:
		if inv.count(id) > 0:
			gear.append(str(Items.DATA[id].nome))
	_title("Dias sobrevividos: %d\nChance de coleta extra: %d%%\nEstado: %s\nEquipamento: %s" % [
		stats.dia, mini((stats.nivel() - 1) * 10, 50), "ferido" if stats.ferido else "bem",
		", ".join(gear) if not gear.is_empty() else "nenhum"], 24)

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
			for slot in quick.get_children():
				if (slot as Control).get_global_rect().has_point(t.position):
					use_item.emit(str(slot.get_meta("item")))
					return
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
