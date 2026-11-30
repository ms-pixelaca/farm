extends Node
## NPC 초상화 확인용 스크린샷: SHOT_DIR=... xvfb-run godot --rendering-driver opengl3 tests/shot_npc.tscn
## 이웃마다 대화 메뉴 창과 대사 창을 찍어요. 갈매기는 대사, 너구리는 가게 창도.

var dir := OS.get_environment("SHOT_DIR")
const Iso = preload("res://scripts/iso.gd")
const GameData = preload("res://scripts/game_data.gd")
const NpcData = preload("res://scripts/npc_data.gd")


func _ready() -> void:
	var gs = GameState
	gs.reset_game()
	gs.build_by_shop = false
	gs.intro_seen = true
	gs.tutorial_over = true
	gs.turtle_met = true
	gs.chef_met = true
	gs.owl_met = true
	gs.add_xp(GameData.LEVEL_XP[15])
	gs._place_buildings()
	for k in GameData.FEATURE_TIPS:
		gs.tips_done[k.get("id", "")] = true
	gs.story_chapter = 15
	gs.story_seen = true
	for k in GameData.CONTEXT_TOURS:
		gs.tours_seen[k] = true
	gs.save_game()
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	var hud = main.get_node("HUD")
	await _wait(1.5)
	for npc in NpcData.NPC_ORDER:
		hud._talk_npc = npc
		GameState.talking_npc = npc
		hud._show_npc_menu()
		await _wait(0.5)
		await _shot("menu_%s" % npc)
		hud._talk_layer.visible = false
		var line: Array = NpcData.CHATS[npc][0].lines[0]
		hud.play_talk([[npc + ":happy", str(line[1])]], "")  # 표정 그림이 없으면 기본 초상화
		await _wait(0.6)
		await _shot("talk_%s" % npc)
		hud._story.visible = false
	hud.play_talk([["seagull", "해달! 나야, 갈매기. 요즘 '파도 코인'이 뜬대."]], "")
	await _wait(0.6)
	await _shot("talk_seagull")
	hud._story.visible = false
	# 이웃마다 기본 + 표정 4개 (GameData.NPC_FACES)
	for npc in NpcData.NPC_ORDER + ["seagull"]:
		for face in [""] + GameData.NPC_FACES:
			hud.play_talk([[npc + (":" + face if face != "" else ""), "표정 확인: %s" % (face if face != "" else "기본")]], "")
			await _wait(0.4)
			await _shot("face_%s_%s" % [npc, face if face != "" else "base"])
			hud._story.visible = false
	hud._fill_raccoon()
	hud._raccoon_layer.visible = true
	await _wait(0.6)
	await _shot("shop_raccoon")
	get_tree().quit()


func _wait(sec: float) -> void:
	await get_tree().create_timer(sec).timeout


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png("%s/%s.png" % [dir, name])
	print("shot ", name)
