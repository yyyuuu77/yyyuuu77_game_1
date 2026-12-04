class_name Balance
extends RefCounted
## ゲームの調整値と成長曲線の式をまとめたクラス。バランス調整はここだけを変更する。
##
## 基本方針: 「必要量・価格は指数関数、効果は直線」。
## 値 = 基本値 × 倍率^回数 とすると、いずれ必要量が収入を追い越し、進行が自然に緩やかになる。

# --- レベル ---
const XP_PER_RESERVE: float = 1.0  # 埋蔵量1を掘ったときの経験値（クリックと採掘機で共通）
const XP_BASE: float = 10.0
const XP_GROWTH: float = 1.15

# --- 埋蔵量 ---
const RESERVE_BASE_MAX: float = 50.0
const RESERVE_MAX_PER_LEVEL: float = 10.0
const RESERVE_BASE_REGEN: float = 1.0  # 毎秒
const RESERVE_REGEN_PER_LEVEL: float = 0.1
const RESERVE_PER_CLICK: float = 1.0

# --- 採掘強化 ---
const BASE_COINS_PER_MINE: int = 1
const UPGRADE_BASE_COST: float = 10.0
const UPGRADE_COST_GROWTH: float = 1.5

# --- 自動採掘機 ---
const MINER_BASE_COST: float = 100.0
const MINER_COST_GROWTH: float = 1.15
const MINER_RESERVE_PER_SECOND: float = 0.1  # 1台あたり
const MINER_RESERVE_FLOOR_RATIO: float = 0.5  # 最大値のこの割合を超える分だけ掘る

# --- 回復量・貯蔵量・経験値量の強化（レベルによる効果に上乗せする） ---
const REGEN_UPGRADE_BONUS: float = 0.2  # 1回ごとに毎秒の回復量 +
const REGEN_UPGRADE_BASE_COST: float = 50.0
const REGEN_UPGRADE_COST_GROWTH: float = 1.5
const CAPACITY_UPGRADE_BONUS: float = 20.0  # 1回ごとに最大埋蔵量 +
const CAPACITY_UPGRADE_BASE_COST: float = 30.0
const CAPACITY_UPGRADE_COST_GROWTH: float = 1.4
const XP_UPGRADE_BONUS_RATIO: float = 0.25  # 1回ごとに基本経験値の25%を加算
const XP_UPGRADE_BASE_COST: float = 100.0
const XP_UPGRADE_COST_GROWTH: float = 1.6

## 小数の計算誤差で切り上げが1大きくなるのを防ぐための許容値。
const _CEIL_EPSILON: float = 1.0e-6


## 指定レベルから次のレベルに上がるために必要な経験値。
static func xp_required(level: int) -> int:
	return int(_exponential_cost(XP_BASE, XP_GROWTH, level - 1))


static func reserve_max(level: int, upgrades: int = 0) -> float:
	return RESERVE_BASE_MAX + RESERVE_MAX_PER_LEVEL * (level - 1) + CAPACITY_UPGRADE_BONUS * upgrades


static func reserve_regen(level: int, upgrades: int = 0) -> float:
	return RESERVE_BASE_REGEN + RESERVE_REGEN_PER_LEVEL * (level - 1) + REGEN_UPGRADE_BONUS * upgrades


static func xp_per_reserve(upgrades: int) -> float:
	return XP_PER_RESERVE * (1.0 + XP_UPGRADE_BONUS_RATIO * upgrades)


static func regen_upgrade_cost(owned: int) -> float:
	return _exponential_cost(REGEN_UPGRADE_BASE_COST, REGEN_UPGRADE_COST_GROWTH, owned)


static func capacity_upgrade_cost(owned: int) -> float:
	return _exponential_cost(CAPACITY_UPGRADE_BASE_COST, CAPACITY_UPGRADE_COST_GROWTH, owned)


static func xp_upgrade_cost(owned: int) -> float:
	return _exponential_cost(XP_UPGRADE_BASE_COST, XP_UPGRADE_COST_GROWTH, owned)


static func upgrade_cost(owned: int) -> float:
	return _exponential_cost(UPGRADE_BASE_COST, UPGRADE_COST_GROWTH, owned)


static func miner_cost(owned: int) -> float:
	return _exponential_cost(MINER_BASE_COST, MINER_COST_GROWTH, owned)


## base × growth^count を整数に切り上げる。
static func _exponential_cost(base: float, growth: float, count: int) -> float:
	return ceilf(base * pow(growth, count) - _CEIL_EPSILON)
