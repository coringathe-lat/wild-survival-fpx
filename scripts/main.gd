extends Node

const SAVE := "user://save.json"
const CONFIG := "user://config.json"
const QUALITY: Array = [
	{"nome": "BAIXA", "escala": 0.6, "grama": 0.25, "sombra": false, "fps": 30},
	{"nome": "MÉDIA", "escala": 0.75, "grama": 0.6, "sombra": true, "fps": 30},
	{"nome": "ALTA", "escala": 0.9, "grama": 1.0, "sombra": true, "fps": 45},
	{"nome": "ULTRA", "escala": 1.0, "grama": 1.6, "sombra": true, "fps": 60},
]

var quality := 1
var volume := 1.0
var sensitivity := 1.0
var done: Dictionary = {}

const GOALS: Array = [
	["pecas", "Ache as 3 peças do rádio: cabana, caverna e acampamento (veja o MAPA)"],
	["radio", "Monte o rádio de resgate e use AÇÃO nele"],
	["machado", "Fabrique um machado (2 galhos, 2 pedras, 2 fibras)"],
	["fogueira", "Acenda uma fogueira"],
	["agua", "Consiga água limpa: ferva ou colete da chuva"],
	["cozinhar", "Asse um cogumelo na fogueira"],
	["abrigo", "Construa uma barraca, abrigo ou cabana"],
	["caverna", "Encontre a caverna (nordeste)"],
	["cabana_velha", "Encontre a cabana abandonada (noroeste)"],
]
var menu := CanvasLayer.new()
var game: Node3D
var world: World
var player: Player
var weather: Weather
var hud: Hud
var sfx: Sfx
var music := AudioStreamPlayer.new()
var stats: Survival
var inv: Inventory
var animals: Animals
var building: Building
var chest: Dictionary = {}
var playing := false
var paused := false
var predators: Predators
var rescue_day := 0
var opened: Array = []

const LOOT: Dictionary = {
	"aviao": {"agua_limpa": 2, "fruta": 3, "bandagem": 1},
	"torre": {"arco": 1, "flecha": 10, "bandagem": 2},
	"ruinas1": {"casaco": 1, "carne_assada": 3},
	"ruinas2": {"picareta": 1, "flecha": 15, "agua_limpa": 2},
}

const NOTES: Dictionary = {
	"bateria": "\"Dia 12. A bateria do rádio ainda tem carga. Deixei-a na cabana. A antena ficou na caverna, a nordeste: corri para lá quando os lobos vieram.\"",
	"antena": "\"Dia 15. Os lobos não chegam perto do fogo. Perdi a antena aqui no escuro. A placa do rádio ficou no acampamento, a sudoeste.\"",
	"placa": "\"Dia 19. Com bateria, antena e placa dá para montar o rádio. Quem achar isto: chame o resgate e aguente até a manhã seguinte.\"",
}
var last_hour := 8.0
var fishing := false
var keys_moving := false
var rain_timer := 0.0
var autosave := 0.0

func _ready() -> void:
	get_tree().quit_on_go_back = false
	var cfg := _read(CONFIG)
	quality = clampi(int(cfg.get("qualidade", 1)), 0, 3)
	volume = clampf(float(cfg.get("volume", 1.0)), 0.0, 1.0)
	sensitivity = clampf(float(cfg.get("sensibilidade", 1.0)), 0.5, 2.0)
	_apply_volume()
	add_child(menu)
	music.stream = Sfx.music_stream()
	music.volume_db = -14.0
	add_child(music)
	print("WILD SURVIVAL FPX ", ProjectSettings.get_setting("application/config/version"))
	if "--autostart" in OS.get_cmdline_user_args():
		_start(false)
		# teste automático: exercita construção, mochila e salvamento
		var k := 0
		for tipo: String in Building.NAMES:
			building.add(tipo, player.position + Vector3(6 + k * 5, 0, 8), 0.0)
			k += 1
		for id: String in Items.DATA:
			inv.add(id, 2)
		_use("fruta")
		hud.show_chest(inv, {"pedra": 1})
		hud.show_backpack(inv)
		building.start("cabana")
		building.update_ghost(player)
		player.hands.swing()
		_save()
		print("AUTOSTART OK")
	else:
		_main_menu()

func _read(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return d if d is Dictionary else {}

func _write(path: String, data: Dictionary) -> void:
	var f := FileAccess.open(path + ".tmp", FileAccess.WRITE)
	if f == null:
		push_error("Não foi possível salvar")
		return
	f.store_string(JSON.stringify(data))
	f.close()
	DirAccess.rename_absolute(path + ".tmp", path)

func _screen(title: String) -> VBoxContainer:
	for c in menu.get_children():
		c.queue_free()
	var bg := ColorRect.new()
	bg.color = Color(0.015, 0.025, 0.018)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	menu.add_child(bg)
	if ResourceLoader.exists("res://textures/capa.png"):
		var photo := TextureRect.new()
		photo.texture = load("res://textures/capa.png")
		photo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		photo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		photo.set_anchors_preset(Control.PRESET_FULL_RECT)
		menu.add_child(photo)
		photo.pivot_offset = get_viewport().get_visible_rect().size / 2.0
		var zoom := photo.create_tween().set_loops()
		zoom.tween_property(photo, "scale", Vector2(1.12, 1.12), 14.0).set_trans(Tween.TRANS_SINE)
		zoom.tween_property(photo, "scale", Vector2.ONE, 14.0).set_trans(Tween.TRANS_SINE)
	var gradient := Gradient.new()
	gradient.set_color(0, Color(0, 0.02, 0.01, 0.95))
	gradient.set_color(1, Color(0, 0.02, 0.01, 0.0))
	var fade := GradientTexture2D.new()
	fade.gradient = gradient
	var shade := TextureRect.new()
	shade.texture = fade
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.anchor_right = 0.75
	menu.add_child(shade)
	var box := VBoxContainer.new()
	box.anchor_bottom = 1.0
	box.offset_left = 90
	box.offset_right = 530
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 12)
	menu.add_child(box)
	var l := Label.new()
	l.text = title
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", 62 if title == "WILD SURVIVAL FPX" else 42)
	l.add_theme_color_override("font_color", Color.WHITE)
	l.add_theme_color_override("font_outline_color", Color(0.05, 0.2, 0.1))
	l.add_theme_constant_override("outline_size", 12)
	box.add_child(l)
	var line := ColorRect.new()
	line.color = Hud.GREEN
	line.custom_minimum_size = Vector2(0, 4)
	box.add_child(line)
	return box

func _item(box: VBoxContainer, text: String, callback: Callable) -> Button:
	var b := Hud.button(text)
	b.pressed.connect(callback)
	box.add_child(b)
	return b

func _main_menu() -> void:
	if not music.playing:
		music.play()
	var box := _screen("WILD SURVIVAL FPX")
	_item(box, "NOVO JOGO", func() -> void: _start(false))
	var cont := _item(box, "CONTINUAR", func() -> void: _start(true))
	cont.disabled = _read(SAVE).is_empty()
	_item(box, "CONFIGURAÇÕES", _settings)
	_item(box, "CRÉDITOS", _credits)

func _settings() -> void:
	var box := _screen("CONFIGURAÇÕES")
	for i in QUALITY.size():
		var mark := "● " if i == quality else ""
		_item(box, mark + str(QUALITY[i].nome), func() -> void:
			quality = i
			_save_config()
			_settings())
	_item(box, "VOLUME: %d%%" % roundi(volume * 100.0), func() -> void:
		volume = 0.0 if volume >= 1.0 else volume + 0.25
		_apply_volume()
		_save_config()
		_settings())
	_item(box, "SENSIBILIDADE: %.2f" % sensitivity, func() -> void:
		sensitivity = 0.5 if sensitivity >= 2.0 else sensitivity + 0.25
		_save_config()
		_settings())
	_item(box, "VOLTAR", _main_menu)

func _save_config() -> void:
	_write(CONFIG, {"qualidade": quality, "volume": volume, "sensibilidade": sensitivity})

func _apply_volume() -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(volume * volume, 0.0001)))

func _complete(id: String) -> void:
	if not done.has(id):
		done[id] = true
		_gain(30)
		hud.say("Objetivo concluído!")

func _gain(points: int) -> void:
	var before := stats.nivel()
	stats.xp += points
	if stats.nivel() > before:
		hud.say("Nível %d! Mais chance de coleta extra." % stats.nivel())

const PREY: Dictionary = {"veado": [3, 2], "coelho": [1, 0], "esquilo": [1, 0], "ave": [1, 0], "morto": [2, 2], "urso": [6, 4]}

func _reward(result: String) -> void:
	if result == "ferido":
		hud.say("Acertou!")
		return
	var loot: Array = PREY[result]
	inv.add("carne", int(loot[0]))
	if int(loot[1]) > 0:
		inv.add("couro", int(loot[1]))
	_gain(40)
	sfx.pickup.play()
	var label := "Lobo" if result == "morto" else result.capitalize()
	hud.say("%s abatido: +%d carne%s" % [label, loot[0], ", +%d couro" % loot[1] if int(loot[1]) > 0 else ""])

func _shoot() -> void:
	if inv.count("arco") == 0:
		return
	if not inv.remove("flecha"):
		hud.say("Sem flechas. Fabrique na mochila.")
		return
	var from := player.global_position + Vector3(0, 1.5, 0)
	var dir := -player.camera.global_transform.basis.z
	player.hands.swing()
	player.avatar.act()
	sfx.bite.pitch_scale = 2.0
	sfx.bite.play()
	var arrow := MeshInstance3D.new()
	var shaft := BoxMesh.new()
	shaft.size = Vector3(0.025, 0.025, 0.7)
	arrow.mesh = shaft
	arrow.material_override = Creatures.flat(Color(0.5, 0.35, 0.2))
	game.add_child(arrow)
	arrow.look_at_from_position(from + dir, from + dir * 20.0)
	var tween := arrow.create_tween()
	tween.tween_property(arrow, "position", from + dir * 30.0, 0.35)
	tween.tween_callback(arrow.queue_free)
	var result := predators.shoot(from, dir)
	if result == "":
		result = animals.shoot(from, dir)
	if result != "":
		_reward(result)

func _victory() -> void:
	playing = false
	var summary := "Dias: %d    Nível: %d" % [stats.dia, stats.nivel()]
	DirAccess.remove_absolute(SAVE)
	game.queue_free()
	var box := _screen("VOCÊ FOI RESGATADO")
	var l := Label.new()
	l.text = summary
	l.add_theme_font_size_override("font_size", 30)
	box.add_child(l)
	_item(box, "MENU PRINCIPAL", _main_menu)
	music.play()

func _update_goals() -> void:
	var p := Vector2(player.position.x, player.position.z)
	if world.parts.is_empty():
		_complete("pecas")
	if inv.count("machado") > 0:
		_complete("machado")
	if inv.count("agua_limpa") > 0:
		_complete("agua")
	if not world.fires.is_empty():
		_complete("fogueira")
	if not building.nearest(player.position, ["barraca", "abrigo", "cabana"], 6.0).is_empty():
		_complete("abrigo")
	if p.distance_to(World.CAVE) < 4.0:
		_complete("caverna")
	if p.distance_to(World.CABIN) < 4.0:
		_complete("cabana_velha")
	var text := "Todos os objetivos concluídos. Sobreviva!"
	for g: Array in GOALS:
		if not done.has(g[0]):
			text = "Objetivo: " + str(g[1])
			break
	hud.goal.text = text
	# bússola: -Z é o norte
	var names: Array[String] = ["N", "NO", "O", "SO", "S", "SE", "L", "NE"]
	var dir := posmod(roundi(player.rotation.y / (PI / 4.0)), 8)
	hud.info.text += "   Direção: " + names[dir]

func _credits() -> void:
	var box := _screen("CRÉDITOS")
	var l := Label.new()
	l.text = "WILD SURVIVAL FPX\nTexturas e modelos: Powered by Poly Haven (CC0)\nMotor: Godot Engine (licença MIT)"
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(l)
	_item(box, "VOLTAR", _main_menu)

func _start(load_save: bool) -> void:
	music.stop()
	for c in menu.get_children():
		c.queue_free()
	var q: Dictionary = QUALITY[quality]
	get_viewport().scaling_3d_scale = q.escala
	Engine.max_fps = q.fps
	game = Node3D.new()
	add_child(game)
	stats = Survival.new()
	done = {}
	inv = Inventory.new()
	world = World.new()
	game.add_child(world)
	world.build(q.grama)
	weather = Weather.new()
	game.add_child(weather)
	weather.sun.shadow_enabled = q.sombra
	animals = Animals.new()
	game.add_child(animals)
	animals.setup(world)
	building = Building.new()
	building.world = world
	game.add_child(building)
	predators = Predators.new()
	game.add_child(predators)
	predators.setup(world)
	rescue_day = 0
	opened = []
	sfx = Sfx.new()
	game.add_child(sfx)
	player = Player.new()
	game.add_child(player)
	player.position = Vector3(16, world.height(16, -4) + 0.3, -4)
	hud = Hud.new()
	game.add_child(hud)
	hud.player = player
	hud.stats = stats
	hud.inv = inv
	hud.minimap.setup(MapView.make_image(world), player)
	player.sensitivity = sensitivity
	hud.action.connect(_action)
	hud.use_item.connect(_use)
	hud.drop_item.connect(_drop)
	hud.craft.connect(_craft)
	hud.transfer.connect(_transfer)
	hud.reorder.connect(_reorder)
	if load_save:
		_load()
	else:
		hud.show_note("VOCÊ SE PERDEU", "Seu avião caiu nesta floresta (abra a caixa de suprimentos ao lado dele). Há um diário falando de um rádio desmontado em três peças. Ache-as, monte o rádio e chame o resgate. A primeira está na cabana, a noroeste. Cuidado: à noite há lobos.")
		paused = true
	last_hour = weather.hora
	var have: Array = inv.items.keys()
	for s in building.placed:
		have.append_array((s.itens as Dictionary).keys())
		if s.tipo == "radio":
			have.append_array(World.PARTS.keys())
	world.add_parts(have)
	for id: String in opened:
		if world.crates.has(id):
			(world.crates[id] as Node3D).queue_free()
			world.crates.erase(id)
	playing = true

func _physics_process(delta: float) -> void:
	if not playing:
		return
	if paused:
		if hud.panel.visible:
			return
		paused = false
	_keyboard()
	var run_now := player.running(stats)
	player.move(delta, stats, sfx)
	weather.tick(delta, player.position, world, sfx)
	var covered := not building.nearest(player.position, ["barraca", "abrigo", "cabana"], 2.5).is_empty()
	for site: Vector2 in [World.CAVE, World.CABIN]:
		if Vector2(player.position.x, player.position.z).distance_to(site) < 3.5:
			covered = true
	var rain := 0.0 if covered else weather.chuva
	var coat := inv.count("casaco") > 0
	if coat:
		rain *= 0.3
	stats.tick(delta, run_now, rain, weather.noite() and not covered and not coat, world.near_fire(player.position), player.in_water)
	animals.tick(delta, player.position, run_now, weather.noite())
	building.update_ghost(player)
	var tool := ""
	if weather.noite() and inv.count("tocha") > 0:
		tool = "tocha"
	elif inv.count("machado") > 0:
		tool = "machado"
	elif inv.count("picareta") > 0:
		tool = "picareta"
	if tool != str(player.hands.get_meta("tool", "")):
		player.hands.set_meta("tool", tool)
		player.hands.set_tool(tool)
	building.tick(delta)
	var safe := world.near_fire(player.position) or covered
	var bite := predators.tick(delta, player.position, weather.noite(), safe)
	if bite > 0.0:
		stats.saude = maxf(stats.saude - bite, 0.0)
		player.kick = 0.06
		sfx.bite.pitch_scale = 0.5
		sfx.bite.play()
		hud.say("Uma fera atacou! Use a lança ou fique perto do fogo.")
	if rescue_day > 0 and stats.dia > rescue_day and weather.hora >= 7.0:
		_victory()
		return
	if weather.hora < last_hour:
		stats.dia += 1
		hud.say("Dia %d: você continua vivo" % stats.dia)
	last_hour = weather.hora
	if player.fall_damage > 0.0:
		stats.saude = maxf(stats.saude - player.fall_damage, 0.0)
		player.fall_damage = 0.0
		stats.ferido = true
		hud.say("Você se machucou na queda. Use uma bandagem.")
	player.injured = stats.ferido
	hud.refresh(stats, weather, delta)
	hud.info.text = "Dia %d  Nível %d%s\n%s" % [stats.dia, stats.nivel(), "  FERIDO" if stats.ferido else "", hud.info.text]
	_update_goals()
	# descanso: agachado e parado recupera energia mais rápido
	if player.crouch and player.move_input.length() < 0.1:
		stats.energia = minf(stats.energia + 7.0 * delta, 100.0)
	player.step_pitch = 0.75 if world.on_path(player.position) else 1.15
	autosave += delta
	if autosave > 30.0:
		autosave = 0.0
		_save()
	if stats.saude <= 0.0:
		_death()

func _death() -> void:
	playing = false
	DirAccess.remove_absolute(SAVE)
	game.queue_free()
	var box := _screen("VOCÊ NÃO SOBREVIVEU")
	_item(box, "MENU PRINCIPAL", _main_menu)

func _action(id: String) -> void:
	match id:
		"pular":
			player.jump_queued = true
		"agachar":
			player.crouch = not player.crouch
			hud.say("Agachado" if player.crouch else "Em pé")
		"correr":
			player.run = not player.run
			hud.say("Corrida ligada" if player.run else "Corrida desligada")
		"mapa":
			paused = true
			hud.show_map(world)
		"camera":
			player.third = not player.third
		"mochila":
			hud.show_backpack(inv)
		"menu":
			paused = true
			hud.show_pause()
		"sair":
			paused = false
			_save()
			playing = false
			game.queue_free()
			_main_menu()
		"atirar":
			_shoot()
		"pegar":
			_interact()
		"girar":
			building.ghost_turn += PI / 4.0
		"cancelar":
			building.cancel()
			hud.set_building(false)
		"confirmar":
			_confirm_build()

func _interact() -> void:
	var s := building.nearest(player.position, ["cama", "barraca", "cabana", "bau", "armadilha", "radio"], 2.5)
	var power := 2 if inv.count("lanca") > 0 else 1
	var result := predators.hit(player.position, power)
	if result != "":
		player.hands.swing()
		player.avatar.act()
		sfx.craft.play()
		_reward(result)
		return
	var crate := world.take_crate(player.position)
	if crate != "":
		opened.append(crate)
		var names: PackedStringArray = []
		for id: String in LOOT[crate]:
			inv.add(id, int(LOOT[crate][id]))
			names.append("%s x%d" % [Items.DATA[id].nome, LOOT[crate][id]])
		sfx.pickup.play()
		_gain(25)
		paused = true
		hud.show_note("SUPRIMENTOS", "Você encontrou: " + ", ".join(names))
		return
	var part := world.take_part(player.position)
	if part != "":
		inv.add(part)
		sfx.pickup.play()
		_gain(40)
		paused = true
		hud.show_note(str(Items.DATA[part].nome), str(NOTES[part]))
		return
	if s.is_empty():
		_gather()
	elif s.tipo == "radio":
		if rescue_day == 0:
			rescue_day = stats.dia
			_complete("radio")
			paused = true
			hud.show_note("RESGATE A CAMINHO", "\"Recebemos seu sinal. O helicóptero chega amanhã às 7 horas. Aguente firme.\"")
			_save()
		else:
			hud.say("O resgate chega amanhã às 7 horas")
	elif s.tipo == "armadilha":
		if int(s.itens.get("carne", 0)) > 0:
			s.itens["carne"] = 0
			inv.add("carne")
			_gain(15)
			player.avatar.act()
			hud.say("A armadilha pegou algo: +1 carne")
		else:
			hud.say("Armadilha armada. Volte mais tarde.")
	elif s.tipo == "bau":
		chest = s
		hud.show_chest(inv, chest.itens)
	else:
		_sleep()

func _sleep() -> void:
	if stats.sono > 70.0 and not weather.noite():
		hud.say("Você não está com sono")
		return
	weather.hora = fmod(weather.hora + 8.0, 24.0)
	stats.sono = 100.0
	stats.energia = 100.0
	stats.fome = maxf(stats.fome - 15.0, 0.0)
	stats.sede = maxf(stats.sede - 20.0, 0.0)
	var fade := ColorRect.new()
	fade.color = Color.BLACK
	fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.root.add_child(fade)
	var t := fade.create_tween()
	t.tween_interval(0.6)
	t.tween_property(fade, "modulate:a", 0.0, 1.2)
	t.tween_callback(fade.queue_free)
	_save()
	hud.say("Você dormiu 8 horas. Jogo salvo.")

func _transfer(id: String, store: bool) -> void:
	var stored: Dictionary = chest.itens
	if store:
		if inv.remove(id):
			stored[id] = int(stored.get(id, 0)) + 1
	elif int(stored.get(id, 0)) > 0:
		stored[id] = int(stored[id]) - 1
		if int(stored[id]) == 0:
			stored.erase(id)
		inv.add(id)
	hud.show_chest(inv, stored)

func _reorder(from_id: String, to_id: String) -> void:
	if from_id == to_id or not inv.items.has(from_id) or not inv.items.has(to_id):
		return
	var keys: Array = inv.items.keys()
	var a := keys.find(from_id)
	var b := keys.find(to_id)
	keys[a] = to_id
	keys[b] = from_id
	var sorted: Dictionary = {}
	for k: String in keys:
		sorted[k] = inv.items[k]
	inv.items = sorted
	hud.show_backpack(inv)

func _gather() -> void:
	var pos := player.position
	var r := world.nearest_resource(pos)
	if not r.is_empty():
		var msg := ""
		match r.tipo:
			"arvore":
				var n := 2 if inv.count("machado") > 0 else 1
				inv.add("madeira", n)
				inv.add("fibra")
				stats.energia = maxf(stats.energia - 5.0, 0.0)
				msg = "+%d madeira, +1 fibra" % n
				r.respawn = 8.0
			"pedra":
				var q := 2 if inv.count("picareta") > 0 else 1
				inv.add("pedra", q)
				msg = "+%d pedra" % q
			"cogumelo":
				inv.add("cogumelo")
				msg = "+1 cogumelo"
			"galho":
				inv.add("galho")
				msg = "+1 galho"
			"arbusto":
				inv.add("fruta", 2)
				inv.add("fibra")
				msg = "+2 frutas, +1 fibra"
		player.hands.swing()
		player.avatar.act()
		sfx.pickup.pitch_scale = randf_range(0.9, 1.15)
		sfx.pickup.play()
		player.kick = 0.035
		_gain(3)
		var extra := {"arvore": "madeira", "pedra": "pedra", "galho": "galho", "arbusto": "fruta", "cogumelo": "cogumelo"}
		if randf() < minf((stats.nivel() - 1) * 0.1, 0.5):
			inv.add(extra[r.tipo])
			msg += " (+1 bônus)"
		var target := r.node as Node3D
		var chip := Color(0.55, 0.38, 0.2) if r.tipo == "arvore" or r.tipo == "galho" else Color(0.5, 0.5, 0.48)
		if r.tipo == "arbusto" or r.tipo == "cogumelo":
			chip = Color(0.25, 0.45, 0.15)
		world.burst(target.position + Vector3(0, 1.0 if r.tipo == "arvore" else 0.3, 0), chip)
		if r.tipo == "arvore":
			world.shake(target)
		if r.tipo != "arvore":
			(r.node as Node3D).visible = false
			r.respawn = 180.0
		sfx.step.pitch_scale = 1.6
		sfx.step.play()
		hud.say(msg)
		return
	var near_water := false
	for o: Vector2 in [Vector2.ZERO, Vector2(2, 0), Vector2(-2, 0), Vector2(0, 2), Vector2(0, -2)]:
		if world.height(pos.x + o.x, pos.z + o.y) < World.WATER_Y:
			near_water = true
	if near_water:
		if inv.count("vara") > 0 and inv.count("cantil") == 0:
			_fish()
		elif inv.remove("cantil"):
			inv.add("agua_suja")
			hud.say("Cantil cheio (água não tratada)")
		else:
			stats.sede = minf(stats.sede + 12.0, 100.0)
			stats.saude = maxf(stats.saude - 5.0, 0.0)
			hud.say("Bebeu água não tratada: a saúde caiu")
	elif weather.chuva > 0.3 and inv.remove("cantil"):
		inv.add("agua_limpa")
		hud.say("Cantil cheio com água da chuva")
	else:
		hud.say("Nada para pegar aqui")

func _fish() -> void:
	if fishing:
		return
	fishing = true
	hud.say("Pescando... fique parado")
	player.hands.swing()
	var from := player.position
	var current := game
	await get_tree().create_timer(randf_range(2.5, 5.0)).timeout
	fishing = false
	if not playing or current != game:
		return
	if player.position.distance_to(from) > 1.0:
		hud.say("Você se mexeu e o peixe fugiu")
	elif randf() < 0.65:
		inv.add("peixe")
		player.hands.swing()
		hud.say("Pegou um peixe!")
	else:
		hud.say("Nada desta vez")

func _use(id: String) -> void:
	if id == "agua_suja" and world.near_fire(player.position):
		inv.remove(id)
		inv.add("agua_limpa")
		hud.say("Água fervida")
	elif id == "cogumelo" and world.near_fire(player.position):
		inv.remove(id)
		inv.add("cogumelo_assado")
		_complete("cozinhar")
		hud.say("Cogumelo assado")
	elif id == "peixe" and world.near_fire(player.position):
		inv.remove(id)
		inv.add("peixe_assado")
		hud.say("Peixe assado")
	elif id == "carne" and world.near_fire(player.position):
		inv.remove(id)
		inv.add("carne_assada")
		hud.say("Carne assada")
	elif inv.remove(id):
		sfx.bite.pitch_scale = randf_range(0.8, 1.2)
		sfx.bite.play()
		player.avatar.act()
		player.hands.consume(Items.DATA[id].cor)
		match id:
			"cogumelo":
				stats.fome = minf(stats.fome + 5.0, 100.0)
				stats.saude = maxf(stats.saude - 6.0, 0.0)
			"peixe":
				stats.fome = minf(stats.fome + 10.0, 100.0)
				stats.saude = maxf(stats.saude - 8.0, 0.0)
			"peixe_assado":
				stats.fome = minf(stats.fome + 40.0, 100.0)
			"carne":
				stats.fome = minf(stats.fome + 12.0, 100.0)
				stats.saude = maxf(stats.saude - 10.0, 0.0)
			"carne_assada":
				stats.fome = minf(stats.fome + 55.0, 100.0)
			"bandagem":
				stats.ferido = false
				stats.saude = minf(stats.saude + 25.0, 100.0)
			"cogumelo_assado":
				stats.fome = minf(stats.fome + 25.0, 100.0)
			"fruta":
				stats.fome = minf(stats.fome + 9.0, 100.0)
				stats.sede = minf(stats.sede + 4.0, 100.0)
			"agua_suja":
				stats.sede = minf(stats.sede + 30.0, 100.0)
				stats.saude = maxf(stats.saude - 15.0, 0.0)
				inv.add("cantil")
			"agua_limpa":
				stats.sede = minf(stats.sede + 45.0, 100.0)
				inv.add("cantil")
		hud.say("Usado: " + str(Items.DATA[id].nome))
	hud.show_backpack(inv)

func _drop(id: String) -> void:
	inv.remove(id)
	hud.show_backpack(inv)

func _craft(index: int) -> void:
	var r: Dictionary = Items.RECIPES[index]
	if r.get("bancada", false) and building.nearest(player.position, ["bancada"], 3.5).is_empty():
		hud.panel.visible = false
		hud.say("Chegue perto de uma bancada de trabalho")
		return
	if not inv.can_pay(r.custo):
		return
	if r.get("obra", false):
		# o material só é gasto ao confirmar
		hud.panel.visible = false
		building.start(r.saida)
		building.set_meta("receita", index)
		hud.set_building(true)
		hud.say("Verde pode construir. Toque em CONSTRUIR.")
	else:
		inv.pay(r.custo)
		inv.add(r.saida, int(r.get("qtd", 1)))
		sfx.craft.play()
		_gain(10)
		player.avatar.act()
		player.hands.build()
		hud.show_backpack(inv)

func _confirm_build() -> void:
	if building.ghost == null:
		return
	building.update_ghost(player)
	if not building.valid:
		hud.say("Não dá para construir aqui")
		return
	var r: Dictionary = Items.RECIPES[int(building.get_meta("receita"))]
	if not inv.pay(r.custo):
		return
	building.add(building.ghost_type, building.ghost.position, building.ghost.rotation.y)
	building.cancel()
	hud.set_building(false)
	sfx.craft.play()
	_gain(20)
	player.avatar.act()
	player.hands.build()
	sfx.step.pitch_scale = 0.4
	sfx.step.play()
	_save()

func _save() -> void:
	if stats == null or player == null:
		return
	_write(SAVE, {"versao": 1, "stats": stats.to_dict(), "itens": inv.items, "hora": weather.hora,
		"pos": [player.position.x, player.position.y, player.position.z], "obras": building.to_array(), "objetivos": done, "resgate": rescue_day, "caixas": opened})

func _load() -> void:
	var d := _read(SAVE)
	if d.is_empty():
		return
	stats.from_dict(d.get("stats", {}))
	var saved: Dictionary = d.get("itens", {})
	for id: String in saved:
		if Items.DATA.has(id):
			inv.add(id, int(saved[id]))
	weather.hora = float(d.get("hora", 8.0))
	done = d.get("objetivos", {})
	rescue_day = int(d.get("resgate", 0))
	opened = d.get("caixas", [])
	var p: Array = d.get("pos", [])
	if p.size() == 3:
		player.position = Vector3(p[0], float(p[1]) + 0.1, p[2])
	for o: Dictionary in d.get("obras", []):
		if Building.NAMES.has(o.tipo):
			building.add(o.tipo, Vector3(o.x, 0, o.z), float(o.giro), o.itens)

# Teclado e mouse, para testar no computador.
func _keyboard() -> void:
	if OS.has_feature("mobile"):
		return
	var v := Vector2(
		float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A)),
		float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W)))
	if v != Vector2.ZERO or keys_moving:
		player.move_input = v.limit_length(1.0)
		keys_moving = v != Vector2.ZERO
	var turn := float(Input.is_physical_key_pressed(KEY_RIGHT)) - float(Input.is_physical_key_pressed(KEY_LEFT))
	var tilt := float(Input.is_physical_key_pressed(KEY_DOWN)) - float(Input.is_physical_key_pressed(KEY_UP))
	player.look(Vector2(turn, tilt) * 7.0)

func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if not playing or key == null or not key.pressed or key.echo:
		return
	match key.physical_keycode:
		KEY_E:
			_action("pegar")
		KEY_SPACE:
			_action("pular")
		KEY_C:
			_action("agachar")
		KEY_SHIFT:
			_action("correr")
		KEY_TAB:
			if hud.panel.visible:
				hud.panel.visible = false
			else:
				_action("mochila")
		KEY_ENTER:
			_action("confirmar")
		KEY_R:
			_action("girar")
		KEY_ESCAPE:
			_back()

# Botão voltar do Android
func _back() -> void:
	if not playing:
		return
	if hud.panel.visible:
		hud.panel.visible = false
	elif building.ghost:
		_action("cancelar")
	else:
		_action("menu")

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_back()
	# Android: salva ao minimizar
	if what == NOTIFICATION_APPLICATION_PAUSED and playing:
		_save()
