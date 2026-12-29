extends Node
# Abre o jogo, percorre os locais e salva uma foto de cada um em shots/.

var main: Node

func _ready() -> void:
	DirAccess.make_dir_recursive_absolute("res://shots")
	main = (load("res://main.tscn") as PackedScene).instantiate()
	add_child(main)
	await _shot("00_menu")
	main.quality = 2
	main._start(false)
	await _shot("00b_historia", 10)
	main.hud.panel.visible = false
	await _view("capa", Vector2(-13, -30), 0.3, 9.5, 0)
	main.hud.visible = false
	main.player.hands.visible = false
	await _shot("capa", 5)
	main.hud.visible = true
	await _view("01_inicio", Vector2(16, -1), 0.0, 9.0, 0)
	await _view("02_floresta", Vector2(-4, -12), 0.8, 12.0, 0)
	await _view("03_lago", Vector2(22, 36), 0.0, 16.0, 0)
	await _view("04_cachoeira", Vector2(-18, -30), 0.0, 11.0, 0)
	await _view("05_caverna", Vector2(36, -24), 0.0, 14.0, 1)
	await _view("06_cabana", Vector2(-37, -19), 0.1, 16.0, 0)
	main.world.add_campfire(Vector3(-35, 0, 29))
	await _view("07_fogueira_noite", Vector2(-35, 33), 0.0, 22.0, 0)
	await _view("07b_noite_sem_fogo", Vector2(2, 2), 0.0, 23.0, 0)
	await _view("07c_lobo", Vector2(2, 2), 0.0, 23.0, 0, 5)
	var wolf: Node3D = main.predators.wolves[0].node
	wolf.visible = true
	wolf.position = Vector3(2, main.world.height(2, -2), -2)
	await _shot("07c_lobo", 4)
	await _view("07d_peca_caverna", Vector2(36, -33), 0.0, 14.0, 0)
	await _view("08_chuva", Vector2(2, 2), 2.5, 13.0, 5)
	var deer: Node3D = main.animals.list[0].node
	deer.position = Vector3(2, main.world.height(2, -3), -3)
	await _view("09_veado", Vector2(2, 2), 0.0, 10.0, 0, 3)
	main.player.third = true
	for i in 4:
		var names: Array[String] = ["veado", "coelho", "esquilo", "ave"]
		var x := -2.6 + i * 1.7
		var shown: Node3D = Creatures.build(names[i])
		shown.position = Vector3(2 + x, main.world.height(2 + x, -2) + 0.05, -2)
		shown.rotation.y = PI / 2.0
		shown.scale = Vector3.ONE * [1.0, 2.0, 2.2, 2.0][i]
		main.game.add_child(shown)
	await _view("16_animais", Vector2(2, 1), 0.0, 11.0, 0)
	for data: Array in [["lobo", -1.0], ["urso", 1.4]]:
		var beast: Node3D = Creatures.build(data[0])
		var bx: float = 30.0 + data[1]
		beast.position = Vector3(bx, main.world.height(bx, 0) + 0.02, 0)
		beast.rotation.y = 1.9
		main.game.add_child(beast)
	await _view("17_feras", Vector2(30, 3.2), 0.0, 14.0, 0)
	await _view("18_aviao", Vector2(16, 0), -0.35, 10.0, 0)
	await _view("19_torre", Vector2(72, -52), 0.0, 15.0, 0)
	await _view("20_ruinas", Vector2(-76, 84), 0.15, 12.0, 0)
	await _view("12_terceira_pessoa", Vector2(2, 2), 0.6, 15.0, 0)
	main.hud.minimap.target = World.CAVE
	await _view("13_gps", Vector2(8, 4), -0.8, 10.0, 0)
	main.player.third = false
	main._main_menu()
	await _shot("14_menu_novo")
	for c in main.menu.get_children():
		c.queue_free()
	main.hud.show_map(main.world)
	await _shot("11_mapa")
	main.hud.panel.visible = false
	for id: String in Items.DATA:
		main.inv.add(id, 2)
	main.hud.show_backpack(main.inv)
	await _shot("10_mochila")
	main.hud.tab = 1
	main.hud.show_backpack(main.inv)
	await _shot("21_fabricar")
	main.hud.panel.visible = false
	main.hud.panel.visible = false
	main._victory()
	await _shot("15_vitoria")
	get_tree().quit()

func _view(file: String, at: Vector2, yaw: float, hour: float, state: int, wait: int = 40) -> void:
	var p: Node3D = main.player
	p.position = Vector3(at.x, main.world.height(at.x, at.y) + 0.2, at.y)
	p.rotation.y = yaw
	main.weather.hora = hour
	main.weather.estado = state
	main.weather.timer = 999.0
	var s: Dictionary = Weather.STATES[state]
	main.weather.chuva = s.chuva
	main.weather.nuvem = s.nuvem
	main.weather.env.fog_density = s.nevoa
	await _shot(file, wait)

func _shot(file: String, wait: int = 40) -> void:
	for i in wait:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://shots/%s.png" % file)
	print("foto ", file)
