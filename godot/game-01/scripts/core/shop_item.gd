class_name ShopItem
extends RefCounted
## 購入できるもの1種類ぶん（支払う通貨、価格の成長、購入回数）。
##
## 効果は持たない。効果は購入回数 count を GameState が計算式で参照する。

enum Currency { COINS, PLAYER_XP }

var currency: Currency
var count: int = 0

var _base_cost: float
var _cost_growth: float


func _init(p_currency: Currency, base_cost: float, cost_growth: float) -> void:
	currency = p_currency
	_base_cost = base_cost
	_cost_growth = cost_growth


## 次の1回の価格。
func cost() -> float:
	return Balance.exponential_cost(_base_cost, _cost_growth, count)
