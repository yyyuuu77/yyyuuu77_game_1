class_name LevelSystem
extends RefCounted
## レベルと経験値を管理する。必要経験値の式は Balance にある。

## 経験値かレベルが変化したときに発行される。
signal changed

var level: int = 1
## 経験値は小数で持つ（採掘機や経験値強化の端数を捨てないため）。
var xp: float = 0.0

## 小数を足し続けたときの誤差で、レベルアップが1回遅れるのを防ぐための許容値。
const _XP_EPSILON: float = 1.0e-6


func xp_required() -> int:
	return Balance.xp_required(level)


## 経験値を加える。余った分は次のレベルに持ち越し、一度に複数レベル上がることもある。
func add_xp(amount: float) -> void:
	if amount <= 0.0:
		return
	xp += amount
	while xp >= xp_required() - _XP_EPSILON:
		xp = maxf(xp - xp_required(), 0.0)
		level += 1
	changed.emit()
