class_name LevelSystem
extends RefCounted
## ダイヤのレベルとダイヤ経験値を管理する。必要経験値の式は Balance にある。

## 経験値かレベルが変化したときに発行される。
signal changed

var level: int = 1
## 経験値は小数で持つ（採掘機や倍率の端数を捨てないため）。
var xp: float = 0.0


func xp_required() -> float:
	return Balance.xp_required(level)


## 経験値を加える。余った分は次のレベルに持ち越し、一度に複数レベル上がることもある。
func add_xp(amount: float) -> void:
	if amount <= 0.0:
		return
	xp += amount
	# 小数を足し続けた誤差でレベルアップが遅れないように EPSILON を許容する。
	while xp >= xp_required() - Balance.EPSILON:
		xp = maxf(xp - xp_required(), 0.0)
		level += 1
	changed.emit()
