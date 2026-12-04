extends SceneTree
## core のルールを確認するテスト。画面は使わない。
## 実行: Godot(console版) --headless --path godot/game-01 --script res://tests/test_game_state.gd

var _failures: int = 0


func _initialize() -> void:
	_test_formulas()
	_test_click_and_level_up()
	_test_empty_reserve()
	_test_purchases()
	_test_miners()
	print("失敗: %d件" % _failures)
	quit(1 if _failures > 0 else 0)


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures += 1
		printerr("NG: " + message)


func _test_formulas() -> void:
	_check(Balance.xp_required(1) == 10, "Lv1の必要経験値は10")
	_check(Balance.xp_required(2) == 12, "Lv2の必要経験値は12")
	_check(Balance.upgrade_cost(0) == 10.0 and Balance.upgrade_cost(1) == 15.0, "強化価格")
	_check(Balance.miner_cost(0) == 100.0 and Balance.miner_cost(1) == 115.0, "採掘機価格")


func _test_click_and_level_up() -> void:
	var state := GameState.new()
	for i in 10:
		state.try_click_diamond()
	_check(state.get_coins() == 10.0, "10クリックで10コイン")
	_check(state.levels.level == 2 and state.levels.xp == 0, "10クリックでLv2")
	_check(state.reserve.max_amount == 60.0, "Lv2の埋蔵量最大は60")
	_check(state.reserve.amount == 40.0, "レベルアップで埋蔵量は回復しない")


func _test_empty_reserve() -> void:
	var state := GameState.new()
	state.reserve.amount = 0.5
	_check(not state.try_click_diamond(), "埋蔵量が1未満なら掘れない")
	_check(state.get_coins() == 0.0 and state.levels.xp == 0, "失敗時は何も増えない")
	state.tick(1.0)
	_check(is_equal_approx(state.reserve.amount, 1.5), "Lv1は毎秒1回復")


func _test_purchases() -> void:
	var state := GameState.new()
	_check(not state.try_buy_upgrade(), "コイン不足では買えない")
	state.add_coins(110.0)
	_check(state.try_buy_upgrade() and state.coins_per_mine() == 2, "強化で獲得が2")
	_check(state.try_buy_miner() and state.get_coins() == 0.0, "採掘機を購入")


func _test_miners() -> void:
	var state := GameState.new()
	state.add_coins(1000.0)
	for i in 3:
		state.try_buy_miner()
	var before: float = state.get_coins()
	state.tick(1.0)
	_check(is_equal_approx(state.get_coins() - before, 3.0), "3台が毎秒3コイン")
	_check(state.levels.xp == 0, "採掘機は経験値を増やさない")
	for i in 600:
		state.tick(0.1)
	_check(is_equal_approx(state.reserve.amount, 25.0), "下限50%は残る")
	_check(is_equal_approx(state.active_miners, 1.0), "下限では回復量ぶんだけ稼働")
