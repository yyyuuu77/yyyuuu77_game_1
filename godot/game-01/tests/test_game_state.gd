extends SceneTree
## core のルールを確認するテスト。画面は使わない。
## 実行: Godot --headless --path godot/game-01 --script res://tests/test_game_state.gd

var _failures: int = 0


func _initialize() -> void:
	_test_formulas()
	_test_click_and_level_up()
	_test_partial_and_empty_reserve()
	_test_player_upgrades()
	_test_coin_purchases()
	_test_fever()
	_test_miners()
	print("失敗: %d件" % _failures)
	quit(1 if _failures > 0 else 0)


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures += 1
		printerr("NG: " + message)


func _near(a: float, b: float) -> bool:
	return absf(a - b) < 1.0e-4


func _test_formulas() -> void:
	var state := GameState.new()
	_check(Balance.xp_required(1) == 10.0 and Balance.xp_required(2) == 12.0, "必要経験値")
	var costs: Array = [state.amount_upgrade.cost(), state.efficiency_upgrade.cost(),
			state.xp_pack.cost(), state.xp_multiplier_upgrade.cost(),
			state.capacity_upgrade.cost(), state.regen_upgrade.cost(), state.auto_miner.cost()]
	_check(costs == [20.0, 30.0, 50.0, 100.0, 30.0, 50.0, 100.0], "初回の価格")
	state.auto_miner.count = 1
	_check(state.auto_miner.cost() == 115.0, "2台目の価格")


func _test_click_and_level_up() -> void:
	var state := GameState.new()
	for i in 10:
		state.try_click_diamond()
	_check(state.get_coins() == 10.0, "10クリックで10コイン")
	_check(state.get_player_xp() == 10.0, "10クリックでマイナー経験値10")
	_check(state.levels.level == 2 and state.levels.xp == 0.0, "10クリックでLv2")
	_check(state.reserve.max_amount == 60.0 and state.reserve.amount == 40.0, "Lvアップで回復しない")
	_check(state.fever.crack == 10.0, "ひび割れが10")


func _test_partial_and_empty_reserve() -> void:
	var state := GameState.new()
	state.amount_upgrade.count = 4
	state.reserve.amount = 2.0
	_check(state.try_click_diamond() and state.get_coins() == 2.0, "残りだけ掘る")
	_check(not state.try_click_diamond(), "空なら掘れない")
	state.tick(1.0)
	_check(_near(state.reserve.amount, 1.0), "Lv1は毎秒1回復")


func _test_player_upgrades() -> void:
	var state := GameState.new()
	_check(not state.try_buy(state.amount_upgrade), "経験値不足では取得できない")
	state.add_player_xp(50.0)
	_check(state.try_buy(state.amount_upgrade), "採掘量を取得")
	_check(state.try_buy(state.efficiency_upgrade), "効率を取得")
	_check(state.get_player_xp() == 0.0 and state.get_coins() == 0.0, "マイナー経験値で支払う")
	state.try_click_diamond()
	_check(state.reserve.amount == 48.0, "2掘る")
	_check(_near(state.get_coins(), 2.5), "1あたり1.25コイン")
	_check(state.get_player_xp() == 2.0, "マイナー経験値は掘った量")


func _test_coin_purchases() -> void:
	var state := GameState.new()
	state.add_coins(230.0)
	_check(state.try_buy(state.xp_pack) and _near(state.levels.xp, 2.0), "必要量の20%")
	_check(state.try_buy(state.xp_multiplier_upgrade), "倍率を購入")
	_check(state.try_buy(state.capacity_upgrade), "貯蔵量を購入")
	_check(state.try_buy(state.regen_upgrade) and state.get_coins() == 0.0, "回復量を購入")
	_check(state.reserve.max_amount == 70.0 and state.reserve.amount == 50.0, "現在値は据え置き")
	_check(_near(state.reserve.regen_per_second, 1.2), "回復量 +0.2")
	state.try_click_diamond()
	_check(_near(state.levels.xp, 3.25), "ダイヤ経験値は1.25倍")
	_check(state.get_player_xp() == 1.0, "倍率はマイナー経験値に効かない")


func _test_fever() -> void:
	var state := GameState.new()
	state.fever.add_crack(99.0)
	state.try_click_diamond()
	_check(state.fever.is_active() and state.fever.crack == 0.0, "満タンでフィーバー")
	_check(state.reserve.amount == 49.0, "満タンにしたクリックは通常の量")
	state.try_click_diamond()
	_check(state.reserve.amount == 44.0, "フィーバー中は5倍消費")
	_check(state.get_coins() == 6.0 and state.fever.crack == 0.0, "獲得も5倍でゲージはたまらない")
	state.tick(Balance.FEVER_DURATION)
	_check(not state.fever.is_active() and state.click_amount() == 1.0, "15秒で終了")


func _test_miners() -> void:
	var state := GameState.new()
	state.auto_miner.count = 3
	state.tick(1.0)
	_check(_near(state.get_coins(), 0.3), "3台が毎秒0.3コイン")
	_check(_near(state.levels.xp, 0.3) and _near(state.fever.crack, 0.3), "経験値とひび割れ")
	_check(state.get_player_xp() == 0.0, "マイナー経験値は増えない")
	state.fever.time_left = 10.0
	var before: float = state.get_coins()
	state.tick(1.0)
	_check(_near(state.get_coins() - before, 1.5), "フィーバー中は採掘機も5倍")
	state.fever.time_left = 0.0
	state.auto_miner.count = 1000
	for i in 600:
		state.tick(0.1)
	# 毎秒100掘れる台数でも、下限では回復量ぶんしか掘れない（フィーバー中でも同じ下限）。
	var floor_amount: float = state.reserve.max_amount * Balance.MINER_RESERVE_FLOOR_RATIO
	_check(state.reserve.amount >= floor_amount - 1.0e-4, "下限50%は残る")
	_check(state.active_miners < 1000.0, "稼働台数が制限される")
