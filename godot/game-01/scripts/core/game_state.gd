class_name GameState
extends RefCounted
## ゲーム全体のルールと状態をまとめるクラス（画面・音・アニメーションには依存しない）。
##
## 設計方針:
## - 表示側（scripts/ui）はシグナルを購読して画面を更新する。
## - 調整値と式は Balance、レベルは LevelSystem、埋蔵量は MineReserve、
##   フィーバーは FeverGauge、購入品の価格と回数は ShopItem が担当する。
## - 時間経過は tick(delta) を外から呼んで進める（テストで時間を自由に進められる）。
## - 購入品を増やすときは、ShopItem の変数を足し、効果の式を書く。

## コイン残高が変化したときに発行される。
signal coins_changed(new_coins: float)
## マイナー経験値の残高が変化したときに発行される。
signal player_xp_changed(new_player_xp: float)
## 何かを購入したときに発行される。
signal purchases_changed
## 稼働中の採掘機の台数（小数）が変化したときに発行される。
signal miner_activity_changed(active_miners: float)

var levels: LevelSystem = LevelSystem.new()
var reserve: MineReserve = MineReserve.new()
var fever: FeverGauge = FeverGauge.new()

# マイナー経験値で取得する強化
var amount_upgrade: ShopItem = ShopItem.new(
		ShopItem.Currency.PLAYER_XP, Balance.AMOUNT_BASE_COST, Balance.AMOUNT_COST_GROWTH)
var efficiency_upgrade: ShopItem = ShopItem.new(
		ShopItem.Currency.PLAYER_XP, Balance.EFFICIENCY_BASE_COST, Balance.EFFICIENCY_COST_GROWTH)

# コインで購入するもの
var xp_pack: ShopItem = ShopItem.new(
		ShopItem.Currency.COINS, Balance.XP_PACK_BASE_COST, Balance.XP_PACK_COST_GROWTH)
var xp_multiplier_upgrade: ShopItem = ShopItem.new(
		ShopItem.Currency.COINS, Balance.XP_MULTIPLIER_BASE_COST, Balance.XP_MULTIPLIER_COST_GROWTH)
var capacity_upgrade: ShopItem = ShopItem.new(
		ShopItem.Currency.COINS, Balance.CAPACITY_BASE_COST, Balance.CAPACITY_COST_GROWTH)
var regen_upgrade: ShopItem = ShopItem.new(
		ShopItem.Currency.COINS, Balance.REGEN_BASE_COST, Balance.REGEN_COST_GROWTH)
var auto_miner: ShopItem = ShopItem.new(
		ShopItem.Currency.COINS, Balance.MINER_BASE_COST, Balance.MINER_COST_GROWTH)

## 直近の tick で実際に働いた採掘機の台数。埋蔵量が足りないと所持数より小さくなる。
var active_miners: float = 0.0

var _coins: float = 0.0
var _player_xp: float = 0.0


func _init() -> void:
	levels.changed.connect(_apply_reserve_stats)


## 現在のコイン残高を返す。
func get_coins() -> float:
	return _coins


## 現在のマイナー経験値を返す。
func get_player_xp() -> float:
	return _player_xp


## コインを加算する。負の値は受け付けない（消費は try_buy が行う）。
func add_coins(amount: float) -> void:
	if amount <= 0.0:
		return
	_coins += amount
	coins_changed.emit(_coins)


## マイナー経験値を加算する。負の値は受け付けない。
func add_player_xp(amount: float) -> void:
	if amount <= 0.0:
		return
	_player_xp += amount
	player_xp_changed.emit(_player_xp)


## 1クリックで掘ろうとする埋蔵量（フィーバー倍率を含む）。
func click_amount() -> float:
	var base: float = Balance.BASE_CLICK_AMOUNT + Balance.AMOUNT_BONUS * amount_upgrade.count
	return base * fever.mining_multiplier()


## 埋蔵量1あたりのコイン（クリックと採掘機で共通）。
func coins_per_reserve() -> float:
	return Balance.BASE_COINS_PER_RESERVE + Balance.EFFICIENCY_BONUS * efficiency_upgrade.count


## 埋蔵量1あたりのダイヤ経験値（クリックと採掘機で共通）。
func diamond_xp_per_reserve() -> float:
	var multiplier: float = 1.0 + Balance.XP_MULTIPLIER_BONUS * xp_multiplier_upgrade.count
	return Balance.DIAMOND_XP_PER_RESERVE * multiplier


## ダイヤがクリックされたときの処理。掘れるものがなければ何も起きず false を返す。
func try_click_diamond() -> bool:
	var mined: float = reserve.take(click_amount())
	if mined <= 0.0:
		return false
	add_player_xp(mined * Balance.PLAYER_XP_PER_RESERVE)
	_gain_from_mining(mined)
	return true


## item の代金を払えるか。
func can_buy(item: ShopItem) -> bool:
	return _balance_of(item.currency) >= item.cost() - Balance.EPSILON


## item を1回購入し、効果を反映する。代金が足りなければ false を返す。
func try_buy(item: ShopItem) -> bool:
	if not can_buy(item):
		return false
	_pay(item.currency, item.cost())
	item.count += 1
	if item == xp_pack:
		# 経験値倍率はかけない。購入時点のレベルの必要量に対する割合を与える。
		levels.add_xp(levels.xp_required() * Balance.XP_PACK_RATIO)
	_apply_reserve_stats()
	purchases_changed.emit()
	return true


## 時間を delta 秒進める。回復、フィーバーの時間経過、自動採掘の順に処理する。
func tick(delta: float) -> void:
	if delta <= 0.0:
		return
	reserve.regenerate(delta)
	fever.tick(delta)
	_run_miners(delta)


## 採掘機の処理。「下限を超える分」だけを掘るので、手掘り用の埋蔵量が必ず残る。
## 掘った量は小数のまま扱うため、フレームレートが違っても収入は同じになる。
func _run_miners(delta: float) -> void:
	# 1台がこの delta で掘ろうとする量。
	var per_miner: float = (Balance.MINER_RESERVE_PER_SECOND
			* fever.mining_multiplier() * delta)
	var floor_amount: float = reserve.max_amount * Balance.MINER_RESERVE_FLOOR_RATIO
	var mined: float = reserve.take(auto_miner.count * per_miner, floor_amount)
	_set_active_miners(mined / per_miner)
	_gain_from_mining(mined)


## 掘った埋蔵量に応じて、コイン・ダイヤ経験値・ひび割れを増やす。
func _gain_from_mining(mined: float) -> void:
	if mined <= 0.0:
		return
	add_coins(mined * coins_per_reserve())
	levels.add_xp(mined * diamond_xp_per_reserve())
	# 最後に加える。ここでフィーバーが始まった場合、倍率は次の採掘から効く。
	fever.add_crack(mined)


func _set_active_miners(value: float) -> void:
	if is_equal_approx(value, active_miners):
		return
	active_miners = value
	miner_activity_changed.emit(active_miners)


func _balance_of(currency: ShopItem.Currency) -> float:
	return _coins if currency == ShopItem.Currency.COINS else _player_xp


func _pay(currency: ShopItem.Currency, cost: float) -> void:
	if currency == ShopItem.Currency.COINS:
		_coins = maxf(_coins - cost, 0.0)
		coins_changed.emit(_coins)
	else:
		_player_xp = maxf(_player_xp - cost, 0.0)
		player_xp_changed.emit(_player_xp)


func _apply_reserve_stats() -> void:
	reserve.apply_stats(levels.level, regen_upgrade.count, capacity_upgrade.count)
