class_name GameState
extends RefCounted
## ゲーム全体のルールと状態をまとめるクラス（画面・音・アニメーションには依存しない）。
##
## 設計方針:
## - 表示側（scripts/ui）はシグナルを購読して画面を更新する。
## - 調整値と式は Balance、レベルは LevelSystem、埋蔵量は MineReserve が担当する。
## - 時間経過は tick(delta) を外から呼んで進める（テストで時間を自由に進められる）。

## コイン残高が変化したときに発行される。
signal coins_changed(new_coins: float)
## 強化や採掘機を購入したときに発行される。
signal purchases_changed
## 稼働中の採掘機の台数（小数）が変化したときに発行される。
signal miner_activity_changed(active_miners: float)

var levels: LevelSystem = LevelSystem.new()
var reserve: MineReserve = MineReserve.new()

var upgrade_count: int = 0
var miner_count: int = 0
var regen_upgrade_count: int = 0
var capacity_upgrade_count: int = 0
var xp_upgrade_count: int = 0
## 直近の tick で実際に働いた採掘機の台数。埋蔵量が足りないと miner_count より小さくなる。
var active_miners: float = 0.0

var _coins: float = 0.0


func _init() -> void:
	levels.changed.connect(_apply_reserve_stats)


## 現在のコイン残高を返す。
func get_coins() -> float:
	return _coins


## コインを加算する。負の値は受け付けない（消費は _try_spend を使う）。
func add_coins(amount: float) -> void:
	if amount <= 0.0:
		return
	_coins += amount
	coins_changed.emit(_coins)


## 埋蔵量1を掘ったときに得られるコイン数（クリックと採掘機で共通）。
func coins_per_mine() -> int:
	return Balance.BASE_COINS_PER_MINE + upgrade_count


func upgrade_cost() -> float:
	return Balance.upgrade_cost(upgrade_count)


func miner_cost() -> float:
	return Balance.miner_cost(miner_count)


func regen_upgrade_cost() -> float:
	return Balance.regen_upgrade_cost(regen_upgrade_count)


func capacity_upgrade_cost() -> float:
	return Balance.capacity_upgrade_cost(capacity_upgrade_count)


func xp_upgrade_cost() -> float:
	return Balance.xp_upgrade_cost(xp_upgrade_count)


## 埋蔵量1を掘ったときに得られる経験値（クリックと採掘機で共通）。
func xp_per_mine() -> float:
	return Balance.xp_per_reserve(xp_upgrade_count)


## ダイヤがクリックされたときの処理。埋蔵量が足りなければ何も起きず false を返す。
func try_click_diamond() -> bool:
	if not reserve.try_consume(Balance.RESERVE_PER_CLICK):
		return false
	_gain_from_mining(Balance.RESERVE_PER_CLICK)
	return true


func try_buy_upgrade() -> bool:
	if not _try_spend(upgrade_cost()):
		return false
	upgrade_count += 1
	purchases_changed.emit()
	return true


func try_buy_miner() -> bool:
	if not _try_spend(miner_cost()):
		return false
	miner_count += 1
	purchases_changed.emit()
	return true


func try_buy_regen_upgrade() -> bool:
	if not _try_spend(regen_upgrade_cost()):
		return false
	regen_upgrade_count += 1
	_apply_reserve_stats()
	purchases_changed.emit()
	return true


func try_buy_capacity_upgrade() -> bool:
	if not _try_spend(capacity_upgrade_cost()):
		return false
	capacity_upgrade_count += 1
	_apply_reserve_stats()
	purchases_changed.emit()
	return true


func try_buy_xp_upgrade() -> bool:
	if not _try_spend(xp_upgrade_cost()):
		return false
	xp_upgrade_count += 1
	purchases_changed.emit()
	return true


## 時間を delta 秒進める。埋蔵量の回復のあとに自動採掘を行う。
func tick(delta: float) -> void:
	if delta <= 0.0:
		return
	reserve.regenerate(delta)
	_run_miners(delta)


## 採掘機の処理。「下限を超える分」だけを掘るので、手掘り用の埋蔵量が必ず残る。
## 掘った量は小数のまま扱うため、フレームレートが違っても収入は同じになる。
func _run_miners(delta: float) -> void:
	var demand: float = miner_count * Balance.MINER_RESERVE_PER_SECOND * delta
	var floor_amount: float = reserve.max_amount * Balance.MINER_RESERVE_FLOOR_RATIO
	var mined: float = reserve.take_above(floor_amount, demand)
	_gain_from_mining(mined)
	_set_active_miners(mined / (Balance.MINER_RESERVE_PER_SECOND * delta))


func _set_active_miners(value: float) -> void:
	if is_equal_approx(value, active_miners):
		return
	active_miners = value
	miner_activity_changed.emit(active_miners)


func _try_spend(cost: float) -> bool:
	if _coins < cost:
		return false
	_coins -= cost
	coins_changed.emit(_coins)
	return true


## 掘った埋蔵量に応じてコインと経験値を得る。
func _gain_from_mining(mined: float) -> void:
	add_coins(mined * coins_per_mine())
	levels.add_xp(mined * xp_per_mine())


func _apply_reserve_stats() -> void:
	reserve.apply_stats(levels.level, regen_upgrade_count, capacity_upgrade_count)
