extends Node
## 레벨 속도 재기: 자동으로 농사를 짓는 봇이 몇 분 만에 몇 레벨이 되는지 출력해요.
## 실행: godot --headless --path . res://tests/balance_sim.tscn
## - 1~5레벨: 부지런히 하는 사람 (행동 하나에 3초, 쉬지 않음)
## - 5레벨 이후: 가끔 들어오는 사람 (CHECK_EVERY 초마다 한 번 들어와서 다 하고 나감)

const GameData = preload("res://scripts/game_data.gd")
const ACTION_TIME := 3.0
const CHECK_EVERY := 1800.0
var MAX_TIME := float(OS.get_environment("SIM_HOURS")) * 3600.0 if OS.get_environment("SIM_HOURS") != "" else 6.0 * 3600.0

var gs
var actions := 0
var level_time := {}


func _ready() -> void:
	gs = GameState
	gs.set_process(false)
	gs.reset_game()
	gs.intro_seen = true
	gs.tutorial_over = true
	gs.turtle_met = true
	var t := 0.0
	level_time[1] = 0.0
	while t < MAX_TIME and gs.level < GameData.MAX_LEVEL:
		var active: bool = gs.level < 5
		actions = 0
		do_round(active)
		for l in range(2, gs.level + 1):
			if not level_time.has(l):
				level_time[l] = t
		if not active:
			print("  %5.0f분 Lv%d 경험치 %d 에너지 %d 밭 %d 심은 작물 %s" % [t / 60.0, gs.level, gs.xp, gs.energy, gs.fields_owned(), best_crop()])
		if active:
			var dt: float = maxf(1.0, actions * ACTION_TIME)
			gs._advance(dt)
			t += dt
		else:
			gs._advance(CHECK_EVERY)
			t += CHECK_EVERY
	var prev := 0.0
	for l in range(2, GameData.MAX_LEVEL + 1):
		if level_time.has(l):
			print("Lv.%d  %5.1f분  (이전 레벨부터 %5.1f분)" % [l, level_time[l] / 60.0, (level_time[l] - prev) / 60.0])
			prev = level_time[l]
	print("SIM_DONE level=%d xp=%d coins=%d fields=%d" % [gs.level, gs.xp, gs.coins, gs.fields_owned()])
	get_tree().quit()


func fields() -> Array:
	var out := []
	for p in gs.tiles:
		if gs.tiles[p].ground == "soil":
			out.append(p)
	return out


func best_crop() -> String:
	var best := ""
	for id in GameData.CROP_ORDER:
		var c: Dictionary = GameData.CROPS[id]
		if gs.level >= c.unlock_level and gs.in_season(id):
			best = id
	return best


func act(cost: int) -> bool:
	if gs.energy < cost:
		return false
	actions += 1
	return true


func do_round(active: bool) -> void:
	var fl := fields()
	for p in fl:
		var tile: Dictionary = gs.tiles[p]
		if gs.is_ready(tile) and act(GameData.HARVEST_COST):
			gs.harvest(p)
	# 소가 있으면 굳은 밭을 소가 갈아요 (해달이 다른 일 하는 동안)
	gs.ox_catch_up()
	# 부탁 들어주기, 나머지 작물은 팔기
	if gs.can_deliver():
		gs.deliver_request()
	var keep: Dictionary = gs.current_request().needs
	for id in GameData.CROP_ORDER:
		var extra: int = gs.inventory.get(id, 0) - keep.get(id, 0)
		if extra > 0:
			gs.sell(id, extra)
	# 밭 늘리기
	while gs.fields_owned() < gs.field_limit() and gs.coins >= GameData.FIELD_PRICE:
		gs.buy("field")
		var spot := Vector2i(-999, -999)
		var best_d := 1e9
		for p in gs.tiles:
			if gs.can_place_field(p):
				var d: float = Vector2(p).distance_to(Vector2(8, 8))
				if d < best_d:
					best_d = d
					spot = p
		if spot.x == -999:
			break
		gs.place_field(spot)
		actions += 1
	fl = fields()
	var crop := best_crop()
	for p in fl:
		var tile: Dictionary = gs.tiles[p]
		if tile.crop == "":
			if tile.nutrient < GameData.NUTRIENT_LOW and gs.level >= GameData.FERTILIZER_LEVEL and gs.coins >= GameData.FERTILIZER_PRICE:
				gs.buy("fertilizer")
				gs.fertilize(p)
			if not tile.tilled and act(GameData.TILL_COST):
				gs.till(p)
			if tile.tilled and crop != "" and act(GameData.CROPS[crop].plant_cost):
				gs.plant(p, crop)
		if tile.crop != "" and gs.water_need(tile) and act(GameData.WATER_COST):
			gs.water(p)
	# 부지런한 사람은 남는 에너지로 장애물도 치워요 (밭 근처부터)
	if active and gs.energy > 25:
		var best := Vector2i(-999, -999)
		var bd := 1e9
		for p in gs.tiles:
			if gs.tiles[p].obstacle != "" and gs.tiles[p].ground != "locked":
				var d: float = Vector2(p).distance_to(Vector2(8, 8))
				if d < bd:
					bd = d
					best = p
		if best.x != -999 and act(GameData.OBSTACLES[gs.tiles[best].obstacle].cost):
			gs.act_on_tile(best)
