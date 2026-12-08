extends Node
## 새 게임부터 Lv20까지 사람처럼 끝까지 해 보는 봇 (문제 찾기용).
## 실행: godot --headless --path . res://tests/playthrough.tscn
## - Lv5 전: 부지런한 사람 (행동 하나에 3초)
## - Lv5 뒤: CHECK_EVERY 초마다 들어와서 할 일을 다 하고 나가요
## 안내, 이야기, 연구, 건물, 동물, 요리, 부탁, 할 일, 저장/불러오기를 다 해 봐요.

const GameData = preload("res://scripts/game_data.gd")
const ACTION_TIME := 3.0
var CHECK_EVERY := float(OS.get_environment("CHECK_MIN")) * 60.0 if OS.get_environment("CHECK_MIN") != "" else 900.0
var MAX_TIME := float(OS.get_environment("SIM_HOURS")) * 3600.0 if OS.get_environment("SIM_HOURS") != "" else 30.0 * 3600.0

var gs
var t := 0.0
var actions := 0
var level_time := {}
var story_start := {}
var story_end := {}
var issues := []
var issue_seen := {}
var msgs := []
var last_story_progress := {}
var stall_note := {}
var eaten := 0
var cooked_n := 0
var start_unix := 0.0


func note(key: String, text: String) -> void:
	if issue_seen.has(key):
		return
	issue_seen[key] = true
	var line := "[%5.0f분 Lv%d 장%d] %s" % [t / 60.0, gs.level, gs.story_chapter, text]
	issues.append(line)
	print("ISSUE " + line)


func _ready() -> void:
	gs = GameState
	gs.set_process(false)
	gs.message.connect(func(m): msgs.append(m))
	gs.reset_game()
	start_unix = gs.total_seconds
	# 프롤로그와 화면 안내를 봤다고 쳐요 (hud 가 하는 일)
	gs.intro_seen = true
	gs.turtle_met = true
	level_time[1] = 0.0
	while t < MAX_TIME and (gs.level < GameData.MAX_LEVEL or gs.story_chapter < GameData.STORY.size()):
		var active: bool = gs.level < 5
		actions = 0
		gs.today_override = _fake_date()
		gs.refresh_daily()
		session(active)
		for l in range(2, gs.level + 1):
			if not level_time.has(l):
				level_time[l] = t
		check_invariants()
		if OS.get_environment("TRACE") != "":
			var gross := 0
			for k in income:
				gross += int(income[k])
			print("TRACE %.0f %d %d %d %d" % [t, gs.xp, gs.level, gs.coins, gross])
		if int(t) % 3600 < int(CHECK_EVERY) and not active:
			roundtrip_save()
		if not active:
			print("  %5.0f분 Lv%d xp%d E%d/%d 코인%d 밭%d/%d 장%d(%s %d/%d) 연구%s 요리중%s %s" % [t / 60.0, gs.level, gs.xp, gs.energy, gs.max_energy(), gs.coins,
				gs.fields_owned(), gs.field_limit(), gs.story_chapter, gs.story_current().get("goal", "-"), gs.story_progress(), int(gs.story_current().get("need", 0)),
				gs.research_now.id, gs.cooking.recipe, gs.date_info().get("month", 0)])
			print("        부탁#%d %s  가방 %s" % [gs._request_index(), JSON.stringify(gs.current_request().needs), JSON.stringify(gs.inventory).left(300)])
		var dt: float
		if active:
			dt = maxf(10.0, actions * ACTION_TIME)
		else:
			dt = CHECK_EVERY
		gs._advance(dt)
		t += dt
		story_watch()
		if gs.level >= GameData.MAX_LEVEL and gs.story_chapter >= GameData.STORY.size():
			break
	offline_test()
	report()
	get_tree().quit()


func _fake_date() -> String:
	var d := int(t / 86400.0)
	var dt := Time.get_datetime_dict_from_unix_time(int(Time.get_unix_time_from_system()) + d * 86400)
	return "%04d-%02d-%02d" % [dt.year, dt.month, dt.day]


# ------------------------------------------------------------------

func act(cost: int) -> bool:
	if gs.energy < cost:
		return false
	actions += 1
	return true


func fields() -> Array:
	var out := []
	for p in gs.tiles:
		if gs.tiles[p].ground == "soil":
			out.append(p)
	out.sort()
	return out


var income := {}
var income_lv10 := {}
func earn(cat: String, f: Callable) -> void:
	var c0: int = gs.coins
	f.call()
	if gs.coins > c0:
		income[cat] = int(income.get(cat, 0)) + gs.coins - c0


func session(active: bool) -> void:
	if gs.level >= 10 and income_lv10.is_empty():
		income_lv10 = income.duplicate()
	scenes()
	tutorial()
	earn("할 일·출석", daily)
	collect_kitchen()
	animals()
	earn("레벨업 선물", harvest_all)
	earn("부탁", deliver)
	earn("이야기 보상", story_claim)
	buildings()
	research()
	cook_something()
	eat_if_needed()
	earn("공판장 판매", sell_extra)
	expand_fields()
	plant_all()
	water_all()
	sprinklers()
	clear_obstacles(active)
	breed()
	deliver()
	story_claim()
	daily()


func scenes() -> void:
	if gs.story_wait_call():
		gs.story_called = true  # 할아버지에게 말 걸기
	if gs.story_scene_pending():
		gs.story_mark_seen()
		story_start[gs.story_chapter] = t
	var sk: String = gs.skill_scene_pending()
	while sk != "":
		gs.skill_mark_seen(sk)
		sk = gs.skill_scene_pending()
	if gs.has_building("lab"):
		gs.owl_met = true


func tutorial() -> void:
	if gs.tutorial_over:
		return
	var step: Dictionary = gs.tutorial_step()
	if step.is_empty():
		return
	match step.id:
		"energy":
			gs.tutorial_ok("energy")
		"build":
			if gs.start_placing_building("kitchen"):
				var spot: Vector2i = gs.building_spot("kitchen")
				if not gs.place_building(spot):
					note("tut_build", "안내: 부엌을 지을 자리를 못 찾음 (%s)" % [spot])
			else:
				note("tut_build_coin", "안내: 부엌을 못 삼 (코인 %d)" % gs.coins)
		"cook":
			if gs.can_cook("roast_turnip") == "":
				gs.cook("roast_turnip")
				actions += 1
			else:
				note("tut_cook", "안내 '구운 순무' 단계인데 못 만듦: " + gs.can_cook("roast_turnip"))
		"eat":
			if gs.inventory.get("roast_turnip", 0) > 0:
				if gs.energy >= gs.food_cap():
					note("tut_eat_full", "안내 '먹기' 단계인데 배불러서 못 먹음 (에너지 %d)" % gs.energy)
				gs.eat("roast_turnip")
				actions += 1
			else:
				note("tut_eat", "안내 '먹기' 단계인데 가방에 구운 순무가 없음")
		"cook_slow":
			if gs.can_cook("turnip_skewer") == "":
				gs.cook("turnip_skewer")
				actions += 1
		"collect":
			pass


# ------------------------------------------------------------------

func daily() -> void:
	gs.claim_attendance()
	for i in gs.quests.size():
		gs.claim_quest(i)
	gs.claim_bonus()


func story_claim() -> void:
	scenes()
	while gs.story_ready():
		var ch: int = gs.story_chapter
		if gs.claim_story():
			story_end[ch] = t
		scenes()


func story_watch() -> void:
	var c: Dictionary = gs.story_current()
	if c.is_empty() or not gs.story_seen:
		return
	var key := "%d:%d" % [gs.story_chapter, gs.story_progress()]
	if not last_story_progress.has(gs.story_chapter) or last_story_progress[gs.story_chapter][0] != gs.story_progress():
		last_story_progress[gs.story_chapter] = [gs.story_progress(), t]
		return
	var since: float = t - float(last_story_progress[gs.story_chapter][1])
	if since >= 3600.0 and not stall_note.has(key):
		stall_note[key] = true
		note("stall" + key, "이야기 %d장 '%s' 목표(%s) %d/%d 에서 %d분째 그대로" % [gs.story_chapter + 1, c.title, c.goal, gs.story_progress(), int(c.need), int(since / 60.0)])


var req_watch := [-1, 0.0]
func deliver() -> void:
	var ri: int = gs._request_index()
	if ri != req_watch[0]:
		req_watch = [ri, t]
	elif t - float(req_watch[1]) >= 7200.0:
		note("req_%d" % ri, "할아버지 부탁 #%d %s 를 2시간 넘게 못 들어줌" % [ri, JSON.stringify(gs.current_request().needs)])
	if gs.can_deliver():
		gs.deliver_request()
		actions += 1


func buildings() -> void:
	for kind in ["kitchen", "market", "lab", "coop", "barn"]:
		if gs.has_building(kind):
			continue
		var info: Dictionary = GameData.BUILDING_INFO[kind]
		if gs.level < int(info.level) or gs.coins < int(info.price):
			continue
		if gs.start_placing_building(kind):
			var spot: Vector2i = gs.building_spot(kind)
			if spot.x < 0 or not gs.place_building(spot):
				note("build_" + kind, "%s 지을 2x2 빈 풀밭을 못 찾음" % GameData.BUILDING_NAMES[kind])
				gs.placing_building = ""
			else:
				actions += 1
				gs.tip_mark("build_" + kind)


func research() -> void:
	if not gs.has_building("lab") or gs.research_now.id != "":
		return
	# 필요한 것부터: 요리 기술, 소, 그 밖에 싼 것
	var best := ""
	var best_cost := 1 << 30
	for r in GameData.RESEARCH:
		if gs.can_research(r.id) != "" and not (gs.level >= int(r.level) and not gs.researched(r.id)):
			continue
		if gs.researched(r.id) or gs.level < int(r.level):
			continue
		var c: int = gs.research_cost(r.id)
		var pri := c - (100000 if r.has("skill") or r.id == "ox" else 0)
		if pri < best_cost:
			best_cost = pri
			best = r.id
	if best != "" and gs.can_research(best) == "":
		gs.start_research(best)
	elif best != "" and gs.coins < gs.research_cost(best):
		pass
	# 건물 업그레이드: 연구비를 조금 남기고
	var reserve := 0
	for r in GameData.RESEARCH:
		if not gs.researched(r.id) and gs.level >= int(r.level):
			reserve = maxi(reserve, gs.research_cost(r.id))
	for kind in GameData.UPGRADE_ORDER:
		var u: Dictionary = gs.next_upgrade(kind)
		if not u.is_empty() and gs.can_upgrade(kind) == "" and gs.coins >= int(u.price) + reserve:
			gs.buy_upgrade(kind)
	# Lv20: 밭 더 사기
	while gs.can_buy_extra_field() == "" and gs.coins >= gs.extra_field_price() + reserve:
		gs.buy_extra_field()
		expand_fields()
	# 소
	if gs.researched("ox") and not gs.ox_owned and gs.coins >= GameData.OX_PRICE:
		gs.buy_ox()


func animals() -> void:
	for home in ["coop", "barn"]:
		if not gs.has_building(home):
			continue
		var kind := "chicken" if home == "coop" else "cow"
		gs.collect_animals(home)
		# 수컷 하나 암컷 여럿을 노리지만 그냥 자리 찰 때까지 사요 (돈이 남을 때)
		while gs.can_buy_animal(kind) == "" and gs.coins >= 2 * int(GameData.ANIMALS[kind].price):
			gs.buy_animal(kind)
		gs.feed_animals(home)


func breed() -> void:
	for kind in ["chicken", "cow"]:
		if not gs.breeding_unlocked(kind):
			continue
		var f := []
		var m := []
		for a in gs.animals_of(kind):
			if a.gender == "f":
				f.append(a)
			else:
				m.append(a)
		if f.is_empty() or m.is_empty():
			continue
		var want_baby: bool = gs.story_seen and gs.story_current().get("goal", "") == "born"
		if not want_baby and gs.animal_space(kind) <= 0:
			continue
		if want_baby and gs.animal_space(kind) <= 0:
			# 사람이라면: 자리가 없다는 말을 보고 닭장/축사를 하나 더 지어요
			var home := "coop" if kind == "chicken" else "barn"
			if gs.coins >= int(GameData.BUILDING_INFO[home].price) and gs.start_placing_building(home):
				var spot: Vector2i = gs.building_spot(home)
				if spot.x < 0 or not gs.place_building(spot):
					note("build2_" + home, "아기 자리를 위해 %s 하나 더 지을 자리를 못 찾음" % home)
					gs.placing_building = ""
		for a in f:
			for b in m:
				if gs.can_breed(int(a.id), int(b.id)) == "":
					gs.start_breeding(int(a.id), int(b.id))
					break


# ------------------------------------------------------------------

func collect_kitchen() -> void:
	if gs.cooking_ready():
		gs.collect_cooking()
		actions += 1


func wanted_dish() -> String:
	## 지금 만들 요리: 이야기 목표 > 부탁 > 에너지 제일 큰 것
	var c: Dictionary = gs.story_current()
	var goal: String = str(c.get("goal", ""))
	if gs.story_seen and goal.begins_with("cook_"):
		var rid := goal.substr(5)
		if gs.can_cook(rid) == "":
			return rid
	var req: Dictionary = gs.current_request().needs
	for item in req:
		if GameData.RECIPES.has(item) and gs.inventory.get(item, 0) < req[item] and gs.can_cook(item) == "":
			return item
	var best := ""
	var best_e := 0
	for rid in GameData.RECIPE_ORDER:
		if gs.can_cook(rid) != "":
			continue
		var e: int = gs.dish_energy(rid)
		if e > best_e:
			best_e = e
			best = rid
	return best


func cook_something() -> void:
	if not gs.has_building("kitchen") or not gs.tutorial_over:
		return
	var tries := 0
	while tries < 6:
		tries += 1
		var rid := wanted_dish()
		if rid == "":
			break
		var slow: bool = gs.cook_seconds(rid) > 0.0
		if gs.cook(rid):
			cooked_n += 1
			actions += 1
		else:
			break
		if slow and gs.free_stove() == 0:
			break
	# '요리 N번' 이야기: 마음대로 요리도 세요
	if gs.story_seen and str(gs.story_current().get("goal", "")) == "cook" and not gs.story_ready():
		for item in ["turnip", "potato"]:
			if gs.inventory.get(item, 0) > 0 and gs.can_free_cook("grill", item) == "":
				gs.free_cook("grill", item)
				break


func eat_if_needed() -> void:
	if gs.energy > gs.max_energy() * 0.5:
		return
	var foods := []
	for rid in GameData.RECIPE_ORDER:
		if gs.inventory.get(rid, 0) > 0:
			foods.append(rid)
	# 부탁에 쓸 요리는 남겨요
	var req: Dictionary = gs.current_request().needs
	for rid in foods:
		if req.has(rid) and gs.inventory.get(rid, 0) <= req[rid]:
			continue
		while gs.inventory.get(rid, 0) > 0 and gs.energy < gs.max_energy():
			gs.eat(rid)
			eaten += 1


# ------------------------------------------------------------------

func keep_amount(id: String) -> int:
	## 팔지 않고 남길 개수: 부탁, 이야기, 레시피 재료
	var n := 0
	var req: Dictionary = gs.current_request().needs
	n = maxi(n, int(req.get(id, 0)))
	for item in req:
		if GameData.RECIPES.has(item):
			n = maxi(n, int(GameData.RECIPES[item].needs.get(id, 0)) * 2)
	var g: String = str(gs.story_current().get("goal", ""))
	if g.begins_with("cook_"):
		var rid := g.substr(5)
		if GameData.RECIPES.has(rid):
			n = maxi(n, int(GameData.RECIPES[rid].needs.get(id, 0)) * 3)
	# 에너지 요리 재료 조금
	for rid in GameData.RECIPE_ORDER:
		var r: Dictionary = GameData.RECIPES[rid]
		if gs.level >= int(r.unlock_level) and gs.knows_skill(r.skill) and r.needs.has(id):
			n = maxi(n, int(r.needs[id]) * 2)
	return n


func sell_extra() -> void:
	if not gs.has_building("market"):
		return
	for id in GameData.CROP_ORDER:
		var extra: int = gs.inventory.get(id, 0) - keep_amount(id)
		if extra > 0:
			gs.sell(id, extra)
	for id in ["egg", "milk"]:
		var extra2: int = gs.inventory.get(id, 0) - 6
		if extra2 > 0:
			gs.sell(id, extra2)


func expand_fields() -> void:
	while gs.fields_owned() < gs.field_limit():
		if not gs.buy("field"):
			break
		var spot := Vector2i(-999, -999)
		var best_d := 1e9
		for p in gs.tiles:
			if gs.can_place_field(p):
				var d: float = Vector2(p).distance_to(Vector2(9, 8))
				if d < best_d:
					best_d = d
					spot = p
		if spot.x == -999:
			note("nofield", "밭을 놓을 빈 풀밭이 없음 (밭 %d/%d)" % [gs.fields_owned(), gs.field_limit()])
			break
		gs.place_field(spot)
		actions += 1


func crop_to_plant() -> String:
	## 이야기에 필요한 작물 > 부탁 작물 > 레시피 재료 부족 > 제일 높은 작물
	var g: String = str(gs.story_current().get("goal", ""))
	if gs.story_seen and g.begins_with("harvest_"):
		var cid := g.substr(8)
		if gs.level >= int(GameData.CROPS[cid].unlock_level) and gs.in_season(cid):
			return cid
	if gs.story_seen and g.begins_with("cook_"):
		var rid := g.substr(5)
		if GameData.RECIPES.has(rid):
			for ing in GameData.RECIPES[rid].needs:
				if GameData.CROPS.has(ing) and gs.inventory.get(ing, 0) < int(GameData.RECIPES[rid].needs[ing]) * 2 \
						and gs.level >= int(GameData.CROPS[ing].unlock_level) and gs.in_season(ing):
					return ing
	var req: Dictionary = gs.current_request().needs
	for item in req:
		var ings := {}
		if GameData.CROPS.has(item):
			ings[item] = req[item]
		elif GameData.RECIPES.has(item):
			ings = GameData.RECIPES[item].needs
		for ing in ings:
			if GameData.CROPS.has(ing) and gs.inventory.get(ing, 0) < int(ings[ing]) and not GameData.CROPS[ing].get("long", false) \
					and gs.level >= int(GameData.CROPS[ing].unlock_level) and gs.in_season(ing):
				return ing
	var best := ""
	for id in GameData.CROP_ORDER:
		var c: Dictionary = GameData.CROPS[id]
		if gs.level >= c.unlock_level and gs.in_season(id) and not c.get("long", false):
			best = id
	return best


func harvest_all() -> void:
	for p in fields():
		var tile: Dictionary = gs.tiles[p]
		if gs.is_ready(tile) and act(gs.harvest_cost()):
			gs.harvest(p)


func plant_all() -> void:
	var fl := fields()
	var n_special := 0
	for p in fl:
		var tile: Dictionary = gs.tiles[p]
		if tile.crop != "":
			continue
		if tile.nutrient < GameData.NUTRIENT_GOOD and gs.level >= GameData.FERTILIZER_LEVEL:
			if gs.inventory.get("fertilizer", 0) <= 0 and gs.coins >= GameData.FERTILIZER_PRICE + 50:
				gs.buy("fertilizer")
			if gs.inventory.get("fertilizer", 0) > 0:
				gs.fertilize(p)
		var crop := crop_to_plant()
		# 필요한 작물은 절반 밭까지만, 나머지는 제일 좋은 작물
		if n_special > fl.size() / 2:
			crop = ""
			for id in GameData.CROP_ORDER:
				if gs.level >= GameData.CROPS[id].unlock_level and gs.in_season(id) and not GameData.CROPS[id].get("long", false):
					crop = id
		if crop == "":
			note("nocrop_%d" % gs.date_info().month, "%d월: 심을 수 있는 작물이 하나도 없음" % gs.date_info().month)
			return
		if not tile.tilled:
			if not act(gs.till_cost()):
				return
			gs.till(p)
		if not act(GameData.CROPS[crop].plant_cost):
			return
		gs.plant(p, crop)
		n_special += 1


func water_all() -> void:
	for p in fields():
		var tile: Dictionary = gs.tiles[p]
		if tile.crop != "" and gs.water_need(tile):
			if not act(GameData.WATER_COST):
				return
			gs.water(p)


func sprinklers() -> void:
	for id in ["deco_sprinkler2", "deco_sprinkler"]:
		var d: Dictionary = GameData.DECOS[id]
		if gs.level < int(d.level) or not gs.researched(str(d.research)):
			continue
		var placed := 0
		for p in gs.tiles:
			if str(gs.tiles[p].obstacle) == id:
				placed += 1
		if placed >= 4 or gs.coins < gs.deco_price(id) + 300:
			continue
		# 밭 옆 빈 풀밭
		var spot := Vector2i(-999, -999)
		for p in gs.tiles:
			if gs.can_place_field(p) and not p in gs.keep_clear_tiles():
				var near := 0
				for dy in range(-1, 2):
					for dx in range(-1, 2):
						var q = gs.tiles.get(p + Vector2i(dx, dy))
						if q != null and q.ground == "soil":
							near += 1
				if near >= 4:
					spot = p
					break
		if spot.x == -999:
			continue
		if gs.buy_deco(id) and gs.start_placing_deco(id):
			gs.place_deco(spot)
			gs.placing_deco = ""


func clear_obstacles(active: bool) -> void:
	var need_clear: bool = gs.story_seen and str(gs.story_current().get("goal", "")) == "clear"
	var budget := 0
	if need_clear:
		budget = gs.energy - 10
	elif active and gs.energy > 40:
		budget = gs.energy - 40
	while budget > 0:
		var best := Vector2i(-999, -999)
		var bd := 1e9
		for p in gs.tiles:
			var tt: Dictionary = gs.tiles[p]
			if tt.obstacle != "" and GameData.OBSTACLES.has(tt.obstacle) and tt.ground != "locked":
				var d: float = Vector2(p).distance_to(Vector2(9, 8))
				if d < bd:
					bd = d
					best = p
		if best.x == -999:
			return
		var cost: int = GameData.OBSTACLES[gs.tiles[best].obstacle].cost
		if not act(cost):
			return
		gs.act_on_tile(best)
		budget -= cost


# ------------------------------------------------------------------

func check_invariants() -> void:
	if gs.coins < 0:
		note("neg_coin", "코인이 음수: %d" % gs.coins)
	if gs.energy < 0:
		note("neg_energy", "에너지가 음수: %d" % gs.energy)
	for k in gs.inventory:
		if int(gs.inventory[k]) < 0:
			note("neg_inv_" + k, "가방 %s 개수가 음수: %d" % [k, gs.inventory[k]])
	if gs.energy > gs.food_cap():
		note("over_energy", "에너지가 음식 한도를 넘음: %d > %d" % [gs.energy, gs.food_cap()])


func snapshot() -> Dictionary:
	return {
		"level": gs.level, "xp": gs.xp, "coins": gs.coins, "energy": gs.energy,
		"inv": JSON.stringify(gs.inventory), "story": gs.story_chapter, "story_seen": gs.story_seen, "story_have": gs.story_have,
		"research_done": JSON.stringify(gs.research_done), "research_now": gs.research_now.id,
		"animals": gs.animals.size(), "breeding": gs.breeding.size(), "ox": gs.ox_owned, "cooking": gs.cooking.recipe,
		"turtle_request": gs.turtle_request, "fields": gs.fields_owned(), "tips": gs.tips_done.size(), "tours": gs.tours_seen.size(),
		"cooked": gs.cooked.size(), "friends": JSON.stringify(gs.friends), "quests": JSON.stringify(gs.quests),
		"tut": gs.tutorial_over, "upg": JSON.stringify(gs.building_upgrades), "bought_fields": gs.bought_fields, "cooking2": gs.cooking2.recipe, "grades": JSON.stringify(gs.grades), "skills_seen": gs.skills_seen.size(),
		"buildings": JSON.stringify(gs._bpos), "festival_points": gs.festival_points, "attend": gs.attend_count,
	}


func roundtrip_save() -> void:
	var before := snapshot()
	var tsec: float = gs.total_seconds
	gs.save_game()
	if not gs.load_game():
		note("load_fail", "저장한 걸 다시 불러오지 못함")
		return
	gs.total_seconds = tsec  # load 는 진짜 시계로 맞추니 시뮬 시계로 되돌려요
	var after := snapshot()
	for k in before:
		if str(before[k]) != str(after[k]):
			note("save_" + k, "저장→불러오기 뒤 '%s' 가 바뀜: %s → %s" % [k, str(before[k]).left(120), str(after[k]).left(120)])


func offline_test() -> void:
	## 끝나고: 6시간 꺼 둔 것처럼 한 번에 흘려 봐요
	print("--- 6시간 오프라인 ---")
	var t0 := Time.get_ticks_msec()
	var e0: int = gs.energy
	gs.energy = 0
	gs._advance(6 * 3600.0)
	var ms := Time.get_ticks_msec() - t0
	print("6시간 흘리기에 %d ms, 에너지 0 → %d (최대 %d)" % [ms, gs.energy, gs.max_energy()])
	if ms > 3000:
		note("offline_slow", "6시간 오프라인 계산에 %d ms (폰에선 더 느림)" % ms)
	if gs.energy < gs.max_energy():
		note("offline_energy", "6시간 꺼 뒀는데 에너지가 다 안 참: %d/%d" % [gs.energy, gs.max_energy()])
	var not_ready := 0
	for p in fields():
		var tile: Dictionary = gs.tiles[p]
		if tile.crop != "" and not gs.is_ready(tile):
			not_ready += 1
	if not_ready > 0:
		note("offline_crops", "6시간 꺼 뒀는데 덜 자란 작물 %d칸" % not_ready)
	gs.energy = e0
	var sp := 0
	for p in gs.tiles:
		if gs.sprinkler_radius(str(gs.tiles[p].obstacle)) > 0:
			sp += 1
	t0 = Time.get_ticks_msec()
	gs._advance(GameData.MAX_OFFLINE_SECONDS)
	ms = Time.get_ticks_msec() - t0
	print("7일(최대) 흘리기에 %d ms (스프링클러 %d개, 밭 %d칸)" % [ms, sp, fields().size()])
	if ms > 3000:
		note("offline_slow7", "7일 꺼 뒀다 켜면 계산에 %d ms (스프링클러 %d개). 폰에선 몇 배 더 느려서 켤 때 멈춘 것처럼 보일 수 있음" % [ms, sp])


func report() -> void:
	print("\n===== 레벨 시간 =====")
	var prev := 0.0
	for l in range(2, GameData.MAX_LEVEL + 1):
		if level_time.has(l):
			print("Lv.%d  %6.1f분  (이전 레벨부터 %5.1f분)" % [l, level_time[l] / 60.0, (level_time[l] - prev) / 60.0])
			prev = level_time[l]
	print("\n===== 이야기 =====")
	for i in GameData.STORY.size():
		var s: String = "%5.0f" % (story_start[i] / 60.0) if story_start.has(i) else "  -  "
		var e: String = "%5.0f" % (story_end[i] / 60.0) if story_end.has(i) else "  -  "
		var dur: String = "%4.0f분" % ((story_end[i] - story_start[i]) / 60.0) if story_end.has(i) and story_start.has(i) else ""
		print("%2d장 %-12s Lv%2d 시작 %s분 끝 %s분 %s" % [i + 1, GameData.STORY[i].title, GameData.STORY[i].level, s, e, dur])
	print("\n===== 그 밖 =====")
	print("업그레이드 %s, 산 밭 %d" % [JSON.stringify(gs.building_upgrades), gs.bought_fields])
	print("연구 %d/%d, 동물 %d, 요리 %d번, 먹기 %d번, 부탁 %d번, 코인 %d" % [gs.research_done.size(), GameData.RESEARCH.size(), gs.animals.size(), cooked_n, eaten, gs.turtle_request, gs.coins])
	print("안내 끝남=%s, 남은 팁=%s" % [gs.tutorial_over, gs.current_tip().get("id", "")])
	print("수입 Lv10까지: ", income_lv10)
	print("수입 전체: ", income)
	print("\n===== 문제 %d개 =====" % issues.size())
	for i in issues:
		print(i)
	print("PLAYTHROUGH_DONE level=%d story=%d t=%.0f분" % [gs.level, gs.story_chapter, t / 60.0])
