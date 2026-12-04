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
	_test_extra_upgrades()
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
	_check(is_equal_approx(state.get_coins() - before, 0.3), "3台が毎秒0.3コイン")
	_check(is_equal_approx(state.levels.xp, 0.3), "採掘機も経験値を得る")
	# 埋蔵量が下限まで減った状態にしてから、回復量より多い台数を働かせる。
	state.miner_count = 100
	for i in 600:
		state.tick(0.1)
	# 下限では回復量ぶんしか掘れない（毎秒の回復量 ÷ 1台の採掘量 = 稼働台数）。
	var floor_amount: float = state.reserve.max_amount * Balance.MINER_RESERVE_FLOOR_RATIO
	_check(is_equal_approx(state.reserve.amount, floor_amount), "下限50%は残る")
	var expected: float = state.reserve.regen_per_second / Balance.MINER_RESERVE_PER_SECOND
	_check(is_equal_approx(state.active_miners, expected), "下限では回復量ぶんだけ稼働")


func _test_extra_upgrades() -> void:
	_check(Balance.regen_upgrade_cost(1) == 75.0, "回復強化の価格")
	_check(Balance.capacity_upgrade_cost(1) == 42.0, "貯蔵強化の価格")
	_check(Balance.xp_upgrade_cost(1) == 160.0, "経験値強化の価格")
	var state := GameState.new()
	state.add_coins(180.0)
	_check(state.try_buy_regen_upgrade(), "回復強化を購入")
	_check(state.try_buy_capacity_upgrade(), "貯蔵強化を購入")
	_check(state.try_buy_xp_upgrade() and state.get_coins() == 0.0, "経験値強化を購入")
	_check(is_equal_approx(state.reserve.regen_per_second, 1.2), "回復量 +0.2")
	_check(state.reserve.max_amount == 70.0 and state.reserve.amount == 50.0, "最大 +20、現在値は据え置き")
	for i in 8:
		state.try_click_diamond()
	_check(state.levels.level == 2 and is_equal_approx(state.levels.xp, 0.0), "1.25×8でLv2")
	_check(state.reserve.max_amount == 80.0, "レベル分と強化分が両方乗る")
