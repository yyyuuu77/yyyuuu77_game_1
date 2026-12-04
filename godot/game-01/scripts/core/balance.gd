class_name Balance
extends RefCounted
## ゲームの調整値と成長曲線の式をまとめたクラス。バランス調整はここだけを変更する。
##
## 基本方針: 「必要量・価格は指数関数、効果は直線」。
## 値 = 基本値 × 倍率^回数 とすると、いずれ必要量が収入を追い越し、進行が自然に緩やかになる。
## 「経験値」は2種類ある。ダイヤ経験値（レベルアップ用）と、マイナー経験値（プレイヤーの強化に使う通貨）。

# --- ダイヤのレベル ---
const XP_BASE: float = 10.0
const XP_GROWTH: float = 1.15

# --- 経験値の獲得（掘った埋蔵量1につき） ---
const DIAMOND_XP_PER_RESERVE: float = 1.0  # クリックと自動採掘
const PLAYER_XP_PER_RESERVE: float = 1.0  # クリックのみ

# --- 埋蔵量 ---
const RESERVE_BASE_MAX: float = 50.0
const RESERVE_MAX_PER_LEVEL: float = 10.0
const RESERVE_BASE_REGEN: float = 1.0  # 毎秒
const RESERVE_REGEN_PER_LEVEL: float = 0.1

# --- 採掘 ---
const BASE_CLICK_AMOUNT: float = 1.0  # 1クリックで掘る埋蔵量
const BASE_COINS_PER_RESERVE: float = 1.0

# --- ひび割れゲージとフィーバー ---
const CRACK_MAX: float = 100.0  # 掘った埋蔵量の合計がこれに達するとフィーバー
const FEVER_DURATION: float = 15.0  # 秒
const FEVER_MINING_MULTIPLIER: float = 5.0  # 掘る量（消費も獲得も）の倍率

# --- マイナー経験値で取得する強化 ---
const AMOUNT_BONUS: float = 1.0  # 1クリックで掘る量 +
const AMOUNT_BASE_COST: float = 20.0
const AMOUNT_COST_GROWTH: float = 2.0
const EFFICIENCY_BONUS: float = 0.25  # 埋蔵量1あたりのコイン +
const EFFICIENCY_BASE_COST: float = 30.0
const EFFICIENCY_COST_GROWTH: float = 1.6

# --- コインで購入するもの ---
const XP_PACK_RATIO: float = 0.2  # 次のレベルに必要な量に対する割合
const XP_PACK_BASE_COST: float = 50.0
const XP_PACK_COST_GROWTH: float = 1.3
const XP_MULTIPLIER_BONUS: float = 0.25  # ダイヤ経験値の倍率 +
const XP_MULTIPLIER_BASE_COST: float = 100.0
const XP_MULTIPLIER_COST_GROWTH: float = 1.6
const CAPACITY_BONUS: float = 20.0  # 最大埋蔵量 +
const CAPACITY_BASE_COST: float = 30.0
const CAPACITY_COST_GROWTH: float = 1.4
const REGEN_BONUS: float = 0.2  # 毎秒の回復量 +
const REGEN_BASE_COST: float = 50.0
const REGEN_COST_GROWTH: float = 1.5

# --- 自動採掘機 ---
const MINER_BASE_COST: float = 100.0
const MINER_COST_GROWTH: float = 1.15
const MINER_RESERVE_PER_SECOND: float = 0.1  # 1台あたり
const MINER_RESERVE_FLOOR_RATIO: float = 0.5  # 最大値のこの割合を超える分だけ掘る

## 小数の計算誤差を許容する幅。
const EPSILON: float = 1.0e-6


## 指定レベルから次のレベルに上がるために必要なダイヤ経験値。
static func xp_required(level: int) -> float:
	return exponential_cost(XP_BASE, XP_GROWTH, level - 1)


static func reserve_max(level: int, capacity_count: int = 0) -> float:
	return RESERVE_BASE_MAX + RESERVE_MAX_PER_LEVEL * (level - 1) + CAPACITY_BONUS * capacity_count


static func reserve_regen(level: int, regen_count: int = 0) -> float:
	return RESERVE_BASE_REGEN + RESERVE_REGEN_PER_LEVEL * (level - 1) + REGEN_BONUS * regen_count


## base × growth^count を整数に切り上げる。
static func exponential_cost(base: float, growth: float, count: int) -> float:
	# 誤差で切り上げが1大きくならないよう、わずかに引いてから切り上げる。
	return ceilf(base * pow(growth, count) - EPSILON)
