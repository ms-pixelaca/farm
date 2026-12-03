extends Node
## 체험 퀘스트 '첫 낚시' 화면 흐름 점검 (2026-12-03 사용자):
## Lv7 알림 → 해 보기 → 할아버지가 개울 가리킴 → 낚시 창 → 놓치면 무료로 다시 → 잡기 → 도감 → 완료
## godot --headless res://tests/trial_test.tscn   (SHOT_DIR 를 주면 xvfb-run + opengl3 로 스크린샷도)
var dir := OS.get_environment("SHOT_DIR")
var fails := 0
const GameData = preload("res://scripts/game_data.gd")


func check(cond: bool, what: String) -> void:
	print("  OK   " if cond else "  FAIL ", what)
	if not cond:
		fails += 1


func _ready() -> void:
	var gs = GameState
	gs.reset_game()
	gs.build_by_shop = false
	gs.intro_seen = true
	gs.tutorial_over = true
	gs.turtle_met = true
	gs.chef_met = true
	gs.owl_met = true
	gs.add_xp(GameData.LEVEL_XP[5])  # Lv6
	gs._place_buildings()
	gs.test_weather = "sunny"
	gs.story_seen = true
	for k in GameData.CONTEXT_TOURS:
		gs.tours_seen[k] = true
	gs.energy = 80
	gs.trials_check()
	for k in gs.trials:  # 앞 레벨 체험은 다 한 걸로 (첫 낚시만 봐요)
		gs.trials[k].done = true
		gs.trials[k].new = false
	gs.save_game()
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	var hud = main.get_node("HUD")
	var player = main.get_node("Player")
	await _wait(1.0)
	gs.time_offset += fposmod(200.0 - fposmod(gs.total_seconds, 720.0), 720.0)  # 낮
	# 예전 안내 하나를 띄워 둔 채 Lv7 이 돼요
	var old_tip: Dictionary = gs.current_tip()
	gs.add_xp(GameData.LEVEL_XP[6] - gs.xp)
	hud._levelup.visible = false
	await _wait(0.6)
	check(hud._trial_notice.visible and hud._trial_notice_label.text.contains("첫 낚시"), "Lv7: 날씨 밑에 '새 체험 · 첫 낚시' 알림")
	check(hud._guide.visible == false or hud._guide_tip != "trial_fishing_0", "알림만 뜨고 아직 끌고 가지 않음 (옛 안내: %s)" % old_tip.get("id", ""))
	await _shot("trial_notice")
	# 할 일 창에 체험 줄
	hud._open_daily()
	await _wait(0.3)
	var found := false
	for c in hud._daily_box.get_children():
		if c is PanelContainer and _texts(c).contains("체험 · 첫 낚시"):
			found = true
	check(found, "할 일 창에 '체험 · 첫 낚시' 줄과 단계")
	await _shot("trial_daily")
	hud._daily_layer.visible = false
	# 해 보기
	gs.trial_go(gs.trial_new())
	await _wait(0.4)
	check(not hud._trial_notice.visible, "해 보기 누르면 알림 닫힘")
	check(hud._guide.visible and hud._guide_tip == "trial_fishing_0" and hud._guide_text.text.replace("\u2060", "").contains("낚싯대"), "할아버지: 낚싯대 주며 개울 가리킴")
	await _shot("trial_go")
	player.go_and_act(gs.pond_tile())
	for i in 80:
		await _wait(0.1)
		if hud._fishing.visible:
			break
	await _wait(0.3)
	var f = hud._fishing
	check(f.visible and gs.trial_step("fishing") == "cast", "개울에 가면 낚시 창 + 찌 던지기 단계")
	check(f._hint.text.contains("거북 할아버지"), "낚시 창 안에서도 할아버지 한마디")
	f._cast()
	var e0: int = gs.energy
	f._tap()  # 너무 일찍
	await _wait(0.2)
	check(f.phase == "miss" and gs.fish_free_cast and f._btn_cast.text.contains("무료"), "첫 체험 중 놓치면 '또 던지기 (무료)'")
	await _shot("trial_miss")
	f._cast()
	check(gs.energy == e0 and gs.trial_step("fishing") == "catch", "무료로 다시 던짐 (에너지 그대로)")
	f.fish = "crucian"
	f.t = 0.0
	f.wait_for = 0.0
	f.bite_window = 99.0
	await _wait(0.2)
	f._tap()
	f._catch(0.8)
	await _wait(0.3)
	check(gs.trial_step("fishing") == "book" and f._hint.text.contains("도감"), "잡으면 '도감 보기' 단계, 낚시 창에서 알려 줌")
	await _shot("trial_got")
	f.close()
	await _wait(0.4)
	check(hud._guide.visible and hud._guide_tip == "trial_fishing_3", "창을 닫으면 할아버지가 도감 버튼을 가리킴")
	hud._book_tab = "crop"
	hud._open_book()
	await _wait(0.3)
	check(hud._book_tab == "fish" and hud._book_sel == "crucian", "도감이 물고기 탭, 방금 낚은 붕어부터")
	check(gs.trials.fishing.done and not "fishing" in gs.trials_open(), "도감에서 기록을 보면 체험 완료")
	hud._book_layer.visible = false
	await _wait(0.4)
	check(hud._guide.visible and hud._guide_text.text.replace("\u2060", "").contains("바다"), "완료 뒤 할아버지 마무리 말 (바다 낚시 소개)")
	await _shot("trial_done")
	print("FAILS: ", fails)
	get_tree().quit()


func _texts(n: Node) -> String:
	var out := ""
	if n is Label:
		out += n.text
	for c in n.get_children():
		out += _texts(c)
	return out


func _wait(sec: float) -> void:
	await get_tree().create_timer(sec).timeout


func _shot(name: String) -> void:
	if dir == "":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [dir, name])
