extends SceneTree
## Darkstep screenshots for the BDSofties website (portrait, render at 1080x1920).
## Run through tools/shots/make_shots.sh darkstep (it copies this file into the game checkout).
## Based on the game's tools/screenshots.gd. Never writes real saves (GameState.persist = false).
## The board stays as in the real game: cards the hero has not seen stay hidden.

var out_dir := "user://website"
var gs: Node
var ws: Node


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out_dir = args[0]
	call_deferred("_main")


func _main() -> void:
	DirAccess.make_dir_recursive_absolute(out_dir)
	gs = root.get_node("GameState")
	ws = root.get_node("Workshop")
	gs.persist = false
	gs.simulate_ads = false
	gs.seen_tutorial = true
	gs.seen_intro = true
	gs.is_premium = false
	gs.music_enabled = false
	gs.player_class = "hunter"
	gs.runs_played = 12
	root.get_node("Telemetry").consent = 2  # else the consent question covers the menu
	TranslationServer.set_locale("en")
	gs.coins = 18420
	gs.best_score = 5210
	gs.best_turns = 388
	gs.bosses_beaten = 2
	for id in ws.ORDER:
		ws.levels[id] = ws.max_level(id) if ws.tier_of(id) == 0 else (7 if ws.tier_of(id) < 3 else 0)
	for skill in Classes.skills_of("hunter"):  # all three Hunter skills unlocked
		var row: String = Classes.upgrade_id(skill)
		ws.levels[row] = maxi(int(ws.levels.get(row, 0)), mini(8, ws.max_level(row)))
	gs.seasonal = [210, 95, 160, 18] as Array[int]

	var menu := _show("res://scenes/main_menu.tscn")
	await _shot("menu", 1.0)
	menu.queue_free()

	var game := _show("res://scenes/main.tscn")
	await create_timer(0.6).timeout
	var logic = game.logic
	var dirs := [Vector2i.LEFT, Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN]
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	var guard := 0
	# Walk to about depth 47 with real moves, settling every popup on the way.
	while logic.turn < 47 and guard < 400:
		guard += 1
		logic.cr = maxi(logic.cr, 297)
		_settle(game)
		var d: Vector2i = dirs[rng.randi_range(0, 3)]
		# Keep the hero near the middle of the board.
		var next: Vector2i = logic.player_pos + d
		if next.x < 1 or next.x > 3 or next.y < 1 or next.y > 3:
			d = -d
		game.try_move(d)
		await create_timer(0.05).timeout
		_settle(game)
	logic.cr = 297
	game._update_hud()
	await _shot("run", 1.2)

	# A boss next to the hero in the Shifting Halls (depth 97), as a Warrior sworn to Goldcrest.
	game.queue_free()
	await process_frame
	gs.dungeon = 1
	gs.player_class = "warrior"
	gs.player_origin = "goldcrest"
	for id in ["skill_brace", "skill_cleave", "skill_berserk"]:
		ws.levels[id] = 3
	game = _show("res://scenes/main.tscn")
	await create_timer(0.6).timeout
	logic = game.logic
	_settle(game)
	logic.next_shuffle = 101
	logic.cr = 297
	logic.score = 1240
	logic.kit.resource = 10
	logic.origin.meter = 8
	game.diagonal_button.hide()  # the game shows this offer only before the first move
	logic.turn = 97
	var spot: Vector2i = logic.player_pos + (Vector2i.RIGHT if logic.player_pos.x < 4 else Vector2i.LEFT)
	logic.grid[logic.idx(spot)] = logic.spawn_boss(1)
	game.board.refresh()
	game._update_hud()
	await _shot("boss", 0.8)

	# The perk choice at depth 100.
	logic.turn = 100
	logic.perks.add("herbalist")
	logic.perks.add("lucky_seven")
	var offer: Array[String] = ["herbalist", "gambler", "lucky_seven"]
	logic.pending_perks = offer
	game._begin_perk_choice()
	await _shot("perk_choice", 0.8)
	quit()


## Answers whatever popup a move opened, the way a player would.
func _settle(game: Node) -> void:
	for i in 5:
		if game.story_popup.is_open():
			game.story_popup._finish()
		elif game.logic.active_chest:
			if game.logic.active_chest.is_mimic:
				game._on_chest_choice(3)  # FIGHT
			else:
				game._on_chest_choice(0)  # ITEM
		elif game.logic.active_event:
			game._on_chest_choice(9)  # LEAVE
		elif not game.logic.pending_perks.is_empty():
			game._on_perk_chosen(game.logic.pending_perks[0])
		else:
			break
	paused = false


func _show(path: String) -> Node:
	var scene: Node = load(path).instantiate()
	root.add_child(scene)
	return scene


func _shot(name: String, wait := 0.6) -> void:
	await create_timer(wait).timeout
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out_dir.path_join(name + ".png"))
	print("saved ", name)
