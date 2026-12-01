extends Node
## 모든 창을 글씨 크기마다 열어 보고, 화면 밖으로 나가거나 글자가 칸을 넘는 것을 찾아요 (+ 사진).
## 실행: SHOT_DIR=/tmp/x xvfb-run -s "-screen 0 1280x720x24" godot --rendering-driver opengl3 --path . res://tests/ui_sweep.tscn

const GameData = preload("res://scripts/game_data.gd")
var dir := OS.get_environment("SHOT_DIR")
var hud
var gs
var problems := 0
var seen := {}


func _ready() -> void:
	gs = GameState
	gs.reset_game()
	gs.build_by_shop = false
	gs.intro_seen = true
	gs.turtle_met = true
	gs.chef_met = true
	gs.owl_met = true
	gs.add_xp(GameData.LEVEL_XP[19])
	gs._place_buildings()
	gs._unlock_buildings()
	for k in GameData.FEATURE_TIPS:
		gs.tips_done[k.get("id", "")] = true
	for k in GameData.CONTEXT_TOURS:
		gs.tours_seen[k] = true
	gs.story_chapter = 12
	gs.story_seen = true
	gs.tutorial_over = true
	for st in GameData.TUTORIAL:
		gs.tutorial_done[st.id] = true
		gs.tutorial_talked[st.id] = true
	for r in GameData.RESEARCH:
		if r.level <= 15:
			gs.research_done[r.id] = true
			gs.skills_seen[r.id] = true
	gs.research_now = {"id": "greenhouse", "left": 300.0}
	gs.coins = 123456
	gs.energy = 150
	var inv := {"fertilizer": 12, "field": 2, "deco_fence": 3, "deco_sprinkler": 1}
	for id in GameData.CROP_ORDER:
		inv[id] = 23
	for id in GameData.RECIPE_ORDER:
		inv[id] = 2
	inv["egg"] = 9
	inv["milk"] = 7
	gs.inventory = inv
	for i in 4:
		gs.animals.append(gs.new_animal("chicken"))
	for i in 2:
		gs.animals.append(gs.new_animal("cow"))
	gs.animals[0].name = "아주아주긴이름의닭"
	gs.refresh_daily()
	gs.save_game()
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	hud = main.get_node("HUD")
	await _wait(1.0)
	hud._title.visible = false
	hud._story.visible = false
	hud._intro.visible = false
	hud._levelup.visible = false
	for idx in Sfx.UI_SCALES.size():
		hud.set_ui_size(idx)
		await _wait(0.3)
		await sweep(idx)
	print("UI_SWEEP_DONE problems=%d" % problems)
	get_tree().quit()


func sweep(idx: int) -> void:
	var tag := "s%d" % idx
	await shot_check(tag + "_00_farm", hud._root)
	hud._set_shop_open(true)
	for tab in ["building", "field", "animal", "deco"]:
		hud._set_shop_tab(tab)
		await shot_check(tag + "_shop_" + tab, hud._shop_layer)
	hud._set_shop_open(false)
	hud._set_bag_open(true)
	await shot_check(tag + "_bag", hud._bag_layer)
	hud._set_bag_open(false)
	hud._kitchen_layer.visible = true
	await shot_check(tag + "_kitchen", hud._kitchen_layer)
	hud._set_free_tab(true)
	await shot_check(tag + "_kitchen_free", hud._kitchen_layer)
	hud._set_free_tab(false)
	hud._kitchen_layer.visible = false
	hud._open_market()
	await shot_check(tag + "_market_sell", hud._market_layer)
	hud._set_market_tab(true)
	await shot_check(tag + "_market_chart", hud._market_layer)
	hud._market_layer.visible = false
	hud._open_lab()
	await shot_check(tag + "_lab_farm", hud._lab_layer)
	hud._set_lab_tab(true)
	await shot_check(tag + "_lab_cook", hud._lab_layer)
	hud._lab_layer.visible = false
	hud._open_home("coop")
	await shot_check(tag + "_coop", hud._home_layer)
	hud._home_layer.visible = false
	hud._open_animal(int(gs.animals[0].id))
	await shot_check(tag + "_animal", hud._animal_layer)
	hud._animal_layer.visible = false
	hud._open_mate(int(gs.animals[0].id))
	await shot_check(tag + "_mate", hud._mate_layer)
	hud._mate_layer.visible = false
	hud._open_levels()
	await shot_check(tag + "_levels", hud._levels_layer)
	hud._levels_layer.visible = false
	hud._open_daily()
	await shot_check(tag + "_daily", hud._daily_layer)
	hud._daily_layer.visible = false
	hud._open_settings()
	await shot_check(tag + "_settings", hud._settings_layer)
	hud._settings_layer.visible = false
	hud._open_festival()
	await shot_check(tag + "_festival", hud._fest_layer)
	hud._fest_layer.visible = false
	hud._open_raccoon()
	await shot_check(tag + "_raccoon", hud._raccoon_layer)
	hud._raccoon_layer.visible = false
	# 밭 메뉴: 씨앗 고르기, 작물 상태
	var soil := []
	for q in gs.tiles:
		if gs.tiles[q].ground == "soil":
			soil.append(q)
	gs.tiles[soil[0]].crop = ""
	hud._menu_tile = soil[0]
	hud._show_menu_mode("seeds")
	await shot_check(tag + "_seeds", hud._menu_layer)
	gs.tiles[soil[1]].crop = "tomato"
	gs.tiles[soil[1]].elapsed = 100.0
	hud._menu_tile = soil[1]
	hud._show_menu_mode("crop")
	await shot_check(tag + "_cropstatus", hud._menu_layer)
	hud._close_tile_menu()
	hud._on_leveled_up(20, "")
	await shot_check(tag + "_levelup", hud._levelup)
	hud._levelup.visible = false
	hud.play_talk(GameData.STORY[19].scene, GameData.STORY[19].title)
	await shot_check(tag + "_story", hud._story)
	hud._story.visible = false
	hud._open_turtle()
	await shot_check(tag + "_turtle", hud._talk_layer)
	hud._show_request()
	await shot_check(tag + "_request", hud._story)
	hud._story.visible = false
	hud._show_request_box()
	await shot_check(tag + "_request_box", hud._talk_layer)
	hud._close_talk()
	for npc in ["chef", "beaver", "squirrel"]:
		hud.open_npc(npc)
		await shot_check(tag + "_npc_" + npc, hud._talk_layer)
		hud._close_talk()
	hud.start_tour(true)
	await shot_check(tag + "_tour", hud._tour_layer)
	hud._end_tour()


func shot_check(name: String, layer: Control) -> void:
	await _wait(0.35)
	var vr: Rect2 = get_viewport().get_visible_rect().grow(1.0)
	var bad := []
	_walk(layer, vr, bad, false)
	for b in bad:
		var key: String = name.substr(3) + "|" + b[0]
		if seen.has(key):
			continue
		seen[key] = true
		problems += 1
		print("UI %s: %s" % [name, b[1]])
	if dir != "":
		var img := get_viewport().get_texture().get_image()
		img.save_png(dir.path_join(name + ".png"))


func _walk(n: Node, vr: Rect2, bad: Array, clipped: bool) -> void:
	if n is CanvasItem and not n.visible:
		return
	if n is Control:
		var c: Control = n
		var r := c.get_global_rect()
		var txt := ""
		if c is Label:
			txt = (c as Label).text
		elif c is Button:
			txt = (c as Button).text
		var label := "%s '%s'" % [c.get_class(), txt.left(24).replace("\n", " ")]
		if not clipped and r.size.x > 4 and r.size.y > 4 and not vr.encloses(r) and c.mouse_filter != Control.MOUSE_FILTER_IGNORE or (not clipped and txt != "" and not vr.encloses(r)):
			bad.append([str(c.get_path()), "화면 밖 %s rect=%s" % [label, r]])
		if txt != "" and (c is Label or c is Button):
			var auto: bool = c is Label and (c as Label).autowrap_mode != TextServer.AUTOWRAP_OFF
			var clip: bool = c is Label and (c as Label).clip_text
			if not auto and not clip:
				var font: Font = c.get_theme_font("font")
				var fs: int = c.get_theme_font_size("font_size")
				var lines := txt.split("\n")
				var w := 0.0
				for ln in lines:
					w = maxf(w, font.get_string_size(ln, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x)
				if w > c.size.x + 2.0:
					bad.append([str(c.get_path()) + "#w", "글자가 칸보다 넓음 %s 글자폭 %.0f > 칸 %.0f" % [label, w, c.size.x]])
		if c is ScrollContainer or c.clip_contents:
			clipped = true
	for ch in n.get_children():
		_walk(ch, vr, bad, clipped)


func _wait(sec: float) -> void:
	await get_tree().create_timer(sec).timeout
