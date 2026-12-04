class_name MineReserve
extends RefCounted
## ダイヤの埋蔵量。掘ると減り、時間で回復する。最大値と回復速度はレベルと強化回数で決まる。

## 現在値か最大値が変化したときに発行される。
signal changed

var amount: float
var max_amount: float
var regen_per_second: float


func _init() -> void:
	apply_stats(1, 0, 0)
	amount = max_amount


## レベルと強化回数から最大値と回復速度を更新する。現在値は回復させない。
func apply_stats(level: int, regen_upgrades: int, capacity_upgrades: int) -> void:
	max_amount = Balance.reserve_max(level, capacity_upgrades)
	regen_per_second = Balance.reserve_regen(level, regen_upgrades)
	changed.emit()


## delta秒ぶん回復する。
func regenerate(delta: float) -> void:
	if amount >= max_amount:
		return
	amount = minf(amount + regen_per_second * delta, max_amount)
	changed.emit()


## cost を丸ごと消費できれば消費して true を返す。足りなければ何もしない。
func try_consume(cost: float) -> bool:
	if amount < cost:
		return false
	amount -= cost
	changed.emit()
	return true


## floor_amount を超える分から最大 requested まで取り出し、実際に取り出した量を返す。
func take_above(floor_amount: float, requested: float) -> float:
	var taken: float = clampf(amount - floor_amount, 0.0, requested)
	if taken > 0.0:
		amount -= taken
		changed.emit()
	return taken
